#!/bin/bash
cd "$(dirname "$0")"
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --factory-startup -P build_lumessa.py -- lumessa.json "$PWD/out/lumessa_source.glb" 2>&1 | grep -E "Error|Traceback|TRIS|line " | head -8
