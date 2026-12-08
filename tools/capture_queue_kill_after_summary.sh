#!/bin/bash
# One capture run with the shared-GPU rules (Git Bash on Windows), for queues of captures from any lane.
#   - waits until fewer than 3 heavy Godot processes (> 100 MB) run machine-wide;
#   - runs capture_boot off-screen, silent, log in <log_dir>/<name>.log;
#   - the capture can hang on quit after its "[CAPTURE] scenario=" summary line (seen 2026-12-08: a run held a GPU slot
#     for 30 min after its shot was written): 20 s after that line it ends this run's Godot only (the console wrapper and
#     its child), never another lane's process. Hard cap 1800 s.
# Usage (from the repo root):
#   tools/capture_queue_kill_after_summary.sh <name> <log_dir> --capture=<scenario> [scenario args...]
# Queue: call it once per capture, one after another, e.g. in a script run in the background.
set -u
name=$1; logdir=$2; shift 2
G="${GODOT:-C:/Users/berk/tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
mkdir -p "$logdir"
log="$logdir/$name.log"
heavy() { tasklist | grep -i 'Godot_v4.7.2-stable_win64 ' | awk '{gsub(/[.,]/,"",$5); if ($5+0 > 100000) n++} END{print n+0}'; }
while [ "$(heavy)" -ge 3 ]; do sleep 20; done
echo "== $name $(date +%T)"
"$G" --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- "$@" > "$log" 2>&1 &
pid=$!; t=0
while kill -0 $pid 2>/dev/null && [ $t -lt 1800 ]; do
  if grep -q "\[CAPTURE\] scenario=" "$log"; then sleep 20; break; fi
  sleep 5; t=$((t+5))
done
if kill -0 $pid 2>/dev/null; then
  wpid=$(cat /proc/$pid/winpid 2>/dev/null)
  powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter 'ParentProcessId=$wpid' | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force }; Stop-Process -Id $wpid -Force -ErrorAction SilentlyContinue"
  echo "ended hung run $wpid"
fi
echo "done $(date +%T)"
grep -E "\[CAPTURE\]" "$log" | head -4
