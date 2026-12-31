#!/usr/bin/env bash
set -euo pipefail
mkdir -p web checks
base=https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable
curl -fsSL --retry 3 "${base}_linux.x86_64.zip" -o engine.zip
echo 'df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  engine.zip' | sha256sum -c -
unzip -q engine.zip
g="$PWD/Godot_v4.8-stable_linux.x86_64"
chmod +x "$g"
curl -fsSL --retry 3 "${base}_export_templates.tpz" -o templates.zip
echo 'b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78  templates.zip' | sha256sum -c -
mkdir -p "$HOME/.local/share/godot/export_templates/4.8.stable"
unzip -jo templates.zip 'templates/web*.zip' -d "$HOME/.local/share/godot/export_templates/4.8.stable"
# Only the disposable Web job checkout gets this preset.
cat > game/export_presets.cfg <<'EOF'
[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="data/*.json"
exclude_filter="tests/*"
export_path="../web/index.html"
[preset.0.options]
variant/thread_support=true
vram_texture_compression/for_desktop=true
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
EOF
# Keep the full texture dimensions. Encode the PC pack for GPU sampling
# without generating unused Android variants in this disposable checkout.
sed -i -e 's|import_etc2_astc=true|import_s3tc_bptc=true|' -e '/^texture={/a "compress/mode": 2,' game/project.godot
"$g" --headless --path game --editor --import > checks/import.log 2>&1
"$g" --headless --path game --export-release Web "$PWD/web/index.html" > checks/export.log 2>&1 || { tail -40 checks/export.log; exit 1; }
du -h web/*
python3 -m venv "$RUNNER_TEMP/preview"
"$RUNNER_TEMP/preview/bin/pip" install -q playwright
"$RUNNER_TEMP/preview/bin/python" -u ci/browser_check.py 2>&1 | tee checks/drive.log
