#!/bin/bash
# A Windows build of the last commit, made in a copy so the repo is untouched:
#   tools/pico_build.sh /path/to/godot OUTDIR
# Needs the 4.7.2 export templates installed.
set -e
godot="$(realpath "$1")"; mkdir -p "$2"; out="$(cd "$2" && pwd)"
repo="$(cd "$(dirname "$0")/.." && pwd)"; copy="$(mktemp -d)"
git clone -q "$repo" "$copy/game"
cd "$copy/game"
"$godot" --headless --path . --editor --quit > /dev/null 2>&1 || true   # (the first import declares the classes...)
"$godot" --headless --path . --editor --quit                             # (...the second uses them)
"$godot" --headless --path . --export-release "Windows Desktop" "$out/BurrowWars.exe"
echo "built in $out from $(git rev-parse --short HEAD); the copy is still in $copy"
