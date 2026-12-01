#!/usr/bin/env bash
# Run a targeted set of Godot logic tests (res://tests/run_tests.gd -- --only=a,b), with CI guards.
# Usage: tools/ci/run_godot_tests.sh <label> <comma-separated test names> [--min-cases N]
#  - Test names whose game/tests/<name>.gd does not exist yet are skipped (notice, not failure).
#    If none exist the whole entry is skipped and the job passes.
#  - Fails when the Godot log contains "SCRIPT ERROR" or "Parse Error", when Godot exits non-zero,
#    or when evidence/test_results.json is not a complete all-pass file.
#  - Writes evidence/logs/ci/<label>.log and evidence/ci_summary_<label>.txt.
# Needs `godot` on PATH and an imported project (godot --headless --path game --import).
set -uo pipefail
LABEL="${1:?label}"
TESTS="${2:?tests}"
MIN=1
if [ "${3:-}" = "--min-cases" ]; then MIN="${4:?}"; fi
cd "$(dirname "$0")/../.."
mkdir -p evidence/logs/ci
LOG="evidence/logs/ci/${LABEL}.log"
SUMMARY="evidence/ci_summary_${LABEL}.txt"

present=()
IFS=',' read -ra want <<< "$TESTS"
for t in "${want[@]}"; do
  t="${t// /}"
  [ -z "$t" ] && continue
  if [ -f "game/tests/${t}.gd" ]; then
    present+=("$t")
  else
    echo "::notice title=${LABEL}::skipped ${t}: game/tests/${t}.gd does not exist yet"
    echo "skipped: ${t} (file missing)" >> "$SUMMARY"
  fi
done
if [ "${#present[@]}" -eq 0 ]; then
  echo "::notice title=${LABEL}::no test file exists yet for this entry; skipped, not failed"
  echo "SKIPPED (no test files yet): $TESTS" | tee -a "$SUMMARY" > "$LOG"
  rm -f evidence/test_results.json
  exit 0
fi
ONLY="$(IFS=','; echo "${present[*]}")"

# A partial run merges into the results file: start from nothing.
rm -f evidence/test_results.json
godot --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- "--only=${ONLY}" 2>&1 | tee "$LOG"
code=${PIPESTATUS[0]}

fail=0
if grep -E "SCRIPT ERROR|Parse Error" "$LOG" > evidence/logs/ci/"${LABEL}"_errors.txt; then
  echo "::error title=${LABEL}::Godot log contains SCRIPT ERROR / Parse Error:"
  head -20 evidence/logs/ci/"${LABEL}"_errors.txt
  fail=1
fi
if [ "$code" -ne 0 ]; then
  echo "::error title=${LABEL}::run_tests.gd exited with $code"
  grep -E "^\[FAIL\]|^\[ERROR\]" "$LOG" | head -30
  fail=1
fi
if ! python3 tools/verify_test_evidence.py evidence/test_results.json --minimum "$MIN"; then
  fail=1
fi
echo "ran: ${ONLY}; godot exit ${code}; result $([ $fail -eq 0 ] && echo PASS || echo FAIL)" >> "$SUMMARY"
exit $fail
