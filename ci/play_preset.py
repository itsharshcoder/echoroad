"""Prepare or validate a Play bundle preset in a disposable hosted checkout."""
import argparse
import configparser
import pathlib
import re

project = pathlib.Path(__file__).resolve().parents[1] / "game"
source = project / "export_presets.cfg"
parser = argparse.ArgumentParser()
parser.add_argument("--prepare", action="store_true")
parser.add_argument("--previous-code", type=int, default=2)
parser.add_argument("--code", type=int, required=True)
parser.add_argument("--version", required=True)
args = parser.parse_args()
if not 0 <= args.previous_code < args.code <= 2100000000:
    parser.error("Version code must advance past the last published build")
if not re.fullmatch(r"[0-9]+(?:\.[0-9]+){1,3}(?:-[a-z0-9.]+)?", args.version):
    parser.error("Invalid version name")

cfg = configparser.ConfigParser(interpolation=None)
cfg.read(source)
base = cfg["preset.0"]
options = cfg["preset.0.options"]
if base["platform"] != '"Android"' or options["package/unique_name"] != '"in.echoroads.drive"':
    parser.error("Android package identity changed")
if args.code <= int(options["version/code"]):
    parser.error("Choose a code higher than the development baseline")
if any(options.get(key) != "true" for key in ("architectures/arm64-v8a", "package/signed")):
    parser.error("Signing and arm64 are required")
if any(v == "true" for k, v in options.items() if k.startswith("permissions/")):
    parser.error("Review changed permissions before release")
cfg["preset.1"] = dict(base, name='"Play Bundle"', runnable="false",
                       export_path='"../out/Echo-Roads.aab"')
cfg["preset.1.options"] = dict(options)
cfg["preset.1.options"].update({
    "gradle_build/use_gradle_build": "true",
    "gradle_build/export_format": "1",
    "version/code": str(args.code),
    "version/name": '"'+args.version+'"',
})
if args.prepare:
    with source.open("w", encoding="utf-8", newline="\n") as output:
        cfg.write(output, space_around_delimiters=False)
print("Play preset validated", args.version, args.code)
