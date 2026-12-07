#!/usr/bin/env bash
# Fail (exit 1) when a Godot log contains "SCRIPT ERROR" or "Parse Error".
# Usage: tools/ci/check_godot_log.sh <log> [<log>...]
set -uo pipefail
rc=0
for f in "$@"; do
  if grep -nE "SCRIPT ERROR|Parse Error" "$f" | head -20 | grep .; then
    echo "::error::script errors in $f"
    rc=1
  fi
done
exit $rc
