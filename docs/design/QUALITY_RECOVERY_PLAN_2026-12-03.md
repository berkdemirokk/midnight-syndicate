# Quality recovery plan (2026-12-03)

Owner report: "the garage car is blurrier than before", "reflection waves on the car", "the asphalt should be better",
"everything is weak". The report is right. This file says what happened, why, and the order of the fixes. Status of
each step is kept at the end.

## What happened (measured)

1. **The reviewed image is not the played image.** A desktop install started on Medium: 3D at 0.85 scale, bilinear
   upscale, no anti-aliasing (settings.gd, graphics_preset.gd). The garage used the same profile. The capture harness
   defaults to High (capture.gd) and gpu_verify runs only Low and High, so of the evidence shots 1954 are High, 446 Low
   and 21 Medium, and no garage shot is Medium. Every before/after that was approved was sharper than the game the
   owner opened. The lower scale bought nothing on the owner's GPU: Bogaz day 2.67 ms at scale 1.0 against 2.68 ms at
   0.67 (RTX 5060 Ti, evidence/gpu_verify/20261202_095647; desktop numbers).
2. **The garage look slid down in four approved steps** (GPU frames 11-29 to 12-02, compared at the same scale):
   - 11-30: the default car went from red with an orange livery to the maker white with stripes at 0.3 of the paint
     (grey). White at metallic 0.32 in a dark room reads grey; the hood blooms over the 1.4 glow threshold.
   - 12-01: probe box projection off and the studio photo turned (grey wash): hood highlight p99 0.94 -> 0.65.
   - 12-02 (6370fa56, 4682d3ce): fit-to-free-rect framing, front view car 630 -> 950 px. Every flaw is 1.5x larger.
   - 12-02 (6370fa56: turntable albedo 0.032 -> 0.018; 3671c69d: the studio photo in the paint cut at 0.8, stronger
     and with a sharper mip). Everything the paint mirrors below the horizon is now black: lower-door luma p10
     0.184 -> 0.020, upper/lower contrast 1.32 -> 2.46. The source-panel ripple of the Tenko R shows as dark waves.
     Sharp reflected edges show a rippled body; smooth gradients hide it. The same additive photo pass is what
     clipped the red paint (6 % of red pixels at R >= 250 before, 41 % after; the lights did not change).
3. **Asphalt.** The dry day road reads pale grey on 7 of 8 Istanbul tracks (about 130/255 sRGB beside the car, cloud
   frames evidence/cloud_lavapipe/tod_tracks and the GPU frames of 12-02): asphalt_02 albedo (linear luminance 0.114)
   x 1.2 day multiplier x track lift x sun. Anisotropy stayed at the engine's 4x, so the road mips blur about 6 m
   ahead of the chase camera.
   The scan itself (Poly Haven asphalt_02) has a crack through the whole tile; the shader repeats the tile every 3 m
   in world space, so every road shows a straight dark line every 3 m (clear by day and at sunset, hidden at night).
   The multiplier is written into a colour uniform, so the engine converts it from sRGB: 1.2 is really x1.52, the
   Taksim and Maslak lifts x2.78 and x3.87.
4. **The cloud frames of the garage were unlit.** The CPU renderer (lavapipe) drops the diffuse term of every
   directional light once one of them casts shadows (evidence/cloud_lavapipe/README.md). The garage key is shadowed
   on every preset, so every cloud garage frame before 2026-12-03 showed a flat grey car and no light change had an
   effect. `GALLIVM_PERF=nopt` fixes it; with it the cloud frame matches the owner's GPU frames.
5. **Desktop builds the phone's level of detail.** Taksim, Nisantasi, Dolapdere and Yildirim swap buildings to their
   simple model at 18 m on every preset (an iPhone budget cut), and the far-building pictures were capped at 512 px.
6. **Cloud session 24** spent its effort on memory, performance and robustness, judged visual changes by numbers
   (PSNR, zebra p99) and showed the owner 960x540 software frames. The texture compression of 12-02 did not touch
   the garage reflection source and is reverted (5110e4ec).

## Why (process)

- Reviews ran on a preset the player does not get.
- No fixed best-frame reference: each change was compared with the frame before it, so the look drifted one approved
  step at a time.
- Decisions by metric instead of by the picture.

## Plan

Each step: same-camera before/after render, looked at; a change that looks worse is reverted. Cloud frames are CPU
(lavapipe) renders of the real game code; the final look and every frame time need the owner's GPU.

| # | Step | Proof |
|---|---|---|
| 1 | Sharpness: showroom profile (garage, menu stage: native scale + MSAA 4x on desktop Medium/High), desktop default High on a discrete GPU with a one-time settings migration, anisotropy 16x on Medium/High | garage overview + front at `--preset=medium`, before/after crops |
| 2 | Garage look: floor bounce and a soft ground term in the paint mirror (no black band), softer mirror edges on a rippled body, glow off the paint, light paints not blown out; then default livery and framing | look-dev sweep on white, red and blue; reference frame 11-29 `5beffe7b` |
| 3 | Asphalt: darker dry day road, per track before/after | 8 day frames Low + High |
| 4 | Fleet materials: anisotropic filter on car textures, tyres, rims, lamps, glass; weakest cars from the vehicle audit | car_audit frames |
| 5 | Guard rails: golden reference frames in the repo, compare script, captures on the player's default preset | docs + tool |

Owner-only: one GPU verification run at the end (docs/release/HARDWARE_VALIDATION_CHECKLIST.md), iPhone checks, and the
Tenko R body (hand remodel or a cleaner CC0/CC BY source): step 2 lowers the contrast of the ripple, it does not change
the panel shape.

## Status

| # | State | Commit | Evidence |
|---|---|---|---|
| 1 | done in the cloud (CPU frames); GPU look and frame time still to confirm on the owner's PC | see git log for "Sharpness" | evidence/cloud_lavapipe/garage_sharpness_step1 |
| 2 | done in the cloud (CPU frames, High, six paints, four views); GPU look to confirm on the owner's PC. Not done: default livery (owner's taste call: white or red starter car), and the Tenko R body itself | "Garage light rig" | evidence/cloud_lavapipe/garage_rig_2026-12-03 (before/after, colours, golden side-by-side) |
| 3 | pending | | |
| 4 | pending | | |
| 5 | done: render block and unlit-frame warning in every sidecar, golden manifest (11 RTX frames, ranges provisional), compare tool, review rules in CLAUDE.md and AGENTS.md | `12f58821` | docs/quality/GOLDEN_FRAMES.md, evidence/golden/manifest.json |
