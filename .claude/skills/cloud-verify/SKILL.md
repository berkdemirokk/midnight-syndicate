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

## CPU look frames (lavapipe)
- Real capture-harness frames on the CPU: `GALLIVM_PERF=nopt VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
  xvfb-run -a -s "-screen 0 1280x720x24" godot --path game --audio-driver Dummy --resolution 960x540
  res://devtools/capture_boot.tscn -- --capture=<scenario> [--preset=..]`. Look only, never performance.
- `GALLIVM_PERF=nopt` is not optional: without it llvmpipe drops the diffuse term of every directional light once a
  shadowed DirectionalLight3D is on (garage on every preset, day races on Medium/High), and the frame is unlit.
  Check a new frame against a GPU frame of the same scene before deciding anything from it
  (evidence/cloud_lavapipe/README.md).
- Move the frames to evidence/cloud_lavapipe/<scenario>/; never overwrite GPU frames in evidence/screens.
- Every capture log starts with `[CAPTURE] run preset=.. profile=.. adapter_type=.. lighting_valid=..` and every
  sidecar has a `render` block. `lighting_valid=false` (or `[CAPTURE] !!! UNLIT FRAMES`) means GALLIVM_PERF=nopt was
  missing: do not keep or review those frames, run again.
- After moving the frames: `godot --headless --path game -s res://devtools/golden_compare.gd --
  --candidate=evidence/cloud_lavapipe --out=evidence/tmp/golden_cloud`, then look at every side-by-side (GPU golden
  left, cloud frame right). A 960x540 CPU frame skips the sharpness ranges and gets a CPU-frame warning.
- `cap.shot()` runs a 70-frame perf probe after every shot (over a minute at 1920x1080 on the CPU): a look-only
  scenario that needs many frames saves the viewport image itself. The harness `--timeout` counts game seconds, and a
  CPU frame advances at most about 0.13 game seconds.

## GitHub (free, public repo)
- `ci` (logic + assets + city matrix) runs on push and PR; `career-bot` on pushes touching race/core/ai/cities;
  `build-windows` on PRs touching game/ (the Windows ZIP is the run's artifact). Read results with `gh api`
  (`actions/runs?head_sha=...`, job logs for `== N tests`). The cloud token cannot dispatch workflows (B30).

## GPU list for the owner
Keep one file per sprint in `docs/release/` naming each GPU-dependent change, the files, what to look at, the
baseline gpu_verify folder and a single targeted `py -3.10 tools/gpu_verify.py ...` command. Never report desktop or
CPU-render numbers as iPhone or game evidence. Name the `look_<preset>/` and `golden_<preset>/` folders of the
gpu_verify run the owner should open.
