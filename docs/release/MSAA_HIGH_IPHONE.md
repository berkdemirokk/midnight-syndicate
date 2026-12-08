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

## Proposal (first version, superseded by the decision below: the lead asked for the desktop A/B first)

1. Keep MSAA 2x on High as it is. Do not add it to Balanced or Performance before iPhone numbers exist.
2. Measure it in the next iPhone session. After the Low runs (IPHONE_TEST_SHEET.md), play one extra 5-minute Bogaz
   night race on **High**, then the same on **Medium**, and photograph both perf cards. Read `gpu` ms, `p99` and
   `vram`. High minus Medium is the upper bound of the MSAA cost, because High also has a 2048 shadow map and more
   particles.
3. Decide on the numbers: if High keeps p99 under 20 ms and shows no memory warning on an A15+ phone, offer MSAA 2x on
   Balanced for iPhone16,x and newer. If not, keep the present state. An isolated A/B (High with `msaa_3d` off) needs
   a debug switch on the perf build. Add it only if step 2 leaves the answer open.

## Desktop A/B, Taksim night, race start (2026-12-08, lane F)

DESKTOP numbers: RTX 5060 Ti, Windows, Mobile renderer, `--phone-profile`, 1920x1061, scale 1.0. **Not iPhone numbers.**
Scenario `devtools/scenarios/msaa_ab.gd`: real race, autopilot, 5 rivals, frozen 1 s after GO. The same frame is drawn
with MSAA off, 2x and 4x, and each row is the mean of 90 frames. Shots and sidecars are in `evidence/screens/msaa_ab/`
(`lighting_valid: true`). Crop sheet: `docs/release/msaa_ab/msaa_ab_taksim_night_crops.png`.

| Preset (menu name) | MSAA | GPU ms | CPU ms | draws | prims | VRAM MB |
|---|---|---|---|---|---|---|
| low (Performance) | off | 1.52 | 1.23 | 185 | 178,143 | 386 |
| low | 2x | 1.75 | 1.12 | 185 | 178,143 | 424 |
| low | 4x | 2.34 | 1.02 | 185 | 178,143 | 458 |
| medium (Balanced) | off | 3.15 | 1.23 | 253 | 246,722 | 682 |
| medium | 2x | 3.85 | 1.30 | 253 | 246,722 | 720 |
| medium | 4x | 4.14 | 1.29 | 253 | 246,722 | 754 |
| high (Quality) | off | 3.19 | 1.07 | 336 | 306,304 | 694 |
| high | 2x | 2.61 | 0.89 | 336 | 306,304 | 732 |
| high | 4x | 2.81 | 1.01 | 336 | 306,304 | 765 |

- Draws and primitives do not change with MSAA. All three presets stay inside the Low 230k/250 and High 420k/500 budgets.
- 2x costs +0.2 ms (Low) and +0.7 ms (Medium) of GPU time and +38 MB of VRAM. High reads *faster* with 2x than off.
  That is order noise: "off" runs first, right after the race load. So treat about ±0.5 ms as noise on this machine.
- Look: 2x removes the stair-steps on the tram rail, the rear-wing edges and the bollard rope (4x zoom checked). It does
  **not** fix the dither stipple on alpha surfaces (crowd legs, wing weave) or the specular sparkle on the paint. That
  needs a separate fix: alpha-to-coverage or a texture/mip change, not MSAA.

## Decision (2026-12-08)

MSAA 2x is now on Balanced (medium) as well as Quality (high). Performance (low) is unchanged. The perf card shows
`msaa Nx` on line 6. The thermal step-down drops it with the tier (Balanced to Performance). It only reaches phones
that choose Balanced or are iPhone16,x and newer, which start there. The **final check is the iPhone run** of the next
perf tag: Bogaz night on Balanced, `gpu` ms and `p99` on the card. If p99 goes over 20 ms there, revert to off.
