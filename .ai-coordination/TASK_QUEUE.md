## 14 December 2026 · After the final production candidate

1. Berk: drive the TestFlight build on the iPhone (10 to 20 minutes: camera, steering, frame rate, heat, touch, notch, sound) while Apple
   reviews. A blocker means: take the submission back and send a new build. The release after the approval stays manual.
2. Repeat on the candidate: the long drive, 20 race loads, 60 windowed races and 16 mixed races (last results in TEST_RESULTS.md).
3. Berk: store name clearance, a native reader for Spanish and Catalan.
4. 1.0.1, ChatGPT's order of 14 December, 22:26: driving physics, professional car models (first the tail of the Tenryu R), race tension, sound,
   mobile graphics at 58 fps or more for 20 minutes. Goals are in FINAL_RELEASE_REPORT.md.
5. After that police heat 2 to 5, roadblocks and special units; early career balance with real players.

---

## 13 December 2026 · Production update through 8aa02f5d

Branch production/asta3-2026-12-13 from 96e98e38. This entry supersedes earlier status below. No main or RC changes. No TestFlight upload.

1. Run High and Low on physical iPhone, recording thermal state, frame times and peak resident memory for ten transitions each.
2. Compare the six-probe reproducer on Metal and Vulkan. Check for growth after each free.
3. Review wet road and garage comparison sheets on device before changing exposure or geometry again.

---

## 13 December 2026 · ASTA 3 follow-up

1. Check all 23f206e5 runs before pushing 500c1415 and handoff. Verify CI, Career Bot and both builds on the new head with upload=false.
2. Isolate shared garage/race render passes and reflection textures. Repeat both 10-load tests and garage swaps on a real device.
3. Review HUD overlap and flagship geometry, run sustained driving, audio, pursuit, traffic and multilingual UI checks. Obtain Berk approval before TestFlight.

<!-- prior checkpoint -->
## ASTA 3 · 2026-12-13 · production/asta3-2026-12-13

Base 96e98e38 (game matches b0a3134a). Integration 85442ec75772d0cbb75a7a62ad19d4f05ad083d2.

1. Repeat both 10-load runs on the integrated SHA with --hold=5 and --verbose. Check cross-track exit references and compare City on visits 1 and 9. Trace texture owners and shared menu retention before changing compression.
2. Exercise garage → race → garage and wheel swaps. Recheck HUD overlaps on modify, upgrades, paint and rims. Review the three flagships on device, especially Kagero sill and Lumessa shoulder and rear lamps. Rebuild Aurelion from Blender and compare against the edited GLBs.
3. Complete driving, sound, collision, traffic and pursuit review, sustained device profiling and TR/EN/ES/CA checks. Keep TestFlight gated by Berk.

<!-- earlier -->
# Task queue

Prioritised. Gates are sequential.

## Now — Gate 1 round 3 (in progress, 4 parallel agents, disjoint files)
| Team | Owns | Task | Acceptance |
|---|---|---|---|
| Lighting & Rendering / camera | game/ui/garage/garage_framing.gd, garage_orbit.gd, camera parts of garage.gd, tests/test_garage_camera_framing.gd | Screen-edge margin; scale continuity between screens; front/rear focal length | Width fill ≥0.70 on overview/side/rear34 and ≥0.55 on front; tests extended |
| Automotive 3D | assets_src/vehicles/hero_reshape, bosfor_yildirim config, game/assets/vehicles/bosfor_yildirim | Aurelion nose/splitter rebuild, showroom paint, wing end plates | No shards at 3/4; car tests and validate green; LOD budgets kept |
| UI/UX | game/ui/garage/garage_hud.gd and the screen scripts, main_menu.gd, theme | Real purchase screen, paint finish toggle (save-compatible), upgrade affordance, 14 pt desktop, menu over workshop | Red-team criteria; UI tests green; old saves load |
| Environment Art | game/ui/showroom/* | Ceiling fixtures clear of HUD, side/rear composition, window depth | Measured, no HUD overlap; ≤350 draws / 250k prims on phone |
| QA & Red Team | docs/art/review/ | Gate 1 R3 review on fresh GPU captures | Overall ≥ the owner's bar, or REJECT with fixes |

## Next
1. Gate 2: Ortaköy race with chase camera (hood vs chase evidence kept separate), new HUD, speed FOV, nitro, tyre smoke, rival LOD close-ups, moving video.
2. Gate 3: results and reward screen, cinematic.
3. Gate 4: Lumessa and Kagero to the Aurelion standard, then the other 27 cars; the district art standard from Ortaköy and Galata.
4. Gate 5: full CI, Windows and iOS builds from visual/aaa-overhaul, independent score.
