#!/bin/bash
# A Windows build of the last commit, made in a copy so the repo is untouched:
#   tools/pico_build.sh /path/to/godot OUTDIR            the normal game
#   tools/pico_build.sh /path/to/godot OUTDIR --looks    the same, plus F8 to flip through PicoLooks
# Needs the 4.7.2 export templates installed.
set -e
godot="$(realpath "$1")"; mkdir -p "$2"; out="$(cd "$2" && pwd)"
repo="$(cd "$(dirname "$0")/.." && pwd)"; copy="$(mktemp -d)"
git clone -q "$repo" "$copy/game"
cd "$copy/game"
if [ "$3" = "--looks" ]; then
	sed -i '0,/custom_features=""/s//custom_features="pico_looks"/' export_presets.cfg   # (preset 0: Windows Desktop)
fi
"$godot" --headless --path . --editor --quit > /dev/null 2>&1 || true   # (the first import declares the classes...)
"$godot" --headless --path . --editor --quit                             # (...the second uses them)
"$godot" --headless --path . --export-release "Windows Desktop" "$out/BurrowWars.exe"
echo "built in $out from $(git rev-parse --short HEAD); the copy is still in $copy"
