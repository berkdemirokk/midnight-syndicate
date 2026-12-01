#!/bin/sh
# One car, whole loop: rebuild its GLBs (deform + prepare), LOD3, Godot import, car_audit capture (GPU lock held for the capture).
# Run from the repo root with APPDATA set to an empty scratch folder:  sh tools/car_cycle.sh <car_id> [<car_id> ...]
GODOT="C:/Users/berk/tools/godot/Godot_v4.7.2-stable_win64_console.exe"
LOCK="C:/Users/berk/car race/.claude/gpu_lock"
py -3.10 assets_src/pipeline/rebuild_vehicles.py "$@" || exit 1
py -3.10 assets_src/pipeline/make_lod3_all.py "$@" || exit 1
"$GODOT" --headless --audio-driver Dummy --path game --import > /dev/null 2>&1
while [ -d "$LOCK" ]; do sleep 15; done
mkdir "$LOCK"
sh assets_src/pipeline/run_car_audits.sh "$@"
rmdir "$LOCK"
