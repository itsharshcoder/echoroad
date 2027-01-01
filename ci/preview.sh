#!/usr/bin/env bash
set -euo pipefail
mkdir -p out
python3 ci/play_preset.py --code 3 --version 1.0.1
curl -fsSL --retry 3 https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip -o engine.zip
echo 'df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  engine.zip' | sha256sum -c -
unzip -q engine.zip
g="$PWD/Godot_v4.8-stable_linux.x86_64"
chmod +x "$g"
command -v Xvfb || (sudo apt-get update -qq && sudo apt-get install -y xvfb xauth libgl1-mesa-dri)
cd game
"$g" --headless --editor --import > ../out/import.log 2>&1
if [[ "${1:-}" == "--routes" ]]; then
  timeout 2100 "$g" --headless --audio-driver Dummy --script res://tests/drive_routes.gd -- "$2" 2>&1 | tee ../out/routes.log
  if grep -E 'ERROR:|SCRIPT ERROR|BLOCKED' ../out/routes.log; then exit 1; fi
  grep -q 'NETWORK 66 passed 0 failed' ../out/routes.log
  exit
fi
: > ../out/parse.log
while IFS= read -r f; do
  echo "== $f" >> ../out/parse.log
  "$g" --headless --path . --check-only --script "res://${f#./}" >> ../out/parse.log 2>&1 || true
done < <(find . -name '*.gd' -not -path './.godot/*' | sort)
if grep -nE 'SCRIPT ERROR|Parse Error|Compile Error' ../out/parse.log; then exit 1; fi
if grep -E 'SCRIPT ERROR|Parse Error' ../out/import.log; then exit 1; fi
# Run physics before the render sweep so a failed drive has a short feedback loop.
timeout 240 "$g" --headless --verbose --script res://tests/smoke.gd > ../out/physics.log 2>&1 || { grep -E "FAIL |ERROR:|HIT frac" ../out/physics.log || tail -60 ../out/physics.log; exit 1; }
grep -q 'RESULT PASS' ../out/physics.log
if grep -E 'ERROR:|SCRIPT ERROR' ../out/physics.log; then exit 1; fi
export LIBGL_ALWAYS_SOFTWARE=1
timeout 1140 xvfb-run -a -s "-screen 0 1600x900x24" "$g" --verbose --audio-driver Dummy --fixed-fps 60 --quit-after 810 -- --review > ../out/drive.log 2>&1
tail -30 ../out/drive.log
if grep -E 'ERROR:|SCRIPT ERROR' ../out/drive.log; then exit 1; fi
test "$(find ../out -name 'link_*.png' | wc -l)" -eq 17
test "$(find ../out -name 'street_*.png' | wc -l)" -eq 48
for name in high_tide tyre_spray descent rapid_coast rapid_avenue foundry_day foundry_night mill_row mill_lodge bridge_west bridge_east wet_avenue market_lights runway_speed ridge runway low_shore outer_sea sinking sedan suv exotic luxury pickup trail coupe utility stunt_park stunt_loop suburb lemon_grove cedar_house modern_home grocer low_curve solana_curve pinecrest bellavista ironbridge aurelia red_mesa laguna port_azure kingswell devgarh low_market low_coast low_echo low_valley open_world regions yard ramp_run bridge river_lights hill homes crossing garden_drive garden_mobile garden_night vip race tuning low_world doon ghanta bazaar_night rajpur low_doon mustang fastback mustang_coast palm_row mustang_dusk terrace rescue utilities fuel pump hatch rally waterfront promenade daybreak pass_by coast highway market shops arcade monsoon speed rematch storm rain beach valley river night hero rear drift garage settings map controls; do test -s "../out/$name.png"; done
cat ../out/physics.log >> ../out/drive.log
tail -30 ../out/drive.log
grep -q 'RESULT PASS' ../out/drive.log
if grep -E 'ERROR:|SCRIPT ERROR' ../out/drive.log; then exit 1; fi
