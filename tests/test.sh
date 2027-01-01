#!/bin/sh
# Runs the headless tests. Usage: tests/test.sh [bump|content|soak ...]. A script error counts as a failure.
cd "$(dirname "$0")/.." || exit 1
bad=0
for t in "${@:-bump content}"; do for k in $t; do
	out=$(godot --headless --fixed-fps 60 --path . res://tests/run.tscn -- "$k" 2>&1) || bad=1
	echo "$out" | grep -vE '^(Godot Engine|$)'
	echo "$out" | grep -q 'ERROR' && bad=1
done; done
exit $bad
