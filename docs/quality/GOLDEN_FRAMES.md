# Golden frames: how a look change is reviewed

Why this exists: the look regressed while every single step looked fine. Reviews ran on frames the player never
sees, each change was compared with the frame before it, and cloud frames were rendered without direct light.

## Rules
1. Review on the preset the player gets. A desktop player gets High or Medium on the desktop detail profile, a
   phone gets its tier on the phone profile. A capture forced to another preset or profile shows another game.
   Every capture sidecar (`<shot>.json`) has a `render` block: preset, 3D scale, MSAA, post AA, anisotropy,
   viewport size, adapter, `phone_profile`, `showroom`, `lighting_valid`. Quote it with the frame.
2. Compare with the golden frame, never with the previous frame. Ten small steps that each look "about the same"
   add up to a regression. The golden set is `evidence/golden/manifest.json`.
3. The picture decides. `golden_compare` puts the golden on the left and the candidate on the right; a person looks
   at every pair. The numbers (mean luma, p10, p90, clipped share, mean gradient per region) are tripwires that tell
   you where to look. A pair that passes the numbers and looks worse is a regression. A pair that trips a range and
   looks better is a reason to re-baseline, with the owner's approval.
4. Cloud frames are CPU frames. They need `GALLIVM_PERF=nopt`: without it Mesa llvmpipe drops the direct diffuse
   light of every directional light once one of them casts shadows. The harness then prints
   `[CAPTURE] !!! UNLIT FRAMES` and writes `"lighting_valid": false`; such a frame is not evidence and
   `golden_compare` rejects it. A lit CPU frame shows the look only, never performance, and never replaces the GPU
   frame of the same view. Older cloud frames have no `render` block: evidence/cloud_lavapipe/README.md lists them.
5. Budgets are measured on the phone profile, the look is judged on the desktop profile. `tools/gpu_verify.py` does
   both and names the profile and the preset on every row. Desktop numbers are never phone numbers.

## Compare
```
godot --headless --path game -s res://devtools/golden_compare.gd -- --manifest=evidence/golden/manifest.json --candidate=<dir> [--out=<dir>]
```
- `<dir>` holds `<scenario>/<shot>.png` as the harness writes them: `evidence/screens` after a capture run,
  `evidence/gpu_verify/<stamp>/look_high` after a gpu_verify run (it runs the comparison itself, into
  `golden_<preset>/`), `evidence/cloud_lavapipe` for cloud frames. Paths are relative to the repository root.
- Output (default `evidence/tmp/golden_compare`, not committed): one `<id>__golden_left__candidate_right.png` per
  frame and `golden_report.json` with both sets of region metrics and the broken ranges.
- Exit 0: every range holds. Exit 1: a range is broken, a candidate is missing or unlit, or a golden cannot be
  verified. Exit 2: bad arguments or manifest.
- A capture run overwrites `evidence/screens`, where the goldens live. Each golden is pinned by commit and sha256:
  when the file on disk no longer matches, the tool reads the pinned version through `git archive`. A clone too
  shallow to hold that commit reports `golden_unavailable`.
- A candidate of another size is scaled for the picture; its sharpness ranges are skipped and the report says so.
- Warnings name a preset that differs from the golden's and a CPU frame. Read them before the pictures.
- All `ok`: still open the pairs. Ranges are wide on purpose and cannot see shape, colour or composition.
- While `ranges_status` in the manifest is `provisional`, gpu_verify reports broken ranges without failing the run.
  A golden frame a run did not capture (quick mode has no sunset) is listed as candidate missing and never fails it.

## Re-baseline
Only from GPU frames of the owner's machine, on the preset named in the manifest, and only after the owner has
looked at them and said they are the new reference.
1. Capture and commit the frames (`evidence/screens/...` or a `evidence/gpu_verify/<stamp>/look_<preset>/` folder).
2. In the manifest set `golden` (path) and `commit` (the commit that holds exactly that file) of each replaced
   frame and empty its `sha256` (`""`; step 3 fills it in from the file on disk, which must still be the committed
   one). Update `captured`, `captured_from`, `reference_for`, `known_weak`. Adjust region rects if the framing
   moved. Never copy, edit or delete an image for this.
3. `godot --headless --path game -s res://devtools/golden_compare.gd -- --suggest` writes
   `evidence/tmp/golden_compare/manifest_suggested.json`: sha256, size, golden metrics and ranges recomputed from
   the goldens with the manifest's `tolerance`.
4. Read the suggested ranges, widen or open by hand where a planned change needs room (say why in `ranges_note`),
   copy the file over the manifest, run the comparison with `--candidate=` set to the folder the goldens are in
   (`evidence/screens` or that `look_<preset>` folder): it must exit 0.
5. Set `ranges_status` to `final` once the owner has accepted the set; from then on a broken range fails gpu_verify.
