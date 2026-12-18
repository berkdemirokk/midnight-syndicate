#!/bin/bash
# build + side outline overlay on the sheet side crop (422 px/m, front axle at x=430, ground at y=625)
cd "$(dirname "$0")"
B="C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
S=C:/Users/berk/AppData/Local/Temp/claude/s/029038929716/scratchpad/k
if [ "$1" != "nobuild" ]; then "$B" -b --factory-startup -P build_kagero.py -- kagero.json "$PWD/out/kagero_source.glb" 2>&1 | grep -i "Traceback\|Error\|total" | head; fi
"$B" -b --factory-startup -P ortho.py -- "$PWD/out/kagero_source.glb" "$PWD/out/or" 2>&1 | grep -i "Traceback"
py -3.10 outline.py $S/side.png out/or_side.png out/outline_side.png
for v in front rear; do py -3.10 outline.py $S/$v.png out/or_$v.png out/outline_$v.png; done
