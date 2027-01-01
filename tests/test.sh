#!/bin/sh
# Runs the headless tests. Usage: tests/test.sh [bump content soak ...]. A script error counts as a failure.
# soak is split into one process per core; every match is independent and seeded by its own settings.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
run() { # name, test, extra args
	godot --headless --fixed-fps 60 --path . res://tests/run.tscn -- "$2" $3 >"$out/$1" 2>&1 || echo "FAILED (exit code)" >>"$out/$1"
}
[ $# -eq 0 ] && set -- bump content
n=$(nproc)
for t in "$@"; do
	if [ "$t" = soak ]; then
		i=0; while [ $i -lt "$n" ]; do run "soak$i" soak "--shard=$i/$n" & i=$((i + 1)); done
	else run "$t" "$t" & fi
done
wait
cat "$out"/* | grep -vE '^(Godot Engine|$)' | awk 's[$0]++ < 2' | head -150
if grep -qE 'ERROR|FAIL' "$out"/*; then rm -r "$out"; echo "RESULT: FAILED"; exit 1; fi
rm -r "$out"; echo "RESULT: PASSED"
