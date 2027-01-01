#!/bin/sh
# Real host and clients on this machine with fake delay and loss. Usage: tests/net.sh [ONE_WAY_LAG_MS LOSS_PERCENT]
# Passes when every machine ends with the same scores, part owners, abilities and objects.
cd "$(dirname "$0")/.." || exit 1
lag=${1:-50}; loss=${2:-2}; d=$(mktemp -d)
go() { godot --headless --path . res://tests/run.tscn -- net "--out=$d/$1.json" "--lag=$lag" "--jitter=$((lag / 4))" "--loss=$loss" "--nick=$1" "--token=$1" --mode=crop --arena=carnival --quick $2 $3 $4 >"$d/$1.log" 2>&1; }
go host --host --go & sleep 1.5
go annie --join=local & go bert --join=local --rejoin &
wait
echo "== lag ${lag} ms each way, loss ${loss}%"
grep -hE "^  |ERROR|^ +at:" "$d"/*.log | head -40
ok=0
for c in annie bert; do cmp -s "$d/host.json" "$d/$c.json" && echo "  ok   $c agrees with the host" || { ok=1; echo "  FAIL $c disagrees"; diff "$d/host.json" "$d/$c.json" | cut -c1-900; }; done
grep -qE "ERROR|FAIL" "$d"/*.log && ok=1
[ $ok = 0 ] && echo "RESULT: PASSED" || echo "RESULT: FAILED"; exit $ok
