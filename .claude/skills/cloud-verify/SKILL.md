---
name: cloud-verify
description: Verify a change from a cloud session without a GPU (targeted tests, asset validation, GitHub CI and the free career-bot run) and prepare the GPU validation list for the owner's PC. Use before pushing or opening a PR from the cloud, and at integration checkpoints.
---

# Cloud verification

## Local (container)
- Godot: download the official 4.7.2 Linux build and verify it against SHA512-SUMS.txt; import once:
  `godot --headless --path game --import` (about 20 min the first time).
- Targeted tests after each change: `godot --headless --fixed-fps 60 --path game -s res://tests/run_tests.gd -- --only=a,b`;
  then `git checkout evidence/test_results.json`.
- Full suite only at checkpoints (about 20 min). Known container-only failure: `test_drift_harbour_autopilot` after
  `test_career2` or `test_city_01` (fails even on 1c9080d7 code here, passes on the GitHub runner).
- Never run the suite while another process edits game scripts: tests pick up half-written files.
- `python3 tools/asset_factory.py validate` after any asset change.

## GitHub (free, public repo)
- `ci` (logic + assets + city matrix) runs on push and PR; `career-bot` on pushes touching race/core/ai/cities;
  `build-windows` on PRs touching game/ (the Windows ZIP is the run's artifact). Read results with `gh api`
  (`actions/runs?head_sha=...`, job logs for `== N tests`). The cloud token cannot dispatch workflows (B30).

## GPU list for the owner
Keep one file per sprint in `docs/release/` naming each GPU-dependent change, the files, what to look at, the
baseline gpu_verify folder and a single targeted `py -3.10 tools/gpu_verify.py ...` command. Never report desktop or
CPU-render numbers as iPhone or game evidence.
