#!/bin/bash
# usage: run.sh  -> builds the source and renders 3 quick views (+ top/front/rear) to out/
cd "$(dirname "$0")"
B="C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
"$B" -b --factory-startup -P build_kagero.py -- kagero.json "$PWD/out/kagero_source.glb" 2>&1 | grep -v "INFO\|^$\|Blender" | tail -${1:-12}
"$B" -b --factory-startup -P preview.py -- "$PWD/out/kagero_source.glb" "$PWD/out/pv" 2>&1 | grep -i "error\|Traceback" | head
