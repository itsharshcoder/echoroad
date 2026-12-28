#!/usr/bin/env bash
set -euo pipefail
: "${RUNNER_TEMP:?Run in GitHub Actions}"
export JAVA_HOME="$JAVA_HOME_17_X64"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.1.0"
tools="$ANDROID_HOME/build-tools/36.1.0"
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends xvfb xauth libgl1-mesa-dri
root="$PWD"
out="$root/out"
mkdir -p "$out"
cd "$RUNNER_TEMP"
version=4.8-stable
base="https://github.com/godotengine/godot/releases/download/$version/Godot_v$version"
curl -fsSL --retry 4 "${base}_linux.x86_64.zip" -o engine.zip
curl -fsSL --retry 4 "${base}_export_templates.tpz" -o templates.zip
sha256sum --check <<'HASHES'
df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  engine.zip
b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78  templates.zip
HASHES
unzip -qo engine.zip
godot="$RUNNER_TEMP/Godot_v${version}_linux.x86_64"
chmod +x "$godot"
templates="$HOME/.local/share/godot/export_templates/4.8.stable"
mkdir -p "$templates"
unzip -qjo templates.zip 'templates/android_debug.apk' 'templates/android_release.apk' 'templates/android_source.zip' -d "$templates"
cd "$root/game"
"$godot" --version
"$godot" --headless --editor --import
"$godot" --headless --script res://tests/smoke.gd
export LIBGL_ALWAYS_SOFTWARE=1
xvfb-run -a -s "-screen 0 1600x900x24" "$godot" --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 --quit-after 200 -- --review
test -s "$out/coast.png"
test -s "$out/market.png"

export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$RUNNER_TEMP/phone.keystore"
trap 'rm -f "$GODOT_ANDROID_KEYSTORE_DEBUG_PATH"' EXIT
umask 077
if [[ -n "${ECHO_KEYSTORE_B64:-}" ]]; then
  : "${GODOT_ANDROID_KEYSTORE_DEBUG_USER:?Missing ECHO_KEY_ALIAS}"
  : "${GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD:?Missing ECHO_KEY_PASSWORD}"
  printf %s "$ECHO_KEYSTORE_B64" | base64 --decode > "$GODOT_ANDROID_KEYSTORE_DEBUG_PATH"
  unset ECHO_KEYSTORE_B64
  package=in.echoroads.drive
else
  # Isolate one-off checks from the upgradeable game and any future saves.
  package=in.echoroads.check.r${GITHUB_RUN_ID}a${GITHUB_RUN_ATTEMPT}
  sed -i "s/in\.echoroads\.drive/$package/" export_presets.cfg
  export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
  export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
  keytool -genkeypair -keystore "$GODOT_ANDROID_KEYSTORE_DEBUG_PATH" -alias androiddebugkey \
    -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 3650 \
    -dname "CN=Android Debug,O=Echo Roads,C=IN" -noprompt
  echo "::warning::One-off launch check. Configure repository signing secrets before testing in-place updates."
fi
apk="$out/Echo-Roads.apk"
"$godot" --headless --export-debug Android "$apk"
test -s "$apk"
"$tools/apksigner" verify --verbose "$apk"
"$tools/zipalign" -c -P 16 4 "$apk"
"$tools/aapt" dump badging "$apk" > "$out/report.txt"
grep -F "package: name='$package'" "$out/report.txt"
# aapt badging omits launchers defined through activity aliases.
apkanalyzer manifest print "$apk" > "$out/manifest.xml"
python3 "$root/ci/launcher.py" "$out/manifest.xml" | tee -a "$out/report.txt"
# Catch any future template that excludes Android 8.0 (API 26).
minimum="$(sed -n "s/^sdkVersion:'\([0-9]*\)'.*/\1/p" "$out/report.txt")"
test -n "$minimum" && test "$minimum" -le 26 || { echo "Check minimum SDK"; exit 1; }
grep -F "targetSdkVersion:'36'" "$out/report.txt"
for abi in armeabi-v7a arm64-v8a; do
  unzip -Z1 "$apk" "lib/$abi/*.so" | tee -a "$out/report.txt" | grep -E 'libgodot(_android)?\.so$'
done
if "$tools/aapt" dump permissions "$apk" | grep -E 'android.permission.(INTERNET|ACCESS_FINE_LOCATION|RECORD_AUDIO)'; then
  echo "Unexpected permission"; exit 1
fi
stat -c '%s bytes' "$apk" | tee -a "$out/report.txt" "$GITHUB_STEP_SUMMARY"
sha256sum "$apk" | tee -a "$out/report.txt"
