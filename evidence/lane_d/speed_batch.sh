#!/bin/bash
# Lane D moving-speed frames: speed_fov on a district (Low, phone profile), frozen pair at >= MIN km/h then 3 moving shots 3 s apart.
# Usage: TRACKS="nisantasi dolapdere yildirim" TODS="day sunset" MIN=190 bash evidence/lane_d/speed_batch.sh <outdir>
OUT="$1"; mkdir -p "$OUT"
SRC="evidence/screens/speed_fov"
for d in ${TRACKS:-nisantasi dolapdere yildirim}; do
  for t in ${TODS:-day}; do
    name="${d}_${t}_speed"
    touch "$OUT/.mark"; sleep 1
    bash tools/capture_queue_kill_after_summary.sh "$name" "$OUT" --capture=speed_fov --track=$d --tod=$t --min-kmh=${MIN:-190} --more=3 --preset=low --phone-profile > /dev/null
    find "$SRC" -maxdepth 1 -type f -newer "$OUT/.mark" -exec cp {} "$OUT/" \;
    git ls-files --others --exclude-standard "$SRC" | xargs -r rm -f
    find "$SRC" -maxdepth 1 -type f -name '*.png' -newer "$OUT/.mark" -delete
    git checkout -q -- "$SRC" 2>/dev/null
    echo "$name: $(grep -hE 'speed_fov:|FAIL|fail' "$OUT/$name.log" | tr '\n' ' ' | cut -c1-300)"
  done
done
