#!/bin/sh
# Contact sheet of screenshots: tools/sheet.sh OUT.png COLUMNSxROWS in1.png in2.png ...
o=$1; t=$2; shift 2; i=0; d=$(mktemp -d)
for f in "$@"; do cp "$f" "$d/$(printf %03d $i).png"; i=$((i + 1)); done
ffmpeg -v error -y -i "$d/%03d.png" -vf "scale=960:-1,tile=$t" -frames:v 1 "$o"
