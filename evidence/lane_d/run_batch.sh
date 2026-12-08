#!/bin/bash
# Lane D capture batch: per district, High night --at=1 (budget worst), High night 10 s, Low phone night 10 s, Low phone day.
# Usage: TRACKS="nisantasi dolapdere yildirim" KINDS="high_t1 high low_phone low_phone_day" bash evidence/lane_d/run_batch.sh <outdir>
# Waits while 3 Godot engine processes run machine-wide. Run ONE copy at a time: all copies write evidence/screens/tod_tracks.
OUT="$1"; mkdir -p "$OUT"
G="C:/Users/berk/tools/godot/Godot_v4.7.2-stable_win64_console.exe"
SRC="evidence/screens/tod_tracks"
# the console wrapper is a ~6 MB child; count only the real engine processes (> 50 MB)
busy() { tasklist //FO CSV //NH 2>/dev/null | grep -i '^"godot_v4' | awk -F'","' '{gsub(/[^0-9]/,"",$5); if ($5+0 > 50000) n++} END{print n+0}'; }
wait_slot() { while [ "$(busy)" -ge 3 ]; do sleep 20; done; }
run() { local name="$1"; shift; wait_slot
  local log="$OUT/log_$name.txt"
  touch "$OUT/.mark"; sleep 1
  timeout 1800 "$G" --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=tod_tracks "$@" > "$log" 2>&1 &
  local pid=$!
  # watchdog: the engine sometimes stays alive after the harness printed its exit line
  while kill -0 $pid 2>/dev/null; do
    if grep -q '^\[CAPTURE\] scenario=' "$log" 2>/dev/null; then
      sleep 20
      kill $pid 2>/dev/null
      # the console wrapper does not pass the kill on to the engine: end the engine of this run by its arguments
      powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='Godot_v4.7.2-stable_win64.exe'\" | Where-Object { \$_.CommandLine -like '*--capture=tod_tracks*$*' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force }" 2>/dev/null
      break
    fi
    sleep 5
  done
  wait $pid 2>/dev/null
  find "$SRC" -maxdepth 1 -type f -newer "$OUT/.mark" -exec cp {} "$OUT/" \;
  git ls-files --others --exclude-standard "$SRC" | xargs -r rm -f   # untracked sidecars of this run
  find "$SRC" -maxdepth 1 -type f -name '*.png' -newer "$OUT/.mark" -delete   # PNGs are ignored by git
  git checkout -q -- "$SRC" 2>/dev/null   # tracked sidecars back to their committed bytes
  echo "$name: $(grep -h 'COUNTS' "$log")"; }
for d in ${TRACKS:-nisantasi dolapdere yildirim}; do
  for k in ${KINDS:-high_t1 high low_phone low_phone_day}; do
    case $k in
      high_t1) run "${d}_high_t1" --only=$d:night --at=1 ;;
      high) run "${d}_high" --only=$d:night ;;
      low_phone) run "${d}_low_phone" --only=$d:night --preset=low --phone-profile ;;
      low_phone_day) run "${d}_low_phone_day" --only=$d:day --preset=low --phone-profile ;;
    esac
  done
done
