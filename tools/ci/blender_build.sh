#!/usr/bin/env bash
# Run the Blender asset builds that exist, then the determinism report. Linux, Blender on PATH as `blender`.
# Writes: build/ci/blender_build.log, build/ci/determinism.md, build/ci/written_files.txt, build/ci/glbs.txt
# Steps whose script/config does not exist are skipped with a notice. Any failing build fails the script (after trying all).
set -uo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/ci
LOG=build/ci/blender_build.log
: > "$LOG"
MARK=build/ci/.start_marker
touch "$MARK"; sleep 1
rc=0
run() { echo "+ $*" | tee -a "$LOG"; "$@" >> "$LOG" 2>&1 || { echo "::error::failed: $*"; rc=1; }; }

KIT=assets_src/world/kit_barcelona/build_barcelona.py
if [ -f "$KIT" ]; then
  run blender --background --factory-startup --python "$KIT" -- build
else
  echo "::notice::$KIT does not exist yet; Barcelona kit build skipped"
fi

shopt -s nullglob
cfgs=(assets_src/world/tracks/configs/barcelona_*.json)
if [ "${#cfgs[@]}" -eq 0 ]; then
  echo "::notice::no assets_src/world/tracks/configs/barcelona_*.json yet; track builds skipped"
fi
for cfg in "${cfgs[@]}"; do
  run blender --background --factory-startup --python assets_src/world/tracks/build_road.py -- --config "$cfg"
  run python3 assets_src/world/tracks/build_layout.py --config "$cfg"
done

# Every file the builds wrote (rewritten files count even when the bytes are identical).
find assets_src -type f -newer "$MARK" -not -path '*/__pycache__/*' -not -name '*.pyc' | sort > build/ci/written_files.txt
grep -i '\.glb$' build/ci/written_files.txt > build/ci/glbs.txt || true
echo "written: $(wc -l < build/ci/written_files.txt) files, $(wc -l < build/ci/glbs.txt) GLBs"
python3 tools/ci/determinism_report.py build/ci/determinism.md @build/ci/written_files.txt
if grep -nE "Traceback|Error:" "$LOG" | head -10 | grep .; then echo "::warning::errors printed in the Blender log (see blender_build.log)"; fi
exit $rc
