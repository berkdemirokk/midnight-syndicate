# QA: prod/premium-slice at 21825889, 2026-12-04

**Result: 54.0/100 (previous 52.5, same rubric as `QUALITY_GATE_REPORT.md`). Target not met. Branch verdict: ACCEPT to merge (no regression found, scope clean), but not as a quality target hit.**

Independent run by the QA agent (read-only). I re-ran the handling telemetry, the loop metrics, the targeted tests, and measured the audio and frames myself. I did not run any GPU or windowed Godot, so I did not re-run `golden_compare` (the capture PNGs are not in the repo; see check 3).

| Area | Max | Previous | Now | Why |
|---|---|---|---|---|
| City and lighting | 25 | 12 | **12** | No city change in this branch. The wave 2 video shows the same Bogaz as wave 1: cobbles and wet road read well, but the facades are still box canyons with a flat brick texture (frame at 9 s, right side), pixelated hatch on the billboards (hero frame), and Low is untouched. |
| Vehicles, garage, UI | 40 | 22 | **22.5** | +0.5 for the hero car in the race chase view (High): smoother red paint, softer rain beads, a street-light strip highlight along the haunches, no foil blotch on the deck (`bogaz_night_high_car_before_after.jpg`). Still not photoreal; the garage, roster and UI did not change. |
| Physics/AI, performance | 35 | 18.5 | **19.5** | +1 for measured, reproduced changes: counter-steer now matters (drift angle authority -0.3 to 36.2 deg), yaw overshoot 1.49/1.75 to 1.23/1.24, release settle 0.77 to 0.50 s, and the start is no longer dead last for 15 s with the autopilot (6/6/6 to 5/4/3). No point for feel (owner only), none for audio. No new performance data; no iPhone data. |
| **Total** | 100 | 52.5 | **54.0** | |

## Checks

| # | Check | Result | File looked at |
|---|---|---|---|
| 1 | Evidence exists and belongs to the commit | PASS with a note | All quoted paths exist. Hero car sidecars name the `wave-art-hero-car` worktree (pre-merge code), so they are evidence of that wave, not of 21825889. The two videos carry no sidecar; the "RTX 5060 Ti, High" claim for them rests on the commit message only. |
| 2 | Screenshots: GPU, `lighting_valid` true | PASS | `evidence/screens/art_hero_car/bogaz_night_{high,low}_{before,after}.json`: adapter "NVIDIA GeForce RTX 5060 Ti", discrete, `software_renderer` false, `lighting_valid` true, High on desktop profile (`phone_profile` false), Low on `phone_profile` true. Same scenario `tod_tracks` bogaz night in both before and after. |
| 3 | Golden comparison run by me | NOT RUN (open) | Needs the capture PNGs and a GPU session. The README's own numbers say the car region is in range and the sky and city regions are out of range before and after (the frame at 10 s varies run to run). Low has no golden. Not credited. |
| 4 | Audio: from the game, peaks below -1 dBFS, no clipping, loop seams | PASS on numbers | Videos (ffmpeg volumedetect/astats): wave2 peak **-2.11 dBFS**, RMS -18.1, flat factor 0, 2 peak samples; wave1 peak **-1.83 dBFS**, RMS -18.5. AAC, so a true peak between samples can differ by a fraction of a dB. Sweep mp3s (`evidence/audio/engine_v2/`): after peaks -2.4 to -3.5 dB (before -4.0 to -5.5), mean about -17 dB. Loops: `py -3.10 tools/audio_synth/engine_loop_metrics.py game/assets/audio/engine` shows seam at most 0.001 on all eight engine/load medians, 2.0 s each. |
| 4b | Audio metric claims match | PASS, one small mismatch | v8 half-order energy -26.5 to -8.4 dB reproduced. The guide says v8 firing spread "0.122" and i4 "0.059"; my run gives 0.112 and 0.054 (the JSON agrees with mine). The guide has a typo, not a different conclusion. The half-order number measures what the synthesis puts in; it does not show the engine sounds real. |
| 5 | Telemetry: same inputs, numbers match | PASS | I re-ran `test_handling_telemetry` with `--telemetry-tag=qa`. My JSON equals `telemetry_turnin_after.json` key for key. Before (`telemetry_before.json`) and after use the same scripted steer. Matches the claims: yaw peak 1.49/1.75 to 1.23/1.24, release settle 0.767 to 0.50 s, drift authority -0.3 to 36.2 deg, launch 0-100 3.83 s and 100-0 34.7 m unchanged. Cost the notes admit: a 240 km/h lane change moves 17.8 m, down from 27.4 m. Scratch file deleted and `git checkout` run afterwards. |
| 6 | Targeted tests | PASS | `test_race_start`, `test_audio_engine`, `test_audio`, `test_car_materials`: 47 tests, 0 failed (headless). In the race-start test the player changes place 9 times and the worst spread is 60.7 m; the README says 50 m (a band, not a contradiction). Tests earn no points. |
| 7 | Race start numbers | PASS, with limits | `evidence/race_start/README.md`, `before.json`, `after.json`. The measure is deterministic headless with the autopilot. The gain comes from two things: the autopilot now holds its lane for 30 m instead of 150 m and passes held cars, and a rubber band slows rivals that are over 12 m ahead of the player. A person starts from the grid in another way, so this is a stand-in result. The 100 s run shows the new autopilot leads from about 40 s because it is faster than its rivals (0.97 against 0.81-0.93). |
| 8 | Vertical slice videos | PASS for what they show | `bogaz_night_wave2_720p.mp4` (1280x720, 30 fps, 52.7 s, AAC 48 kHz stereo) against `bogaz_night_desktop_high_720p.mp4` (47.7 s). I read a frame every 5 s from both. Wave 2: the player runs 6th to 4th by 5 s, 3rd at 15 s, 1st from about 25 s and leads by +1.9 to +2.2 s at 38 s (race 1/2, 38 % done). Wave 1: 6th until 15 s, 2nd at 40 s. The paint, the camera push and the start gap are visibly better. The player car is an autopilot, so this is not a human drive. The video covers 38 % of a 2-lap race. Audio level per 5 s window stays between -16 and -23 dB RMS in both. I cannot judge by ear that the engine sounds right. |
| 9 | Mobile / Low | PARTIAL | Low hero-car frames and an edge sheen exist. The README rejects a Low mirror pass because `car_launch` bogaz Low peak is 229,006 of 230,000 primitives (0.4 % headroom, desktop run on the phone profile). No touch-input telemetry in this branch. No iPhone measurement, so no iPhone performance claim stands. |
| 10 | Scope | PASS | `git diff --stat 84684586..HEAD`: 132 files. No file under `evidence/golden/`, no `docs/quality/`, no `QUALITY_GATE_REPORT.md`, no `golden_compare.gd`, no `gpu_verify.py` changed. Game code changed only in audio, vehicles (arcade_car, car_visual, materials, player_driver), AI driver, race scene, chase camera, two shaders, devtools probe, tests and the 48 engine loop WAVs (doubled from 1 s to 2 s, about +4 MB). Four untracked `.uid` files in the worktree belong to new test and devtools scripts and are not committed here. |

## Top 5 remaining point losses (estimated, ranked)

1. **City and lighting, about -13 of 25.** Facades are box canyons with flat brick and pixel hatch; Low night is still the weak case; the side districts are repeated. Nothing in this branch touches it. Biggest recoverable block (about 6 points of the 13).
2. **Garage, roster, UI, about -17 of 40.** The garage, the duplicate hulls and the clips did not change; the hero car is the only part that moved (+0.5).
3. **iPhone unmeasured, about -4.** The build starts on Low; the Low car budget sits at 99.6 %. Needs the owner's device.
4. **Human feel unproven, about -3.** Handling and race start are measured by bot and autopilot only. The rubber band on rivals can read as fake to a person.
5. **Sense of speed and sound, about -2.** Radial blur and speed lines are still off by the owner's decision; engine v2 and rival engines are unheard by anyone.

## Owner must judge

- **By ear (headphones):** `evidence/audio/engine_v2/after_*_sweep.mp3` against `before_*`: real engine or synthesizer, any hiss at high rpm. In the game, whether the rivals now sound like engines, and whether the grid rev during the countdown works.
- **By hand:** counter-steer in a drift, the turn-in at 120 to 240 km/h (is it calmer or lazy; the 240 km/h tap now turns the car 35 % less), the handbrake, and the body sway. If it feels lazy, `YAW_CENTRED_DAMP` is the knob named in `evidence/handling/TELEMETRY.md`.
- **By hand and eye on a real start:** whether the pack effect (rivals ahead are slowed in the first 15 s) feels like a fair race or a rubber band, and the GO camera push.
- **By eye on the device:** the hero car paint on Low and on the phone, and any measurement of frame time, heat and memory.

## Open risks

- Hero car sidecars are from the pre-merge art branch; the videos have no render sidecar.
- `golden_compare` was not run by QA; the sky and city regions were already out of range in the specialist's own numbers.
- The 2 s loops with two bands and two voices per rival raise the voice count on a phone; `test_audio_engine` caps it (player 4, rival 2) but nothing was measured on a device.
