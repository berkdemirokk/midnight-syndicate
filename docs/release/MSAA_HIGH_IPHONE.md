# MSAA 2x on High (Quality) for iPhone: check and proposal (2026-12-08, lane F)

Source: docs/research/NFS_ASPHALT_STUDY_2026-12-08.md, gap 10 (anti-aliasing is weak even in Asphalt). No iPhone
number exists yet. Nothing below is an iPhone measurement.

## What the build does today

- High already sets `msaa_3d = MSAA_2X` (game/core/graphics_preset.gd, `build("high")`), on every platform. Nothing
  gates it to the desktop. Only the showroom "sharp" profile is desktop-only (core/settings.gd `_sharp`).
- Low and Medium have no MSAA and no screen-space AA.
- Phones never start on High. The fresh-install pick (core/settings.gd `phone_preset_for_model`) chooses Balanced
  (medium) on iPhone16,x and newer, and Performance (low) on everything else. The player has to choose Quality.
- Phones render at scale 1.0 on every preset until `scaling_confirmed_on_device` is set, so MSAA on a phone runs at
  native resolution.

## Against the budget

- The lane budget is primitives and draw calls (High worst <= 420k prims / 500 draws, measured on the desktop with
  `--phone-profile`). MSAA adds neither: same geometry, same draws. **The budget holds by construction.**
- MSAA costs fill rate, bandwidth and memory, and those are not in the budget. On an iPhone 13 class screen
  (2532x1170, about 2.96 MP at scale 1.0), a second color and depth sample is about 2.96M x 8 bytes, or about 24 MB,
  if the samples live in memory. Apple GPUs can keep MSAA samples in tile memory and resolve them on chip. Whether Godot
  4.7.2's Mobile renderer on Metal does that is **unverified**.
- Godot offers 2x, 4x and 8x. There is no 3x.

## Proposal

1. Keep MSAA 2x on High as it is. Do not add it to Balanced or Performance before iPhone numbers exist.
2. Measure it in the next iPhone session. After the Low runs (IPHONE_TEST_SHEET.md), play one extra 5-minute Bogaz
   night race on **High**, then the same on **Medium**, and photograph both perf cards. Read `gpu` ms, `p99` and
   `vram`. High minus Medium is the upper bound of the MSAA cost, because High also has a 2048 shadow map and more
   particles.
3. Decide on the numbers: if High keeps p99 under 20 ms and shows no memory warning on an A15+ phone, offer MSAA 2x on
   Balanced for iPhone16,x and newer. If not, keep the present state. An isolated A/B (High with `msaa_3d` off) needs
   a debug switch on the perf build. Add it only if step 2 leaves the answer open.
