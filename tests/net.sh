#!/bin/sh
# Real host and clients on this machine with fake delay and loss. Usage: tests/net.sh [ONE_WAY_LAG_MS LOSS_PERCENT PORT]
# Passes when every machine ends with the same scores, part owners, abilities and objects.
cd "$(dirname "$0")/.." || exit 1
lag=${1:-50}; loss=${2:-2}; port=${3:-24650}; d=$(mktemp -d)
# With SHOW=1, annie gets a real (software rendered) window, to catch client-only drawing errors.
go() { run="godot --headless"; [ "$1$SHOW" = annie1 ] && run="xvfb-run -a -s '-screen 0 640x360x24' godot --resolution 640x360 --audio-driver Dummy"
	eval "$run" --path . res://tests/run.tscn -- net "--out=$d/$1.json" "--lag=$lag" "--jitter=$((lag / 4))" --windowed "--loss=$loss" "--nick=$1" "--token=$1" --mode=crop --arena=carnival --quick "$2" "$3" ${4:+"$4"} >"$d/$1.log" 2>&1; }
go host --host --go "--port=$port" & sleep 1.5
go annie "--join=local:$port" & go bert "--join=local:$port" --rejoin &
wait
echo "== lag ${lag} ms each way, loss ${loss}%"
sed -i -E '/at exit|^WARNING: Leaked|^ +at: (~|cleanup)/d' "$d"/*.log   # engine shutdown noise
grep -hE "^  |ERROR|^ +at:" "$d"/*.log | awk 's[$0]++ < 1' | head -40
ok=0
for c in annie bert; do cmp -s "$d/host.json" "$d/$c.json" && echo "  ok   $c agrees with the host" || { ok=1; echo "  FAIL $c disagrees"; diff "$d/host.json" "$d/$c.json" | cut -c1-900; }; done
grep -qE "ERROR|FAIL" "$d"/*.log && ok=1
[ $ok = 0 ] && echo "RESULT: PASSED" || echo "RESULT: FAILED"; exit $ok
