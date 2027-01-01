#!/bin/sh
# Runs the headless tests. Usage: tests/test.sh [bump content soak ...]. A script error counts as a failure.
# soak is split into one process per core; every match is independent and seeded by its own settings.
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
run() { # name, test, extra args
	godot --headless --fixed-fps 60 --path . res://tests/run.tscn -- "$2" $3 >"$out/$1" 2>&1 || echo "FAILED (exit code)" >>"$out/$1"
}
[ $# -eq 0 ] && set -- bump content abilities
n=$(nproc)
for t in "$@"; do
	if [ "$t" = soak ] || [ "$t" = balance ]; then
		i=0; while [ $i -lt "$n" ]; do run "$t$i" "$t" "--shard=$i/$n" & i=$((i + 1)); done
	else run "$t" "$t" & fi
done
wait
sed -i -E '/at exit|^WARNING: Leaked|^ +at: (~|cleanup)/d' "$out"/*   # engine shutdown noise
cat "$out"/* | grep -vE '^(Godot Engine|$)' | awk 's[$0]++ < 2' | head -150
cat "$out"/balance* 2>/dev/null | awk '$1=="share"{k=$2; i=3; while(i<=NF && $i !~ /^[0-9]/){k=k" "$i;i++} for(;i<=NF;i++){s[k]+=$i;n[k]++}} END{for(k in s) printf "  average %-26s %.2f  (%d cars)\n",k,s[k]/n[k],n[k]}' | sort
if grep -qE 'ERROR|FAIL' "$out"/*; then rm -r "$out"; echo "RESULT: FAILED"; exit 1; fi
rm -r "$out"; echo "RESULT: PASSED"
