#!/bin/bash
# Pictures of the picoCAD models in every look, drawn the way Windows draws
# them (Vulkan, Mobile renderer), with no screen or graphics card needed:
#   tools/pico_shots.sh /path/to/godot OUTDIR [first look] [last look]
# Needs xvfb and, with no graphics card, mesa-vulkan-drivers. Then
# tools/pico_sheet.py puts them on numbered sheets.
set -e
godot="$1"; out="$(mkdir -p "$2" && cd "$2" && pwd)"; first="${3:-1}"; last="${4:-0}"
cd "$(dirname "$0")/.."
shot() {   # scene, window size, FROM
	XDG_DATA_HOME="$out/.home" OUT="$out" FROM="$3" TO="$last" xvfb-run -a -s "-screen 0 ${2}x24" \
		"$godot" --rendering-method mobile --rendering-driver vulkan --resolution "$2" --path . "res://tests/dev/$1.tscn"
}
shot pico_looks_shot 1520x440 "$((first - 1))"   # look_N.png: all the models, from this look to the last
shot pico_match_shot 1280x720 "$first"           # hand_N.png: in a match
