#!/bin/bash
# Nisantasi pavement diagnostic: spot cameras down onto both pavements, and mesh-ray picks at the race view.
source <(sed -n '/^busy()/p;/^wait_slot()/p' evidence/lane_d/run_batch.sh)
wait_slot
OUT=evidence/lane_d/diag/ns; mkdir -p $OUT
timeout 1200 "C:/Users/berk/tools/godot/Godot_v4.7.2-stable_win64_console.exe" --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=tod_tracks --only=nisantasi:day --preset=low --phone-profile "--spot=150:6.5:1.8:6.5:7:0,150:-6.5:1.8:-6.5:7:0,640:6.5:2.5:3:14:0" "--diag-ray=1500,700;1700,600;300,500" > $OUT/log.txt 2>&1 &
pid=$!
while kill -0 $pid 2>/dev/null; do grep -q '^\[CAPTURE\] scenario=' $OUT/log.txt && { sleep 15; kill $pid; powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='Godot_v4.7.2-stable_win64.exe'\" | Where-Object { \$_.CommandLine -like '*--spot=150*' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force }"; break; }; sleep 5; done
cp evidence/screens/tod_tracks/nisantasi_day_low_spot_*.png $OUT/ 2>/dev/null
git ls-files --others --exclude-standard evidence/screens/tod_tracks | xargs -r rm -f
rm -f evidence/screens/tod_tracks/nisantasi_day_low_spot_*.png
git checkout -q -- evidence/screens/tod_tracks
grep "mesh ray" $OUT/log.txt | cut -c1-600
