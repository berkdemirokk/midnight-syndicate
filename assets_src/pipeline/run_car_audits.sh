#!/bin/sh
# Runs the car_audit capture for each given car id (one Godot run per car), then prints draws = worst angle minus empty.
# Run from the repo root: sh assets_src/pipeline/run_car_audits.sh arden_bruiser kestrel_vanta ...
GODOT="C:/Users/berk/tools/godot/Godot_v4.7.2-stable_win64_console.exe"
for id in "$@"; do
  "$GODOT" --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=car_audit --car=$id --timeout=420 > /dev/null 2>&1
  py -3.10 -c "
import json,sys
d={a:json.load(open('evidence/screens/car_audit/$id'+'_'+a+'.json'))['perf']['draw_calls'] for a in ('empty','front34','side','rear34','top')}
print('AUDIT $id', max(d[a] for a in ('front34','side','rear34','top'))-d['empty'], d)
"
done
