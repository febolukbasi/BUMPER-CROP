#!/bin/sh
# Saves screenshots with software rendering. Usage: tests/shots.sh OUTDIR [scene ...]
cd "$(dirname "$0")/.." || exit 1
# tests/shots.sh ui runs the input and menu test instead.
if [ "$1" = ui ]; then
	xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --fixed-fps 60 --resolution 1280x720 --audio-driver Dummy res://tests/run.tscn -- ui --windowed 2>&1 | grep -E -A3 "^  |^ui|SCRIPT ERROR"; exit
fi
out=$1; shift; mkdir -p "$out"
[ $# -eq 0 ] && set -- menus carnival_crop breakfast_goose bath_just pinball_ball carnival_last
for o in "$@"; do
	xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --fixed-fps 60 --resolution 1280x720 --audio-driver Dummy res://tests/run.tscn -- shots --windowed "--out=$out" "--only=$o" >"$out/$o.log" 2>&1 &
done
wait
grep -hA3 "SCRIPT ERROR" "$out"/*.log | sort | uniq -c | sort -rn | head -20
