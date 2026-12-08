#!/bin/bash
# Lane D capture batch: per district, High night --at=1 (budget worst), High night 10 s, Low phone night 10 s, Low phone day.
# Usage: TRACKS="nisantasi dolapdere yildirim" KINDS="high_t1 high low_phone low_phone_day" bash evidence/lane_d/run_batch.sh <outdir>
# Each run goes through tools/capture_queue_kill_after_summary.sh (slot wait, own-run kill after the summary). Run ONE copy at a time: all copies write evidence/screens/tod_tracks.
OUT="$1"; mkdir -p "$OUT"
G="C:/Users/berk/tools/godot/Godot_v4.7.2-stable_win64_console.exe"
SRC="evidence/screens/tod_tracks"
# the console wrapper is a ~6 MB child; count only the real engine processes (> 50 MB)
busy() { tasklist //FO CSV //NH 2>/dev/null | grep -i '^"godot_v4' | awk -F'","' '{gsub(/[^0-9]/,"",$5); if ($5+0 > 50000) n++} END{print n+0}'; }
wait_slot() { while [ "$(busy)" -ge 3 ]; do sleep 20; done; }
run() { local name="$1"; shift
  local log="$OUT/log_$name.txt"
  touch "$OUT/.mark"; sleep 1
  # shared queue (lead, day/premium-push d7d62928): waits for a GPU slot, ends only its own run 20 s after the summary line
  bash tools/capture_queue_kill_after_summary.sh "$name" "$OUT" --capture=tod_tracks "$@" > /dev/null
  mv -f "$OUT/$name.log" "$log"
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
      bays) run "${d}_bays" --only=$d:night "--spot=1605:1.5:2.6:0:40:2.2,1622:-1.5:2.4:0:0:0:701.5:38.6:227.3" ;;  # Dolapdere garage bays at layout s 1630 (left) and 1650 (right)
      low_phone_day) run "${d}_low_phone_day" --only=$d:day --preset=low --phone-profile ;;
      low_phone_sunset) run "${d}_low_phone_sunset" --only=$d:sunset --preset=low --phone-profile ;;
    esac
  done
done
