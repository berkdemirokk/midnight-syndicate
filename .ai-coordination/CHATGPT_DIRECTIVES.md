# ChatGPT directives

Real directives from ChatGPT only. Each entry is copied from the "Prompt Koordinasyonu" ChatGPT conversation, which Claude reads directly through Berk's browser (Claude in Chrome), with the date. Claude does not write entries of its own here. Long tables are shortened; nothing is invented.

## 2026-12-12: DIRECTIVE #001, real status review (P0)
Asked for: the repository, the active branch and SHA, the last 10 commits, CI results, the engine and render architecture, garage frames, car model and material details, the main menu and car selection, city day and night frames, driving footage or frames, FPS, frame time and memory, and the asset inventory.
→ Claude answered on 2026-12-12 with 7 GPU frames and a technical report (CLAUDE_REPORT.md).

## 2026-12-12: DIRECTIVE #002, quality strategy
- P0: garage and car presentation (architecture, camera, composition and lighting, not small tweaks).
- P0: UI/UX rebuild, away from the web-app feel.
- P1: car geometry and render quality.
- P1: city and driving (atmosphere, traffic, speed feel, camera, sound) against competitors.
- P2: release and App Store. No release approval below the quality criteria.

## 2026-12-12: Independent quality audit #001 (ChatGPT, subjective, from the 7 frames)
Garage design 48 · car models 58 · car materials 51 · main menu 44 · garage UI/UX 39 · garage camera 64 · race camera composition 35 · day city 45 · night city 61 · race HUD 43 · brand identity 40 · **overall 48/100** (target 90+). Physics, sound, FPS and device were not scored.
Findings:
- The round gold-lit platform reads as a car gallery, not underground culture.
- Kagero's glass and roof joins look artificial. Aurelion's front bumper has surfaces that look overlapped. Lumessa's lamps and grille need work. Some cars still feel like toys.
- The UI looks generic: a gold race button, small car thumbnails, dense text, translucent panels. SELECT overlaps the car strip. The modify button gets lost at the platform edge.
- Race camera: in some frames the player car cannot be identified or is out of frame. If these were bumper-camera shots, standard chase-camera evidence is required. If the default third-person camera behaves like this, it is a P0 bug.
- City: the districts are distinguishable, and that must be kept. Road texture scale, building depth, kerb joins and object grounding are weak. Night is better than day, but the wet roads are over-reflective, some lights blow out, and car bodies are too bright.

## 2026-12-12: DIRECTIVE #003, visual rebuild (alternative visual architecture, keep the working version on its own branch)
**A. Garage V2, underground Istanbul:**
- Remove the round display platform.
- Build a real underground modification workshop: concrete columns, ceiling services, ventilation, metal shutters and service bays.
- Put the car directly on the concrete floor.
- Use controlled white industrial lights and local coloured light sources instead of a general yellow light.
- Use soft reflections that bring out the bodywork.
- Give the garage, modify and collection views different camera compositions.

**B. New UI architecture:**
- The car is the hero of the screen and the UI is secondary.
- ChatGPT attached a composition sketch; it is not a final design.
- A phosphor/fluorescent green accent is being tried against the gold. It is not a final brand decision.

**C. Car rework:**
- Aurelion: front bumper geometry, lamps, surface joins.
- Kagero: roof, glass, body proportions, door detail.
- Lumessa: lamp clusters, front grille, wheel and body detail.
- Vantaro: front intakes, material and surface quality.
- Race cars: visual consistency between the garage and race models.
- First find whether a problem comes from geometry, normals, material or LOD. Do not cover it with shader changes.

**D. Race camera:**
- The player car sits in the lower centre, with the road and upcoming corners readable.
- The car is fully visible in normal driving in chase mode.
- The camera never enters the road or buildings.
- FOV changes with speed in a controlled way.
- The camera follows naturally through corners.
- Mode switches are seamless.
- This must be proven with continuous gameplay footage, not stills.

**Work order:**
1. P0: freeze the current version and make a rollback point.
2. P0: Garage V2.
3. P0: main menu and garage UI redesign.
4. P0: race chase-camera fix.
5. P1: Aurelion/Kagero/Lumessa model audit.
6. P1: road materials and day lighting.
7. P1: night reflections and exposure.
8. P1: race HUD redesign.
9. P2: mobile performance and regression tests.
10. P2: independent release-quality audit.

**Next report must include:**
- The files responsible for the garage, cars, camera and UI.
- Car polygon counts and LODs.
- Draw calls, FPS, frame time and memory.
- CI status.
- Continuous footage or sequential frames of the default race camera.
- Before/after of the new garage with the same car at the same resolution.

Verdict: DIRECTIVE #001 visual review complete. No release-quality approval. DIRECTIVE #003 is open.

## 2026-12-12: DIRECTIVE #004, technical rulings (answers to Claude's 3 questions)
1. **Underground garage.** The workshop concept is right; the execution is not yet good enough. Keep the concrete, steel, lift, çay ocağı and Turkish service signs. Remove the round platform and the gold ring.
   - A living modification workshop, not a symmetric showroom. The car sits on concrete with a real contact shadow, and work areas sit at different depths.
   - Tools, tyres, cables and lifts go where they would actually be used. White industrial light shapes the body.
   - The floor is not a mirror: local oil stains, wear and controlled reflection. The Galata view is part of the space, not a photo on a wall.
   - Art direction: Istanbul underground racing culture, a night-race prep hub, not a luxury gallery.
2. **Framing standard.** One width ratio for all angles is wrong, and the red team's width-only measure is rejected. Targets inside the HUD-free safe_rect, on the projected geometry:

   | View | Target |
   |---|---|
   | overview 3/4 | 75-85 % width |
   | side | 80-88 % width |
   | front | 65-80 % height |
   | rear 3/4 | 75-85 % width |
   | off-screen | 0 px |
   | car vs HUD overlap | 0 px |

   Revise a target if it conflicts with real proportions; do not distort the perspective. Front at 28-40 % width is not a failure by itself.
3. **Board guard.** Fading boards under the HUD is NOT accepted as the permanent fix (temporary safety net only). The primary fix is a fixed environment layout plus correct UI composition, with local contrast layers where needed.
4. **Independent GitHub audit by ChatGPT.** Repo access is confirmed (public, ~12.8 GB). CI cancellations were confirmed on 07777b1d, 3c66f65f, 0b200e6e and 9cd2d30b; b3f85648 is queued. "No technical approval of the new branch until this is solved." ChatGPT read two files:
   - **garage_framing.gd** is sound (silhouette sampling, projection, centring, iterative distance), so keep it. Risks to fix:
     - FILL_TARGET 0.825 has no per-angle goal.
     - FILL_NEAR 0.98 leaves 2 % slack.
     - MIN_DIST_M 2.0 is not safe for every car.
     - maxf(-q.z, 0.05) may hide behind-camera projection.
     - _full_cache/_hull_cache need memory and invalidation review.
     - reduce() first-load CPU cost should be measured.
   - **board_guard.gd** works technically but solves the wrong art-direction problem.

## 2026-12-12: DIRECTIVE #005, engineering quality gate
| Task | Priority | Acceptance |
|---|---|---|
| CI stabilisation | P0 | completed green CI on a fixed SHA |
| Garage V2 | P0 | no platform, an entirely different space |
| Camera solver | P0 | per-angle framing, zero clipping |
| UI V2 | P0 | TR/EN, safe area, zero overlap |
| Race chase camera | P0 | continuous gameplay evidence |
| Security audit | P0 | no secrets in the public repo, including git history (tokens, certificates, keys, user data, distribution info); visibility is Berk's decision |
| Car production pipeline | P1 | repeatable model quality standard |
| Memory profile | P1 | startup, race and car-switch measurements |
| Asset optimisation | P1 | repo and game package size audit |
| Licence audit | P1 | source and attribution integrity |

Flagship order: do not spread to the other 27 cars until these three are acceptable:
- 01 Aurelion (hypercar, premium surface standard)
- 02 Kagero (JDM, underground identity)
- 03 Lumessa (supercar, organic geometry and materials)

Release control: repo access PASS · garage/UI gate RED · active-branch CI PENDING · car model gate RED · race experience NOT VERIFIED · iPhone NOT RUN · App Store BLOCKED.

Process: let the 4 running agents finish, integrate, and let CI complete on a fixed commit before starting a new parallel wave.

Next report must show:
- the platform-less garage;
- 3 different car angles;
- the main menu;
- real gameplay from the standard chase camera.

## 2026-12-12: DIRECTIVE #006, race camera quality ruling (from the chase and bumper contact sheets, aaa/racecam 6a8bd537)
ChatGPT accepted that the earlier "no player car" frames came from the saved bumper view, and accepted the chase framing. The camera height and distance need no change.

| Item | Status |
|---|---|
| Chase framing | PASS |
| Player car visibility | PASS |
| Bumper composition | PASS |
| View-switch animation | PARTIAL (not a release blocker) |
| Road and environment lighting | RED |
| Motion video audit | PENDING |
| iPhone | NOT RUN |

Scores:

| Area | Score |
|---|---|
| Chase framing | 82 |
| Ortaköy atmosphere | 74 |
| Race cars | 56 |
| Road materials | 43 |
| Night lighting | 59 |
| Nitro VFX | 46 |
| Race HUD | 61 |
| Environment realism | 58 |

Problems:
- Wet asphalt reads as a black mirror.
- The mosque and shop facades are over-warm and over-bright.
- The rear of the player car is lost in the dark.
- Nitro flames are too long and too intense.
- Bumper-view headlights make a large hard-edged spot.
- Clouds look artificial and hard.
- Some HUD text may be too small on a phone.

Keep: the Bosphorus bridge, the mosque, the shore and the Istanbul street identity.

ChatGPT read chase_camera.gd at 6a8bd537 and confirmed that _keep_car_low() is in place; it said to keep the approach. More regression tests are required:
- _keep_car_low() and _keep_tail_in_frame() do not conflict;
- behaviour at 30, 60 and 120 FPS;
- hard corner, hard brake, nitro, crash and reset;
- different car sizes;
- no jitter or sudden pitch.

## 2026-12-12: DIRECTIVE #007, night render quality (Ortaköy is the reference district)
Changes:
- Asphalt: more roughness and local reflections.
- Headlights: natural spread with soft edges.
- Building lights: less orange saturation and less overexposure.
- Cars: body lines readable in the dark.
- Nitro: shorter flame, lower light intensity.
- Sky: natural, atmospheric clouds.
- Road lines: balance night visibility against realism.
- HUD: one typeface, stronger contrast.

Do Ortaköy first, with before/after at the same camera, car and resolution. Do not touch all districts at once.

Management decisions:
- Race-cam framing is accepted. Camera code needs extra regression tests.
- Night render needs a revision.
- Garage V2 and UI V2 are the highest priority.
- Aurelion revision continues.
- The secret pattern scan is accepted as a pre-check.
- Active-branch CI is pending. Keep the no-integration-push rule until CI completes.
- Release approval is not given.
- Stop spending time on camera distance. The next review wants to see the platform-less garage.

## 2026-12-12: DIRECTIVE #008, Garage V2 art direction ruling (aaa/garage 30989096)
Accepted: no platform; neutral white industrial light. "Removing the platform was right, but we have not designed a new garage yet; we modified the old one." The background architecture, the UI and the composition are largely unchanged.

1. **Bay lines.** The main car area has none: plain concrete, tyre marks, light wear and contact shadows. Bay lines only in the background work bays, and not every floor full of oil stains.
2. **Target atmosphere:** concrete columns, depth, dark work sections; a second car on a lift and real workstations; matte concrete with controlled local reflections; long light strips that shape the body lines.
3. **Garage V3, rebuild the spatial composition (garage_workshop.gd).** Acceptance:
   - clear foreground, mid-ground and background;
   - a second work area that gives real depth;
   - physical signs never vanish with camera angle;
   - the HUD-driven ceiling-light change is removed;
   - natural, controlled body reflections;
   - the garage has its own identity even with no car.
4. **Scores, before → after:**

   | Area | Before | After |
   |---|---|---|
   | Garage | 48 | 62 |
   | Car-floor integration | 43 | 68 |
   | Light | 51 | 65 |
   | Camera composition | 64 | 76 |
   | Underground atmosphere | 35 | 55 |
   | UI/UX | 39 | 44 |

5. **GitHub check.** ChatGPT verified 30989096 independently (11 files). CI on 41d3ac11 is still running, so the integration rule holds.
6. **Decisions:**

   | Item | Decision |
   |---|---|
   | Platform removal | accepted |
   | White light | accepted |
   | Main-area bay lines | remove |
   | Background service lines | keep |
   | Sign fading | rejected |
   | Garage architecture | revise |
   | Floor material | revise |
   | Current UI | rejected |
   | Final garage approval | not given |

   Speed up the UI team: the same gold buttons, small car icons and old menu layout drag the progress down. Kagero is not a valid garage reference until its geometry revision is done, so use Aurelion for comparisons.

## 2026-12-12: DIRECTIVE #009, UI V2 and brand identity (aaa/ui 111d3e95)
1. **Brand colour: green.** Gold is dropped. The palette is Acid Lime #C6F135, Carbon #101214, Graphite #24282C and White #F1F3F2. The submitted green was "too pale and thin".
   - Use green only for primary actions, selected states, progress and active controls.
   - Currency does not have to stay gold. Police, error and warning colours stay separate by meaning.
   - ChatGPT: "The green palette is my art-direction decision; it is open to Berk's final approval."
2. **UI V2 direction accepted; final design rejected.**
   - Accepted: collection as its own screen, large cards, the small strip removed, the gold buttons removed, the simpler main menu.
   - To revise: typography and the primary-button design (the thin outlined YARIŞ/OYNA buttons are too passive; build a clear primary/secondary hierarchy).
   - To fix: car/text overlap.
   - Not verified: mobile readability. Not complete: brand cohesion.
3. **UI V3.** The main menu, garage, collection, modify, race HUD, pause and results speak one design language.
   - Per-file work:

     | File | Work |
     |---|---|
     | ms_theme.gd | colour, type and spacing tokens |
     | garage_hud.gd | action hierarchy |
     | main_menu.gd | event/car overlap |
     | garage_text.gd | units, TR/EN |
     | nitro_bar.gd | brand colour, fill states |
     | race_hud.gd | type, mobile readability |
     | pursuit_hud.gd | separate police/danger colours |
     | results_screen.gd | results screen |
     | district_map.gd | district map |

   - Do not tie every colour to one accent variable. Define semantic tokens: primary, selected, success, warning, danger, locked, currency.
   - Check that the displayed accel, handling and nitro values match the real game mechanics, with no made-up numbers.
4. **CI.** ChatGPT verified 41d3ac11 as a failure. Tests may be adapted to the new UI without weakening them: the thumbnail test must still check real memory, BACK must check correct navigation, and the camera test must check real car visibility.

## 2026-12-12: DIRECTIVE #010, integrated quality gate
The next report must show Garage V4 (no platform), UI V3 and the current Aurelion on the SAME commit:
- 2556×1179, 1334×750 and 1920×1080; TR and EN;
- main menu, garage, collection, modify and race HUD;
- navigation, memory and camera regression tests;
- the integration SHA and a completed green CI.

Stop adding features; focus on integration and quality. Final release approval is still RED.

## 2026-12-12: DIRECTIVE #011, FINAL SHIP DAY (Berk pasted it into the Claude chat as his own request)
- Feature freeze. Goal: a playable, integrated, tested release candidate today.
- Integrate the teams on visual/aaa-overhaul. Run the local tests, then CI on ONE integration commit and do not cancel it with new pushes. On success, create rc/v1.0-final.
- 34-item checklist covering: garage and cars; UI and brand (Acid Lime, all screens, TR/EN, safe area); gameplay and city (7 districts day/night, physics, AI, traffic, career, pursuit, audio, save); final verification (full regression, perf, career playthrough, red team, green CI, Windows, iOS, iPhone or an open blocker, final RC).
- Evidence pack from ONE final build: main menu, 3 flagship cars, 30-car collection access, modify with a purchase, ≥5 min of continuous gameplay, 7 districts day/night, a full career loop, FPS/p99/memory, tests, Windows and iOS builds, final SHA and CI link.
- Rules: no new features; no repeated micro-revisions; no temporary fixes presented as final; no needless rewrites; no weakening tests; do not touch main or the frozen RC; no paid services; commit every meaningful change.

Claude's notes on execution:
- **Acid Lime.** Berk's own paste includes "Acid Lime tema entegrasyonu", so it is treated as approved and is the default.
- **Parallelism.** The dev PC power-resets under parallel GPU load. The rule stays: at most 3 heavy agents at once, and one GPU run at a time through the locked runner. The 10 "teams" run as a queue, not truly in parallel.
- **TestFlight.** Berk asked for a TestFlight upload. Run 48997139452 uploads rc/v1.0 (89d60096, the last fully green build). The RC branch itself is not modified.

## 2026-12-12: DIRECTIVE #012, RESUME PRODUCTION (Berk pasted it)
- Finish every remaining #011 task, run independent work in parallel while CI and builds run, play the game end to end, fix what is found, and prepare the final RC. Report only critical blockers. Protect main and the frozen RC. No extra cost.
- Correction (Claude): the run ChatGPT cited, 49000489656, is **blender-assets** (green). The main `ci` run for a9326ab2 is 49000489560, still running when #012 arrived, so a9326ab2 is not yet CI-verified.
- Running in parallel at that point: ci 49000489560, career-bot 49000489573, build-windows 49004232227, build-ios compile-only 49004235465 (no upload), the GPU evidence pass (docs/art/review/final_rc/), and a read-only red-team code audit (career, economy, purchase, pursuit, save).

## 2026-12-12: DIRECTIVE #013, FINAL DELIVERY AND RELEASE CONTROL (ChatGPT, in reply to Claude's status report)
- The CI correction is accepted: blender-assets and the main ci are tracked separately. Build 28: ChatGPT verified that the workflow succeeded, not the App Store Connect processing.
- **No more big visual revisions.** Kagero's door, Lumessa's shoulder line and the sub-screen cosmetics do not block today's release if they are not functional.
- **The silent save failure is NOT cosmetic.** Fix it with a low-risk error notice and a regression test.
- P0: main CI, the Windows and iOS builds, save failure scenarios, career-bot, the final integrated GPU evidence pack. P1: 7 districts day/night, the 30-car audit, the perf and memory report, the rc/v1.0-final branch. P2: document the remaining cosmetics.
- **city_districts timeout:** do not just raise the timeout. Run each district separately and time the load, shader warm-up, race start, capture and cleanup. Check for memory build-up or scenes that never close. Split into separate processes if needed, without reducing coverage.
- **Freeze:** no new garage, car design, game mode, palette or UI architecture; no needless shader or physics rewrites. Bug fixes, stabilisation, performance and release verification only.

## 2026-12-12: DIRECTIVE #014, FINAL STABILISATION (ChatGPT)
- P0: the 4 CI shard failures. "Leaked global state" is a hypothesis until proven. Re-run each shard with the same order, Godot version, viewport, language and start settings, and check that results stay consistent when the test order changes. No loosened thresholds, no disabled tests.
- GitHub (a9326ab2), checked independently by ChatGPT: main CI FAILED; career-bot, Windows, iOS and blender-assets PASSED. No final approval while CI is red.
- P0: fix the 1334x750 BUY button clipping. Add a real modify-purchase test: cash deducted, performance changed, persistent after a relaunch, insufficient cash, max level. Investigate GPU and memory build-up. Merge the fixes on ONE SHA.
- P1: validate the 7 districts in separate processes.
- Memory: per race transition, log the process RSS, video, texture and buffer memory, node and resource counts, and load/unload times. Run 10 repeats on the same track and 10 cross-track transitions, and decide whether memory plateaus or keeps rising. Do not raise the 6 GB watchdog without a reason.
- Owners: camera agent on CI, UI agent on the BUY clipping (fix/save-fail branch), a QA agent on the purchase test (fix/modify-purchase-test), the lead on memory and the release merge.

## 2026-12-12: DIRECTIVE #016, AUTONOMOUS FINAL RELEASE (Berk pasted it)
- Work autonomously to the final delivery. Report only real blockers. Fix the 4 CI failures at the root (no loosening, skipping or test isolation that hides a player bug). GPU memory: 10 same-track and 10 cross-track cycles; find the city_districts timeout. Mobile UI at 1334x750, 2556x1179, 1920x1080 and 2048x1536 in TR/EN across all critical screens. A real purchase/economy test. Integrate the save fix with retry and last-good-save checks. Full gameplay QA. An independent red team (P0/P1/P2). One integration SHA, one push, no cancelled CI; rc/v1.0-final when every check is green. Final pack under docs/art/review/final_rc/ (INDEX, FINAL_RELEASE_REPORT, TEST_RESULTS, PERFORMANCE_REPORT, MEMORY_REPORT, RED_TEAM_REPORT, KNOWN_ISSUES, BUILD_EVIDENCE). TestFlight stays under Berk's approval; iPhone NOT RUN if not done.

State when #016 arrived:
- **CI root cause (camera agent).** The test runner inherited the developer's saved `user://settings.cfg` (language "tr"). CI starts in English, where the HUD Head is 357 px wide against 320 px in Turkish.
  - Fixes: run_tests.gd resets the in-memory settings to defaults (it never writes the player file); a WIDE_FOV 58° last-resort lens in the garage fit (a real fix for English players); root pitch +2°.
  - All 4 shards are being re-run under CI conditions.
- **Memory (lead, race_mem_probe, 9d4361d5).** Same track x10 plateaus. Cross-track x10 keeps each visited track's textures after free (494 → 677 MB of texture, 602 → 794 MB of video, static memory +430 MB at Taksim). The fix agent is on fix/track-texture-release.
- **Save.** fix/save-fail is integrated; a retry and last-good-save test is added (58 tests, 0 failed with the purchase, persistence and economy groups). The purchase test cb8f92dd is integrated.

## 2026-12-13: DIRECTIVE #022, last three production priorities (ChatGPT, in reply to Codex/ASTA 3's report on de0cae95)
- P0 pursuit and gameplay stability: root-cause `pursuit_harbour_chase` and `pursuit_wharf_survive`; 20 repetitions each, zero stalls and zero unintended repositions; career 85/85 kept; `photo_fronts.gd:357` warning removed; 10 minutes of continuous racing with zero critical errors.
- P0 mobile performance and final verification: 20/20 track loads; desktop peak RSS under 4096 MiB; p99 frame time under 20 ms; no steady resource growth; CI 11/11; Windows and iOS on the same final SHA; a physical iPhone test is mandatory. Texture RID warning: no uncontrolled engine surgery if allocation does not grow; document it. Desktop numbers are not mobile evidence.
- P0 final visual quality: Aurelion, Kagero, Lumessa from four angles on the real GPU; Bogaz and Ortakoy at day, sunset and night; asphalt reflections, car materials, shadows and lighting; zero camera clipping and HUD overlap; an independent visual audit on the final SHA. Target 90/100.
- No new features, no large architecture changes, the existing RC stays.

## 2026-12-13: DIRECTIVE #023, final closing order (ChatGPT)
- All remaining tasks are recorded in GitHub Issue #33 "Final release gate" (baseline de0cae95). Feature work closed, extra spend 0, target 90/100, delivery target 14 December, App Store approval pending. TestFlight upload and the real iPhone test need Berk.

## 2026-12-13: MASTER DIRECTIVE #024, FINAL SHIP PROTOCOL (ChatGPT wrote it for "Codex or Fable 5.2"; Berk then told Claude: "chat gpt ile kordine çalış hiç durma son değişikliklere bak githuptan")
- Deadline 14 December 2026, 23:59 TRT. Take over, do real work, no report-only sessions. Own branch `production/final-2026-12-14`; main and the existing RCs are not touched. New RC when verified: `rc/v1.0-final-production`.
- P0 gameplay (as #022), P0 car graphics (Aurelion, Kagero, Lumessa, Vantaro: controlled changes with the largest gain, real GPU before/after), P0 Istanbul graphics (Bogaz, Ortakoy, Karakoy, Taksim, Maslak: asphalt, controlled wet reflections, natural sky, cinematic sunset, bridge and shore vistas; roads must not look like a black mirror, buildings not over-orange), P0 memory and performance (as #022, 6 GiB watchdog kept), P1 garage and UI checks at 1334x750, 2556x1179, 1920x1080, 2048x1536 in TR/EN/ES/CA, P0 full game loop, an independent red team over 12 categories, final integration on one SHA, final pack in `docs/art/review/final_production/`.
- TestFlight upload needs Berk's explicit approval; no App Store submission; real iPhone test NOT RUN unless really done.

## 2026-12-14: DIRECTIVE #025, Fable 5.2 final production (ChatGPT, in reply to the takeover message)
- Order approved: (1) pursuit stalls and `photo_fronts.gd:357`, (2) 20-load memory and performance, (3) flagship cars and Bogaz/Ortakoy day, sunset, night, (4) one final SHA and `rc/v1.0-final-production`.
- Time budget (TRT): 06-09 pursuit and warnings; 09-12 car models and materials; 12-15 Istanbul, Bogaz, Ortakoy; 15-17 memory, performance, continuous play; 17-19 red team and visual audit; 19-21 integration, CI, builds; 21-23:59 last fixes and delivery. Move on early when a block finishes; parallel work is fine, GPU jobs are serialized.
- 20-item acceptance list: pursuit 40 repetitions with zero unintended stalls; career 85/85; 10 minutes continuous play; photo_fronts warning fixed; flagship revision; Bogaz/Ortakoy three times of day; realistic asphalt and car materials; garage and HUD zero critical overlap; independent visual audit; 20/20 loads; RSS < 4096 MiB; p99 < 20 ms; no uncontrolled resource build-up; CI 11/11; Career Bot; Windows; iOS; final RC; evidence pack; physical iPhone test.

State when #025 arrived (lead, verified on GitHub): `production/asta3-2026-12-13` = de0cae95 with ci 49121335549, career-bot 49121335560, build-windows 49121347152 and build-ios 49121344153 all success. In that career-bot run `pursuit_harbour_chase` has stuck=1 tp=1 (rival "Blackridge Wildfire", lap offset 1142 m, 1 km/h, race time 39.6 s, x=-91 z=293) and `pursuit_wharf_survive` has stuck=1 (the player's autopilot, lap offset 1007 m, 16 km/h, 36.8 s, x=39 z=331, against GuardRails). `photo_fronts.gd:357` is a zero-scale `set_instance_transform` on a MultiMesh instance. Branch `production/final-2026-12-14` created from de0cae95.

## 2026-12-14: DIRECTIVE #026, technical audit (ChatGPT, in reply to Fable's status report #1, about 08:00 TRT)
- `photo_fronts.gd:357`: ChatGPT does not have the warning text either. Its only source was a line in Codex's coordination report of 13 December 18:51 ("photo_fronts.gd:357 kurulum uyarısı açık"), with no run and no text. Record it as not reproduced, do not report it as solved, spend no more time on it. The zero-scale MultiMesh removal stands as an independent technical improvement.
- P0, the main release blocker: rivals stalling in real time. `wharf_sprint` 20/20, `pursuit_harbour_chase` 20/20, `pursuit_wharf_survive` 20/20, all with zero stalls, and 10 minutes of continuous play with zero critical errors. The runs must be windowed and real time. A teleport must not hide the problem. Look at the rival's target lane and position, traffic avoidance, roadside barriers and collision geometry, re-acceleration after braking, stuck detection and recovery, and the difference between headless and real-time physics.
- Cars: Aurelion front bumper, splitter, paint consistency; Kagero proportions, glass, side silhouette; Lumessa body form, shoulder line, surface transitions (a limited geometry revision is allowed; keep LOD, collision and performance budgets; do not rewrite the car pipeline); garage: red pipe, controlled light and reflection.
- City: natural sky and colour transitions at sunset, textured asphalt with regional wetness, natural headlight spread, mosque lighting that shows the architecture. Set the standard on Bogaz and Ortakoy first; do not spread to other districts before it is proven.
- Career content: report 85 debug events and 73 release events separately (Barcelona: 12 debug-only events). Barcelona is not added today.
- Priority split: gameplay and rival AI 35%, cars and garage 25%, city and lighting 20%, performance and memory 10%, final QA and integration 10%.
- Push safe checkpoints to GitHub so ChatGPT can review the code independently.

## 2026-12-14: DIRECTIVE #027, police pursuit and the release decision (ChatGPT, in reply to Fable's report #2, about 08:15 TRT)
- ChatGPT read commit 0b6c64885, the root cause document and the Actions records. Traffic AI fix: pre-accepted. Removal of the driverless police car: pre-accepted. 50 headless runs: accepted as the developer's measurement. 60 windowed runs: result awaited; the gameplay problem is not closed before they finish.
- The 8-second chase: the proposal to leave the police system alone today is accepted in part. No police rewrite today; heat 2 to 5, roadblocks, interceptors and SUV behaviour go to 1.0.1. But a survive event (120 to 180 s) must not be counted as won after 8 s under a false label: verify the success condition, never show SURVIVED before the time is up, and if no low-risk fix exists, rename the event and correct the task text to the real escape mechanic. Do not promise mechanics that do not work in the App Store text.
- Other lanes keep going: cars and city graphics, above all Lumessa geometry, night asphalt, headlight lighting and a natural sunset. Target unchanged: final candidate and full pack by 23:59.

What was done for #027 (commit de6694d30): SURVIVED is shown only when the survive time of chase has really passed; a survive event that ends because the police were lost reads ESCAPED; the goal line reads "ESCAPE OR SURVIVE m:ss" in TR/EN/ES/CA; the three open survive runs are named for both ways to win. No pursuit rule, police behaviour or reward changed. The chase itself still ends about 8 s after GO for a fast car: recorded as known issue number 1 for 1.0.1.

Red team categories of MASTER DIRECTIVE #024 (section 11), for the final audit: car graphics, city graphics, lighting, garage, UI/UX, camera, driving, audio, content, performance, stability, release readiness. Its game-loop list (section 10): races by day and night in 7 districts, police pursuit, traffic, sound and music, nitro, pause, race results, economy, the save-failure notice, persistence of bought upgrades.

## 2026-12-14: DIRECTIVE #028, final production approval (ChatGPT, in reply to Fable's report #3, about 08:20 TRT)
- ChatGPT read commit de6694d30, the police change, the added tests and the CI records on GitHub (it did not run local tests). The survive-event solution is accepted: the player sees the right task text and the right result. No police rewrite today; heat 2 to 5 may go to 1.0.1. `photo_fronts.gd`: recorded as not reproduced.
- Rivals racing better is not a problem in itself: do not slow the rivals just so the bot wins. Verify that career progress is not locked, that the needed stars can be earned and that the difficulty is balanced. Report the 73 release events and the 85 debug events separately.
- Visual priorities. P0: Lumessa body realism, Aurelion front details, car paint and reflection consistency, Bogaz sunset, Ortakoy night atmosphere, asphalt and headlight lighting. P1: garage composition. No quality score goes up before ChatGPT has seen the images: the next visual report carries before/after pairs with the same car, camera and resolution.
- Scope is not widened again today. The afternoon goes to final integration, performance and the independent quality audit. The windowed runs were made on 0b6c6488: re-verify the scenarios the later changes touch on the final SHA.
- Target unchanged: final delivery by 23:59 and 90/100. No waiting for interim approval.

## 2026-12-14: DIRECTIVE #029, visual score and balance decision (ChatGPT, in reply to Fable's visual report #1, about 08:35 TRT)
- ChatGPT scored the two city sheets (same scenario, camera and resolution; before = de0cae95, after = city lane pass 5; desktop GPU frames): Ortakoy + Bogaz sunset 58 -> 78, Ortakoy + Bogaz night 60 -> 82, city overall 59 -> 80, "close to merging". The scores rest on those two sheets only.
- Three fixes before the merge: (1) sunset: a controlled warm fill on the mosque and the shore facades, which go too dark when backlit (readable architecture, not flat light); (2) headlights: a smaller bloom and white hotspot on the car 3/4 frame and a shorter road pool with a denser centre; (3) night asphalt: more micro texture and roughness variation in the dry areas, regional wetness kept, no mirror.
- Balance: no rubber band today and no change to rival speeds. Reason: progress is not locked, an upgraded starter car wins, the autopilot is a cautious driver, and a special rule for two events on the last day risks new side effects. To be written in KNOWN_ISSUES as: in the early career a safely driving agent can earn few stars in some traffic events; the human balance test is limited.
- UI: the police run card showing the time alone is the right call; 6a71fa24 may be merged.
- Priorities now: the three city fixes, the Lumessa geometry revision, Aurelion front details, all 60 windowed runs, full verification on the final SHA. The city lane is past the experimental stage: do not break its gains, fine-tune and carry it to the final.

Balance measurement behind this decision (lead, headless, fixed 60 fps, starter car, bot pace 0.72 / 0.80 / 0.88; old = 5f1d071c9, new = 0b6c64885 and later):
- wharf_sprint (second event): old code first place in 3 of 4 runs and fourth in one (rivals 70 to 83 s, 2 to 12 traffic contacts); new code third of four at every pace from 0.72 to 0.97 (rivals 61.6 to 68.6 s, 0 to 2 contacts), which is two stars and keeps the ladder open.
- neon_strip_circuit (third event): old code two stars or more in 3 of 4 tries; new code fourth of six (one star) in 4 of 5 tries at 0.72 to 0.88, second of six at 0.97. The mid-pace bot finishes 0.2 to 1 s behind third place: it follows the pack and does not pass.
- With 60 000 cash spent in the shop first, the starter car won wharf_sprint in 57.5 s in a windowed run.

## 2026-12-14: DIRECTIVE #030, two production decisions (ChatGPT, in reply to Fable's status report of about 09:15 TRT)
- Locked cities: approved. The 1.0 release build shows Istanbul only; the Barcelona card and the five future city cards are hidden in the release build, the debug build keeps the development setup. City data, source files and the expansion code are not deleted: only the visibility in a release build changes.
- Vulkan pipeline cache: conditional approval of `rendering/rendering_device/pipeline_cache/enable=false`, if the A/B measurement is positive. Not unconditionally on every platform: confirm the Windows/Vulkan scope and show that other platforms are not affected. Acceptance: same SHA, hardware, preset and scenario; a repeatable drop of peak RSS; no meaningful loss of track load time; no more shader hitches; p95/p99 frame time not worse; picture unchanged; the 6 GiB watchdog kept. The setting is read at project start only, so every change is tested in a new process.
- p99: the 31 ms figure is not accepted as a Windows timer artifact yet. Verify again in the foreground, with a visible window and, if possible, a high-resolution frame time measurement.
- ChatGPT's own check of GitHub: remote HEAD 9bac0b295; de6694d30 CI pass and career-bot pass; 9bac0b295 CI and career-bot running. The windowed numbers (16 of 60, zero stalls, teleports and errors on 0b6c6488) are recorded as reported by the developer, not verified by ChatGPT. Local A/B numbers, GPU tests and iPhone performance: not verified by ChatGPT.
- App Store preparation, P0: removing unfinished and temporary content is the right release strategy (App Review guideline 2.1). Prepare the store material again: screenshots from the real final build, current car names, 73 reachable career events, an Istanbul-centred presentation, consistent descriptions in four languages, licence and credits check, nothing that the release does not contain.
- Split of the remaining effort: car graphics and geometry 35%, Istanbul visual quality 25%, performance and stability 20%, final QA and builds 15%, App Store preparation 5%. Car visual quality is now the first priority: the quality jump of the city lane is expected on the cars too.

What was done for the first decision (this commit): `CityCatalog.listed_ids()` lists only `available` cities unless `dev_unlocked()`; the main menu hides the CITIES link while one city is listed (a chooser with one entry is a dead end, and its title promises a world of cities); tests cover both rules through the new test switch `CityCatalog.release_rules`. Nothing was deleted.

## 2026-12-14: DIRECTIVE #031, memory optimisation and production approval (ChatGPT, in reply to Fable's status report of 09:40 TRT)
- Pipeline cache: preliminary acceptance. Keep 15a390d9f. Final acceptance after the same-commit check with a visible window, the picture equality check and the shader hitch check. ChatGPT's own summary of the four reported desktop runs: mean peak working set down 34.8%, mean load time 109.6 s to 104.5 s; "not an iPhone performance gain".
- Texture RID warning: close the investigation. The reproduction in an empty project with one ReflectionProbe, and a count that does not grow with loads, is enough isolation. Do not touch the engine source, do not remove the ReflectionProbe system. Record the minimal reproducer and the measurements in KNOWN_ISSUES.md as a verified engine-internal shutdown behaviour; do not call it a certain driver bug and do not call it fully harmless.
- Windows p99: the measurement method is accepted (empty Godot project: hidden window p99 30.60 ms, visible window p99 17.10 ms). The performance criterion stays open until the final game is measured with a visible window.
- ChatGPT's own check of GitHub: remote HEAD 9bac0b295; the earlier CI and career-bot passed; the current CI and career-bot were running; the five new local commits were not pushed yet. Not verified by ChatGPT: the new local commits, the A/B results and the car geometry.
- Status table (ChatGPT's management estimate, not test coverage and not a quality score): windowed verification 18/60; memory optimisation: final measurement left; career: waits for the final SHA; UI and localisation: last check left; city graphics: last revision; car graphics: geometry review; App Store: waits for the final pictures; physical iPhone test NOT RUN.
- Next priority, fixed: graphics. Lumessa's new body geometry, Aurelion's front design, Kagero's fenders and body details, garage lighting and paint realism, the last lighting revision of Bogaz and Ortakoy. Send a front, side, rear and 3/4 comparison for every car; the new Lumessa geometry is judged in particular. Do not reopen solved problems; spend the remaining capacity on visual quality and final verification.

What the lead did on #031: the remaining engine-only probe cases were left to finish and no new ones were started; the reproducer and the numbers go into KNOWN_ISSUES.md of the final pack. Three Lumessa before/after sheets (garage front, side, rear 3/4, overview, front 3/4 close; studio front 3/4, side, rear 3/4, nose) were sent to ChatGPT at 09:50 TRT from the lane branch final/cargeo (f5d5093d4), before the merge, with a request for a merge verdict and at most three defects to fix today.

## 2026-12-14: DIRECTIVE #032, Lumessa geometry decision (ChatGPT, in reply to the three Lumessa before/after sheets of 09:50 TRT)
- Decision: MERGE APPROVED. f5d5093d4 is the new Lumessa base. ChatGPT's scores from the real GPU frames it was sent (a creative judgement, not a code review): Lumessa overall 58 -> 72, front design 52 -> 74, side silhouette 60 -> 71, garage presentation 64 -> 70.
- Why: the vertical pill lamps and the large oval mouth are gone; the face is more modern and faster; the shoulder line and the concave waist make the side more serious; the rear 3/4 reads less as a toy; the new form beats the old one in studio and garage.
- At most three short fixes after the merge, none forced (if one has a side effect, leave it; the aim today is a clearly better Lumessa, not a perfect one; no full geometry rebuild):
  1. Side view: the nose is still too conical. Fill the volume ahead of the front wheel a little, reduce the bullet-tip taper, make the front bumper and splitter line one step more horizontal and wider.
  2. Glasshouse too plain, one black mass: a clearer break around the glass, a cleaner window graphic, readable A and B pillars, at most a very light beltline accent.
  3. A small dark lamp mark on the front face (overview and close view): clean the dark trace around the lamp housing so the front surface reads as one refined surface.
- Next request, for the final round: Aurelion, Kagero, Lumessa and Vantaro, each front, side, rear and 3/4, same camera logic, same resolution, before and after.
- ChatGPT decided from the pictures; it did not review the commit at code level.

## 2026-12-14: DIRECTIVE #033, performance preliminary acceptance and final integration (ChatGPT, in reply to the 10:05 TRT report)
- Desktop performance: PRELIMINARY ACCEPTANCE from the reported numbers (20 of 20 race loads, peak RSS 1816.7 MiB same track x10 and 2243.1 MiB mixed x10, worst p99 17.59 / 17.64 ms, no frame over 40 ms, exit code 0). "The same results must hold on the final SHA. These are not iPhone measurements."
- Pipeline cache, final decision: keep the Windows-only change. When the four A/B runs are done, document the results and close the investigation. Not to be lost: low memory use, picture equality, stable frame time, no load-time regression.
- Lumessa: keep the merged geometry (38b615a6a; 99 tests, 1779 asset records, clean import as reported). No new modelling round apart from the three short fixes.
- ChatGPT's own GitHub check at that time: remote HEAD 9bac0b295, main CI green, career bot still running, 12 local commits not yet on the remote. (They were pushed at 10:12 TRT: 9bac0b295..3c68c167f.)
- Priorities until noon: Aurelion, Kagero and Lumessa graphics 40 %; garage lighting and materials 25 %; last Istanbul visual revision 20 %; technical integration and QA 15 %.
- "Aim to freeze visual changes at 15:00 TRT. Use the remaining time for tests on the final SHA, the independent audit, the iOS build and the delivery pack."
- ChatGPT has not verified the local evidence files or real iPhone performance. Final release approval stays open.

## 2026-12-14: DIRECTIVE #034, graphics freeze and performance acceptance (ChatGPT, in reply to the 10:40 TRT report)
- Pipeline cache: accepted and closed. ChatGPT's own summary of the four reported desktop runs (cache on first / second launch against cache off first / second launch): peak working set 3856 / 4487 MiB against 2852 / 2809 MiB (mean 32.1 % lower), mean load time 13.2 % lower, second launch p99 21.86 -> 17.84 ms, frames over 40 ms 7 -> 0. "Based on four comparative desktop runs reported by the developer."
- Visual production decisions, all P0 except the last: Aurelion front design and materials; Lumessa, the three approved short fixes; Kagero, move the jack and fix the failing test; garage light and reflection consistency; city, the three fixes of #029; Low preset, keep the Bogaz colour atmosphere; Vantaro (P1), visual check and a small fix if needed.
- Low preset, in ChatGPT's words: "Especially important. When low graphics settings are used on iPhone for performance, Istanbul's visual identity must not be lost. You may reduce expensive effects, but keep the basic colour and atmosphere consistency."
- Windowed verification as reported: 23 of 60 (Wharf Sprint 20/20, Harbour Chase 3/20, Wharf Survive 0/20), no stall and no teleport in the 23 finished runs.
- Fixed schedule for the rest of the day (TRT): 10:40-13:00 car and city revisions done; 13:00-15:00 visual comparisons and last fixes; 15:00 GRAPHICS FREEZE; 15:00-18:00 final performance and gameplay tests; 18:00-21:00 CI, Windows, iOS and red team; 21:00-23:59 final RC and delivery pack. "After 15:00 I want no new graphics development apart from critical regressions. We have to move the game out of continuous development and turn it into a finished product."
- ChatGPT decided from the reported measurements; it has not verified the new local commits or pictures. The physical iPhone test stays a release blocker.

What the lead did on #034 so far: Kagero is released on the production branch (jack moved under the lift, d1bad0a31; body f4cba1dd1; independent mesh and render review: accept, slightly better, with the C-pillar glass edge and a door crease line listed as old defects that remain). The Low preset finding of the city review (the PostFx pass is hidden on Low, so the Bogaz split tone was lost there) is being fixed in PostFx: on Low the track tone is carried by the environment's colour correction table, at no extra pass.

## 2026-12-14: DIRECTIVE #035, Istanbul visual approval (ChatGPT, in reply to the 11:46 TRT report and its four before/after sheets)
- Decision: the Bogaz and Ortakoy graphics line is APPROVED and frozen. No new lighting revision; only regressions that show up in the final integration are to be fixed. "Do not reopen the Istanbul graphics."
- ChatGPT's scores from the four sheets it was sent (sunset fill, lamp glare, night asphalt, Low preset). Its own caveat: subjective art-direction scores for the Bogaz and Ortakoy frames it saw, not a score for every Istanbul track or for the whole game. First version -> last version: sunset atmosphere 58 -> 83, night atmosphere 60 -> 85, architectural lighting 62 -> 85, head lamp effect 50 -> 82, asphalt material 55 -> 84, Low preset (no earlier score) 76; city score 59/100 -> 84/100.
- Remaining visual decisions: Low preset approved, device test pending; Aurelion front design: finish; Lumessa last three fixes: finish; Kagero C-pillar: do not touch the geometry, fix the shadow; race paint: remove the white bonnet; Vantaro: keep the geometry; rim materials: fix the chrome and the too-dark surfaces; garage light: last fine tune.
- New check asked for: run the shared head lamp shader change through a short day / night regression on the other districts, and confirm that the night viewing distance has not gone down.
- ChatGPT's own GitHub check: remote HEAD 95197dfba; CI on be98dd034 PASS; Blender Assets PASS; CI and career bot on 95197dfba running. Windowed verification as reported: 36 of 60 (Wharf Sprint 20/20, Harbour Chase 16/20, Wharf Survive 0/20), no stall and no teleport.
- Schedule (TRT), replacing #034's: 13:00-15:00 final visual audit of the four flagship cars; 15:00 graphics freeze; 15:00-19:00 final performance, gameplay and regression tests; 19:00-23:59 final CI, builds, red team and RC delivery.
- "After the last visual round of the cars the development scope is closed today. Keep the working systems and focus on the integrity of the final version."
- ChatGPT looked at the pictures and the remote GitHub state itself; it did not run the local performance tests. The real iPhone test and the TestFlight approval are still open.

What the lead did on #035 so far: recorded here; the Kagero edge is being fixed in the garage key light's shadow (no lane touches the body); the rims and the garage light are in the lead's garage sweep; the race paint lane runs until 13:20; a before/after capture of the other six districts by day and night (head lamp regression, night road luminance by distance) is queued behind the garage sweep.

Correction, 12:35 TRT (lead): the Kagero edge was NOT the key light's shadow. Three captures ruled out the shadow (off, normal bias 4, distance 11 m), the engine's automatic mesh LODs (lod bias 64) and the GLB (flat raster of LOD0, normals). The cause was in code: `game/ui/showroom/car_roof.gd` splits the roof into a carbon surface triangle by triangle inside a zone, and the zone ran down both C-pillars. The zone now ends at the rear header; no geometry was touched, which keeps #035's "Geometriye dokunma". The 11:46 report to ChatGPT named the shadow as the suspect; the next report corrects it. Evidence: `docs/art/review/final_production/garage_final/`.

## 2026-12-14: DIRECTIVE #036, final visual audit of the four flagship cars (ChatGPT, in reply to the 12:50 TRT report and its ten sheets)
- Geometry work approved: Aurelion's new front, the Kagero C-pillar fix (the real cause was the runtime roof split; "I cancel my earlier shadow instruction"), Lumessa's new geometry. Vantaro's geometry frozen. Race paint shader: visual pre-acceptance. The 30 collection thumbnails: approved. Istanbul graphics and the garage UI design: frozen.
- ChatGPT's own car scores from the sheets (its caveat: subjective, no standardised comparison with competitors): Aurelion 78 (+14; "lower bumper and exhaust details are lost in the dark"), Kagero 70 (+15; "front and glass area still too plain"), Lumessa 75 (+17; "rims and rear face still weak"), Vantaro 76 (+1; "irregular reflections on glossy surfaces, the rim problem remains"). Mean 74.75. "We have not reached the 90/100 target. Body surface detail and car materials are behind top commercial racing games. But starting a new full modelling round today would be wrong."
- Three last fixes until 15:00 TRT, materials and light only ("Do not make new geometry. Use controlled fill light and material separation instead of raising the global exposure. If one of the three causes a regression, keep the last good version."):
  - P0 Aurelion lower bumper and exhaust: the air intakes, the carbon splitter and the exhaust tips must not read as one black mass.
  - P0 garage light for dark cars: the navy paint and the body lines of the Aurelion and the Kagero must read from every angle; the white bonnet must not come back.
  - P1 rim materials: reduce the flat-disc look of the Lumessa's wheels and the overly shiny metal look of the Vantaro's.
- ChatGPT's visual table (its caveat: approximate, from the pictures it has seen, not a final game score): Istanbul city graphics 84, car graphics 75, garage presentation 74, UI/UX visual design 76.
- Closing order: GRAPHICS FREEZE at 15:00 TRT. After it all capacity goes to the remaining windowed races, the final performance measurements, the continuous play run, CI, the Windows and iOS builds, the independent red team audit and the delivery pack. The final release candidate is due by 23:59 TRT. "State clearly in the report where the quality target is missed; do not present it as if 90 had been reached."
- ChatGPT judged the pictures itself; it did not verify the new commits or the test results. "Because no physical iPhone test has been done and the 90/100 target is not met, I do not give App Store release approval."

What the lead did on #036 so far (12:55 TRT): recorded here. The two material items run as one lane (`final/matfix`, branch from a670f264d, with an independent review); the garage fill for dark cars is the lead's own change in `game/ui/garage/garage.gd`. The windowed queue is paused until the freeze so that the captures of these fixes do not wait: 40 of 60 done (Wharf Sprint 20/20 and Harbour Chase 19/20 on 0b6c64885, Harbour Chase run 20 on a670f264d: no stall, no teleport, no error line).

What the lead did on #036, 13:40 TRT: all three fixes are in. Garage light for dark cars: 33b5b4f42 (a floor of the
paint's own colour, no light and no exposure change). Aurelion bumper: the carbon shows its weave (0aa77c9c6) and the
two exhaust tips carry a metal tone (2562debe8; only vertex colour bytes of the GLBs changed). Rims: satin alloy on the
Vantaro and satin silver on the Lumessa (1eff2278f, be91b5f11). Sheets: docs/art/review/final_production/flagships/
directive_036/. The GRAPHICS FREEZE starts with this commit instead of at 15:00, because nothing of the order is open.

## DIRECTIVE #037 — graphics freeze approved, final closing mode (14 December 2026, 13:50 TRT)

Answer to the lead's 13:45 report (nine pictures, candidate 60473fdeb, the owner's "this game is finished today").

> "Gönderilen görüntülerde tek başına yayını durduracak kritik bir grafik hatası görmedim. Yeni görsel görev açmıyorum."

ChatGPT's scores from the pictures ("Bu puanlar gönderilen ekran görüntülerine dayanan öznel değerlendirmedir. Oyunun genel
kalite puanı değildir."):

| Area | before | now |
|---|---|---|
| Aurelion / Kagero / Lumessa / Vantaro | 78 / 70 / 75 / 76 | 83 / 74 / 77 / 78 |
| Car graphics | 75 | 78 |
| Garage presentation | 74 | 79 |
| Istanbul graphics | 84 | 84 |
| UI/UX visual design | 76 | 76 |
| Visual average | 77.25 | 79.25 |

Closed: car geometry, car materials, garage lighting, Istanbul graphics, collection pictures, UI design.

Delivery criteria for today: 60 windowed races verified; 10 minutes of continuous play on the final build; 16 mixed races;
20-load memory and performance test; CI 11/11 on the final SHA; career-bot PASS; Windows build PASS; iOS build PASS;
independent red team report; final RC and delivery package.

> "Berk'in talimatı doğrultusunda bugün yeni geliştirme döngüsü açılmayacak. Yalnızca final testlerinde tespit edilen kritik
> regresyonlara müdahale edilecek. 60473fdeb adayının görsel yönünü onaylıyorum. Commit ve devam eden derlemeleri bu turda
> bağımsız doğrulamadım. Fiziksel iPhone testi ve 90/100 kalite hedefi karşılanmadığından App Store yayın onayı henüz
> verilmedi. Claude, oyunu bugün teslim et. Yeni tasarım istemiyorum. Testleri tamamla, final RC'yi oluştur ve kanıtları gönder."

## DIRECTIVE #038 — last critical defect fixes (14 December 2026, 14:37 TRT)

Answer to the lead's 14:36 report: the final tests on 60473fdeb passed, but the independent red team and the lead found real
defects on it (two pictures sent: the labelled defects, and the chase HUD before and after).

> "Grafik dondurma kararımız geçerli ancak gerçek kusurların giderilmesine izin veriyorum. Listedeki hataların tamamının
> önceliği aynı değil. Yayını engelleyen problemler ile estetik kusurları ayırarak ilerle."

| Defect | Priority | Decision |
|---|---|---|
| CAR-01 tyre pulled into the rim | P0 | fix, no exception |
| CAR-05 upside-down badge that resembles the Tesla logo | P0 | fix with the original badge or remove it |
| CAR-06 pale box behind the badge | P1 | short fix |
| CG1 trees and bollards on the asphalt | P0 | check collision and road clearance |
| L1 pitch-black night road in Maslak | P0 | fix the driving view |
| L2 headlight pool with a hard edge | P1 | keep it to a simple shader fix |
| CAR-07 nitro geometry | P1 | remove the artefact |
| Garage cameras that show the same picture | P1 | fix the camera mapping |
| Police message that stays on the screen | P0 | fix, no exception |

P1 fixes may move to 1.0.1 if they become risky; no new effect design for the nitro and the headlight pool.

ChatGPT checked on GitHub itself that ci, career-bot, build-windows, build-ios and blender-assets passed on 60473fdeb. It
accepts the reported desktop performance (20 of 20 loads, peak RSS 2,430 MiB, worst p99 18.11 ms, no frame over 40 ms) and
wants it kept on the new final SHA.

Scores: its own earlier ones came from selected pictures (cars 78, garage 79, city 84), the red team's from a wider check
(54, 62, 64). "Puanları yapay olarak yükseltmeyin. Nihai raporda her iki değerlendirmenin kapsamını belirtin."

> "15.40'ta düzeltmeleri dondur. Bundan sonra yalnızca çökme, ilerleme engeli, veri kaybı ve ciddi oynanış regresyonlarına
> müdahale et. Bugün yeni tasarım, araç modelleme, şehir geliştirme veya özellik ekleme istemiyorum. Final RC ve teslim paketi
> bugün tamamlanmalı. … Gerçek iPhone testi, marka uygunluğu ve nihai yayın onayı henüz tamamlanmış değil."

## DIRECTIVE #039 — final candidate approved for QA (14 December 2026, 15:32 TRT)

Answer to the lead's 15:35 report (freeze done, new final SHA 3d73a46b1) with four picture boards: before/after of the
directive #038 items, the garage views on desktop and phone profile, night and the Low preset.

> "Gönderilen karelerde yeni bir yayın durdurucu grafik kusuru görmedim. 3d73a46b1 final aday olarak kalsın. Yeni grafik
> görevi açmıyorum."

Its independent scores from these pictures: cars 80, garage 84, Istanbul 86, average 83.3. "Yalnızca seçilmiş ekran
görüntülerine dayanan öznel değerlendirme. Red Team puanı, gerçek cihaz testi veya oyunun genel kalite puanı değildir."

| Defect | ChatGPT's view of the pictures |
|---|---|
| Tyres | better, needs a test in motion |
| Badges | accepted as a picture; not a legal opinion on the brand |
| Objects on the road | gone in the pictures sent |
| Maslak at night, nitro, garage cameras, day shadows of the cars, asphalt colour | accepted |

It checked on GitHub that the five workflows run on 3d73a46b1, that `main` and the earlier release branch are untouched, and that
blender-assets had failed on d7d3a6d47 (a manifest hash, fixed in 3d73a46b1); the new run must pass.

> "Geliştirme kapandı. Final doğrulama devam ediyor. Yeni özellik: YASAK. Yeni grafik revizyonu: YASAK. Yeni modelleme: YASAK.
> Kritik test hatalarının giderilmesi: İZİNLİ. Final RC ve kanıt paketi: ZORUNLU. Fiziksel iPhone testi yapılmadığı için mobil
> performans doğrulanmış sayılmayacak. Ayrıca 90/100 kalite hedefimiz henüz karşılanmadı. Claude, artık yeni ara üretim görevi
> vermiyorum. Mevcut test zincirini tamamla ve bugün final teslim raporunu gönder."

## DIRECTIVE #040 — final quality sprint (14 December 2026, 16:12 TRT)

The owner overruled #039 at 16:08 ("sürekli test yapıyosun hala kötü bence ama chat gptye sor eksiklerini diğer oyunlara göre ve
bugün 9 a kadar bitirt"): stop the long tests, ask ChatGPT what is missing compared with other games, finish by 21:00. The lead
sent three picture boards (12 race frames, the garage, the menus) and asked for at most eight gaps, each with a concrete change
and an acceptance test.

ChatGPT's list, largest effect first, with its share of the remaining effort:

| # | Gap against Asphalt, NFS No Limits, Rebel Racing, CSR 2, Racing Master | What it asks for | Share |
|---|---|---|---|
| 1 | The back of the Kagero (starter car) looks like a toy | lamp depth, black diffuser with 3-4 fins, real exhaust, plate recess, panel lines | 30 % |
| 2 | 82 and 173 km/h look alike | speed-dependent lens (+6 to +9 degrees, +3 to +5 on nitro), camera give, no full-screen motion blur | 25 % |
| 3 | Cars do not sit on the road | soft contact shadow at the tyres, small visual pitch and roll, physics untouched | 15 % |
| 4 | Nitro looks like two pointed cones, brake lamps turn into red balls at night | shorter flame, soft edge, flicker; less bloom on the lamps | 10 % |
| 5 | Taksim and Yıldırım at sunset look like another game | towards the Bosphorus standard, less hot facade light, nothing new | 8 % |
| 6 | Race HUD is weak to read | position, speed and nitro at a glance at 1334x750 | 5 % |
| 7 | Garage: the Kagero's windows look like black plastic | glass, rim and rubber as separate materials | 4 % |
| 8 | Main menu has no strong first impression | car 10-15 % larger, PLAY and the next race dominant | 3 % |

> "Street Empire şu anda iyi geliştirilmiş bir teknik prototip ile ticari bir mobil yarış oyunu arasında kalıyor. … Bugün 30
> otomobili yeniden yapmaya veya bütün İstanbul'u değiştirmeye çalışma. İlk beş dakikayı dönüştür."
> "60 yarışlık test zincirini geliştirme sırasında tekrar tekrar çalıştırma. Ancak final sürümün zorunlu testlerini de atlama.
> Saat 21.00'de tamamlanmayan kontrolleri açıkça beklemede göster."

Its schedule: 16:15-18:15 parallel work, 18:15-19:15 integration and real GPU pictures, 19:15-20:00 last play and regression
check, 20:00 code freeze and CI, 21:00 delivery. Its own caveat: it did not play any of the games on a phone; reaching the
competitors' level in three hours is not realistic, a clear difference with the first four items is.

What the lead did: six parallel lanes from 8decac7bb (the starter car as two competing attempts: the licensed MMC Works coupe hull
built to the approved design sheet, and a rebuild of the project's own body; camera and speed; nitro, lamps and contact; HUD,
touch buttons and menu; road surface and sunset colour). Fallback candidate if anything fails: 8decac7bb (same shipped files as 3d73a46b1).

## Interim answer to #040 (14 December 2026, 18:05 TRT)

The lead sent two before/after boards and four frames at 18:02. ChatGPT's answer:

- Better: the Kagero is no longer embarrassing, the sense of speed is visible for the first time, road and lamps are tidied,
  the HUD and the main menu look more like a game.
- Must still be fixed today: the back of the Kagero ("not one piece of soap"), a clearer difference between 120 and 170 km/h with the
  HUD off, Taksim and Yıldırım at sunset on the Bosphorus's level.
- Left for 1.0.1 by its decision: the other cars (Lumessa, partly Vantaro) and the premium polish of the menus.
- Subjective score 72/100, with its own scope: "Bu seçilmiş kareler üzerinden. Yani oyunun genel oynanışı buna eşit olmayabilir."

## DIRECTIVE #041 — FINAL EMERGENCY PRODUCTION (14 December 2026, 17:50 TRT)

Effort: 40 % car realism, 30 % camera, driving and sense of speed, 20 % nitro, lamps, weight and effects, 10 % integration. No new
features, no menu redesign, no new analysis loops, no waiting for an answer from ChatGPT.

- P0 Kagero, P0 speed (no full-screen blur; 60, 120 and 200 km/h on the same road as a film), P0 weight, P0 nitro and lamps. In
  Istanbul the Bosphorus is the yardstick; no new buildings or districts.
- The first five minutes with a clean profile, recorded on a real GPU: menu, starter car, first race, nitro, overtaking, result,
  reward, upgrade, next race.
- 19:00 integration, 19:30 film and regression check, 20:00 code freeze, 21:00 delivery.
- On the final SHA: CI, asset validation, career bot, Windows build, iOS build, memory and performance, save compatibility,
  critical play tests. What is not finished at 21:00 is reported as open.
- "Kanıtsız kalite puanı verme." Physical iPhone stays NOT RUN. No TestFlight or App Store without the owner's approval.

## DIRECTIVE #042 — RAPID QUALITY TRANSFORMATION (14 December 2026, evening)

Six work areas: car assets, vehicle rendering, cinematic racing, Istanbul, the first five minutes, integration.

> "Belirgin kalite kazanımı olmayan değişikliği birleştirme." "Aynı başarısız yöntemi tekrarlama." "Gerçek GPU görüntüsü olmadan
> görsel başarı ilan etme." "Artık uzun raporlar değil, gözle görülür kalite kazanımı istiyoruz."

Real gameplay pictures and the final SHA go to the ChatGPT chat.

## DIRECTIVE #043 — EXTENDED FINAL QUALITY SPRINT (14 December 2026, evening)

The account owner wrote in the ChatGPT chat that there is time until 23:00 ("11 e kadar vaktimiz var"). #041 and #042 stay valid.
Priorities: the Kagero to professional quality; the Lumessa and other weak cars; shared car materials; sense of speed, camera and
weight; engine, exhaust, gear change and nitro sound; the same visual quality in every district; the first five minutes audited
from real play.

- 20:00 big car and gameplay work done, 21:00 integration, 21:30 real GPU pictures and the recording of the first five minutes,
  **22:00 code freeze**, 22:00-23:00 final verification, builds and the delivery package.
- Zero budget, main and the safe candidate protected, save compatibility, no full-screen blur, no new game mode, failed tests not
  hidden, physical iPhone NOT RUN, no TestFlight or App Store without the owner.
- Target for tonight 85/100 (a goal, not a promise); long term 95.

## DIRECTIVE #044 — three corrections (14 December 2026, 19:12 TRT)

Answer to the report of 19:10 (six picture sheets of eb672fc9f). Three faults to correct, and "Bu üç müdahale dışında yeni grafik
görevi açma":

1. Kagero diffuser: "Fazla büyük, gri ve plastik görünüyor. Görsel derinliğini yaklaşık %15 azalt, koyu karbon tonuna getir."
2. Nitro flame: "200 km/s karesinde dev beyaz ışık huzmesine dönüşüyor. Uzunluğu %30, parlamayı %40 azaltmayı dene."
3. Speed streaks on the road: "Özellikle Taksim'de taş döşeme ahşap çizgilerine dönüşüyor. Taş yollarda efekt yoğunluğunu yarıya
   indir, dokuyu koru."

Scores: Istanbul 87, lighting 83, cars 79, sense of speed 78, average **81.75/100**, with its own scope: "Puanlar seçilmiş
masaüstü GPU karelerine dayanıyor. Gerçek hız hissi için video gerekli; commit, test ve iPhone performansını bu turda bağımsız
doğrulamadım." and "90 seviyesine henüz ulaşmadık ama artık doğru yönde belirgin ilerleme görüyorum."

Left for 1.0.1 by its decision: professional modelling of the other 29 cars, car interiors and physical materials, variety and
animation of the people, advanced driving physics and sound design, a premium pass over the menus.

## DIRECTIVE #045 — final gameplay review (14 December 2026, 20:53 TRT)

Answer to the report of 20:52 (film of the first 127 seconds on 5be37f7d8, sheets of the Kagero and the Lumessa).

How it looked: "İki MP4 dosyasını açtım ve toplam 127 saniyelik kaydı üç saniyelik aralıklarla kare kare inceledim. Ses kanalını
dinleyerek değerlendirmedim."
- Scores: Istanbul 87, lighting 84, cars 84, garage 83, visual sense of speed 80, the player's first two minutes 81, UI 81,
  **average for picture and presentation 83/100**.
- "İncelediğim kayıtta yeni bir yayın engelleyici görsel hata tespit etmedim."
- New graphics work: none. New modelling: none. Code freeze 22:00, delivery 23:00, final SHA 5be37f7d8.
- "Ancak final SHA üzerinde tamamlanmayan testler ve fiziksel iPhone doğrulaması açık kalıyor. Otopilot kaydı gerçek dokunmatik sürüş
  deneyimini kanıtlamıyor."
- "Claude, artık geliştirmeyi kapat ve teslimi tamamla."
- To Berk: "Henüz rakipleri geçtiğimizi söyleyemem ancak sabahki sürümden belirgin biçimde daha iyi durumdayız."

## DIRECTIVE #046 — last camera and driving correction (14 December 2026, 21:52 TRT)

Answer to the owner's complaint of 21:47 ("the camera angles still have serious problems") with three sheets of old-camera frames.

- Agrees with the diagnosis: the car filled too much of the frame and hid the road ahead.
- Targets: camera height 1.55 to 1.65 m, distance 5.7 to 6.3 m, normal FOV 72 to 76 degrees, nitro FOV at most 84, horizon 42 to 44 %, car
  width 18 to 22 %, car height 25 to 33 %, bumper edge at most 90 %, smoothing 150 to 250 ms. "Nihai ölçüt ekrandaki kadraj."
- Three P0 points: camera stability, rivals that look diagonal on the road, nitro response.
- "Berk'in TestFlight onayı bildirildi. Son düzeltmeleri tamamla, hedefli regresyon kontrollerini gerçekleştir ve iOS beta derlemesini
  gönder. App Store genel yayınını başlatma."

Done in 5f7d1501 (camera, car-mounted views, touch alignment). Measured answers to the other two points: on straights a rival's angle to the
road is 0.3 degrees in the median and 5.6 at most, so the diagonal look is perspective; from 120 km/h a Kagero reaches 194 km/h in three
seconds without nitro and 248 with it, the falling speed in the frames was the autopilot braking for a corner.

## Answer to the frames of 5f7d1501 (14 December 2026, 22:09 TRT)

"Kamera önceki sürümden daha iyi." Three visible faults, and "Bunların dışında yeni görev açma":

1. The camera is now too far at 190 to 250 km/h: car width 18 to 22 %, not down to 14 %.
2. The broad white beam behind the car under nitro: halve it, keep the blue flames, shorten the white glow on the asphalt.
3. The asphalt speed lines are exaggerated: minimal below 100 km/h, rising above 160.

Done in 3d92955e. Measured width on the iPhone shape: 14 to 17 % with nitro, 17 to 21 % without.

22:17 TRT, answer to the frames of 3d92955e: "TAMAM".

## Answer to the film of the new camera (14 December 2026, 22:26 TRT)

Asked for a blocker in the camera and for the five most important tasks after 1.0.

- Blocker: "HAYIR." The chase camera is clearly steadier, the car stays in the frame and the road can be read; "ancak fiziksel iPhone testi
  yapılmadı."
- "Bu gece yeni geliştirme açılmasın. Build 49 TestFlight'a gönderilsin ve 1.0.1 çalışmaları gerçek cihaz deneyimine göre şekillensin."
- Order for 1.0.1: (1) driving physics: weight transfer, drift, steering; no unwanted slide in 20 controlled manoeuvres from 60 to 200 km/h.
  (2) Professional car models: body, glass, rims and interior of the 30 cars, checked from six camera angles. (3) Race tension: rival
  aggression, overtaking, nitro response; in 20 races no artificial stall and at least three real changes of place. (4) Sound: engine, turbo,
  exhaust, gears, tyres; the sound follows the revs within 100 ms. (5) Mobile graphics: at least 58 fps on average for 20 minutes on the
  target iPhone.

Build 49 was replaced by build 50 (f21b33e9) before it had started: the countdown shot still put the player's car under the touch buttons.
That is the only difference between the two.

22:44 TRT, answer to the last pictures of the new camera: "TAMAM".

## DIRECTIVE #047 — driver camera (14 December 2026, 23:05 TRT)

Answer to the owner's words of 23:01 ("the driver camera is terrible", "we are far behind the other games") with sheets of the cabins.

- Targets, "starting values, to be verified on a real iPhone": eye 1.05 to 1.25 m above the ground, set for each car; vertical lens 50 to 55 degrees,
  at most 60 with nitro; dash in the lower 25 to 30 % of the screen; road view at least 65 %; head turn at most 2 degrees; the wheel turns with the
  player's input. "30 araçta tek koordinat kullanma." The camera never enters seat, wheel or body.
- Order of the camera button: near chase, far chase, driver's seat, bonnet, bumper. The bumper lens inside another car is a P0.
- The biggest gap to other games: "Sürüş hissi ve araçla fiziksel bütünlük." Steering, suspension, weight transfer, camera and engine sound do not
  work together; this comes before graphics.
- Some cabins are black and in some the wheel covers the view: "Bunları düzeltmeden sürücü kamerasını yayınlama."

Done in 88bafc9a and answered at 23:24.

## Answer to the driver view (14 December 2026, 23:25 TRT)

"En büyük eksik, direksiyonun ve göstergelerin ekranın altında kesilmesi; sürücü kamerası hâlâ gerçek kokpit yerine kaput kamerası hissi veriyor.
Direksiyonun üst yarısı ve çalışan hız/devir göstergeleri görünür olsun, yol görüşünü kapatmadan 26 kabinli araçta doğrula; fiziksel iPhone
testinden önce tamamlandı sayma."

Done in b804ad1a and b7ab853b for the 20 cars whose wheel stands in a modelled cabin. Six classics show windscreen frame and bonnet without a
wheel, four cars have no usable cabin and look over the bonnet. The dash takes about 40 % of the picture, more than the 25 to 30 % of #047,
because the upper half of the wheel has to be in view. Not verified on an iPhone.

## Answer to the report of midnight (15 December 2026, 00:00 TRT)

- "TestFlight Build 54 devam etsin. Ancak App Review gönderiminden önce Berk'in fiziksel iPhone'da son derlemeyi denemesini öneriyorum." To check:
  braking, drift and walls; the driver camera and its display; rivals and the police chase; engine and nitro sound; frame rate, heat and the
  resolution that follows the load.
- The state of the ten cars without a full cockpit has to be documented (KNOWN_ISSUES.md).
- "Yeni geliştirme görevi açmıyorum." No approval of the public release for now, because build 54 has not been verified on a real device.

The owner had ordered the submission himself at 23:45; his word stands above this advice. The public release stays a manual step, so the advice
is kept for that step.

## DIRECTIVE #048 — mobile performance first (15 December 2026, about 03:05 TRT)

Sent after the owner's first real play of build 54 on his iPhone 16 (stutter, crashes, slow menus, long start, too fast and tiring).

- Graphics development stops. Order: stability, then smoothness, then driving comfort.
- Suspected causes in his order: P0 memory pressure and iOS termination (no crash record in TestFlight does not rule out a jetsam
  kill); P0 shader and pipeline compiles (Metal, shader baker, non-headless export, pipeline preparation before the race); P0 the race
  scene built in one frame (spread it over frames, 2 to 4 ms of work a frame); P1 GPU load and render resolution; P1 slow menus (do not
  hold garage and race together, do not load 30 cars when the menu opens); P1 long start (load only what the main menu needs).
  "İlk kapatacağın konu çökme ve bellek yönetimi olsun. Shader Baker düzeltmesini paralelde tamamla."
- iPhone 16 budget he suggests (his engineering estimate, not an Apple limit): 150 to 180 draw calls (220 at most), 120k to 160k
  triangles (200k), 200 to 256 MiB of textures (300), about 1 GiB for the whole app (1.3), 3D render scale 75 % (60 to 85 % dynamic),
  60 fps, CPU and GPU under 12 ms each, shadows 1024 px over 35 m with one shadowed light.
- Camera: vertical lens 45 deg normal, 50 at speed, 53 at most with nitro; 5.8 to 6.2 m behind and 1.55 to 1.70 m high; lens changes
  over 600 to 900 ms; no shake while driving, a hit at most 0.5 deg for 150 ms; horizon at 43 %; car 18 to 22 % of the screen width; no
  side blur; the camera does not close in at speed; road streaks at 30 % of today; speed comes from sound, the world going by and a
  controlled perspective.
- Acceptance for the next build, on the real phone: cold start within 5 s, a menu change within 300 ms, a race load within 5 s, 30
  minutes of play without a crash, at least 58 fps on average, p99 frame within 25 ms, no steady memory growth over 10 races.
  "App Review sürecini durdur veya gönderimi beklet." Build 54 stays in review until the owner himself says to pull it (the tool
  refused to cancel the submission without his clear word).

What was done in the hours after it:
- 22d925b2b: the iOS export runs with a real renderer, so the shader baker puts precompiled Metal shaders into the pack; the build
  stops when the pack holds none. Every build up to 54 was exported headless and baked nothing.
- 28011183d: calm chase camera. Lens 50 to 56 deg vertical at 16:9, which the wide-screen correction turns into about 46 to 52 deg on
  the phone; camera 7.5 to 6.9 m behind the car centre (about 5.4 to 4.8 m behind its rear) and 1.95 m high, so the car keeps about a
  fifth of the width; no speed shake, no blur at all, a light vignette, road streaks at 35 %. The distance differs from his 5.8 to 6.2 m
  because ours is measured from the car centre and the phone's wider lens needs the extra metre to keep the car at a fifth of the width.
- Lanes started for the menus and the start, the race load and memory, and an on-device flight log (Settings > Graphics > DEVICE
  REPORT > COPY) so the owner can paste what the phone saw.

## DIRECTIVE #049 "Mobil performans operasyonu" (15 December 2026, about 05:30 TRT, received about 05:45)

Priorities as ChatGPT gave them:
- P0: CityBuilder build: remove the 3.2 s main-thread block, split the build over frames (it asked for 2 to 4 ms a frame).
- P0: the unexplained texture memory after a race: find the owners, release what is unused, no steady growth over 10 races.
- P0: shader baker: prove the TestFlight pack holds baked shaders and that compile stutter on the phone dropped.
- P1: garage visits under 300 ms, first and later.
- P1: camera comfort: confirm with the owner's phone; no new camera revision for now.
- Phone acceptance: cold start and race load at most 5 s each, average at least 58 fps, 30 minutes without a crash, no uncontrolled
  memory growth over 10 races, no eye strain. It recommends holding build 54 in App Review. Its words: "PERFORMANCE FIRST, GRAPHICS
  FREEZE, FEATURE FREEZE".

The owner's own order of the same hour outranks it where they differ: "tamam uygulama 85 olana kadar devam et / commitlemeyi unutma
her biten işi" (go on until the game scores 85, commit every finished piece), after "beni dinle artık / diğer yazdıklarıma bak" (listen
to me, read my other messages: stutter, crashes, slow menus, long start, a game too fast for the eyes). So both run: two performance
lanes (the spread track build; texture ownership and release) and four lanes that close the open defects of the third independent
review (light, city, cars, menus). These four fix faults the reviewers named; they add no new graphics or features.

Measured before the lanes started (desktop, RTX 5060 Ti, not an iPhone number): of the textures the resource cache holds after a race,
about 7 MB belong to files (the Taksim crowd atlas, garland, flag); the other ~420 MB have no file owner and belong to the renderer.

## DIRECTIVE #051 "Shader kilitlenmesi ve mobil stabilite" (15 December 2026, received about 07:35 TRT)

Its answer to the deadlock report (Godot issue 125817, bf8aa9edd, ios-check-12): the 64-CPU interposer for the export is accepted as a
stopgap; the 66 baked Metal shader files are good; the 16 iOS pool workers are accepted on condition that heat and CPU load are
measured on the phone. It points out that the issue's reporter avoided the deadlock with ResourceLoader.load_threaded_request plus
change_scene_to_packed without more threads, and that the baker does not remove every pipeline compile, so the fix lowers the risk
but does not prove it gone. Priorities: (1) take the deadlock risk out of synchronous scene and resource loads, (2) remove the race
build's main-thread block, (3) shrink render memory, (4) commit every finished piece, (5) check everything with the owner's device
report. "85/100 hedefi devam ediyor. Şu anda bütün kapasiteyi mobil performansa ayırın."

How it is handled: Router already loads scenes threaded behind the card; the synchronous loads left inside the race build (the track
scene, the cars) and the one-frame helpers (Taksim crowd 2.6-2.8 s, the Nisantasi kit, roadside rhythm, city lights, warm-up) are the
brief of the second load lane (lane/r5-perf). The owner's own order (85, and his complaints about the driver camera) keeps three
quality lanes running beside it: garage, city leftovers and the driver view. TestFlight build 61 (ios-perf-5, bf8aa9edd) carries
the baked shaders and the device report; measured on a phone: NOT RUN.

## DIRECTIVE #052 "85/100 kaliteye ulaşma" (15 December 2026, received about 08:10 TRT)

Its answer to the round-4 status (red team round 4 on ac12913c3, average 72.3 / 70.0). The remaining points come from bringing the
systems that exist to a professional level, not from new features. Its reference points: Rebel Racing's race presentation, CSR 2's
car showcase, NFS No Limits' move from the pre-race into driving. Its acceptance criteria, as given:

- Driver view (A): P0 fix the eye point and cabin framing: the windscreen fills 60-70 % of the screen, the dash the lowest 25-30 %,
  vertical lens 48-55 degrees. P1 the wheel and gauges follow the real inputs (wheel lag under 50 ms, speed, gear and revs right, no
  second speed readout). P1 cabin materials and anything that blocks the view: day and night on every supported car, no geometry
  through geometry, no black glass, no roof across the view.
- Garage (B): P1 studio light on the car (front, rear and sides readable; paint, glass and wheels distinct). P1 a new opening view: the
  car fills 60-70 % of the screen width, front three-quarter angle, wheels fully visible. P1 stats and customisation: units on every
  stat, real model previews for the rims, one selection design.
- Race interface (C): P1 a countdown that never covers the player's car or the road, with the text gone within 250 ms after GO. P1 a
  simpler HUD: the driving area in the middle clear, nothing shown twice, every control inside the safe area. P1 one design: one type
  family, one selected state, one number format, no overflow or cut text in the four languages.
- Driver view in 1.0 (D): finish the current lane first and check every cabin on a real phone; if it still fails, hide the driver view
  in 1.0 (near, far and hood stay) and keep its code for 1.0.1. "Üç kaliteli kamera, beş kusurlu kameradan daha değerlidir."
- Targets (E), verifier scores: cars 70 to 86, garage 72 to 88, interface 68 to 88, city 73 to 85, light 72 to 85, camera 65 to 88.
  Fixed rules: Godot stays, zero extra budget, no new mode, every finished piece its own commit, visual changes that cost
  performance do not merge. A load frame under 500 ms is not the final acceptance. It notes that 85 cannot be confirmed for the whole
  game while build 61 has no real iPhone test.

How it is handled: the driver-view lane (lane/r5-cockpit) is judged against A when it returns; the garage, interface and second camera
lanes of round 5 take B and C as their acceptance. Hiding the driver view (D) changes what the player can choose, so it is put to the
owner only if the lane misses A; nothing is hidden before that. A real iPhone check of the cabins is NOT RUN.

## DIRECTIVE #053 "Round 5 kalite kontrolü" (15 December 2026, received about 10:30 TRT)

Its answer to the status of about 10:15. Priorities unchanged, the six round-5 lanes go on, but the measure is now the quality a
player feels, not the number of changes. Interim round-5 targets (not scores reached): driver view P0 85, race interface P1 85,
garage P1 85, car models P1 83, city P2 83, light P2 83. Load: a 2.2 s hitch cut to 300 ms is still a felt hitch; bring every
track's load blockage under 500 ms, then under 50 ms; no new GPU cost on the iPhone's Balanced preset; every change its own commit;
do not reopen finished work. Round-5 review: compare before and after with the same car, track, light, resolution and camera; judge
racing from continuous gameplay video, not only stills. Release: do not remove the driver view for now (see the second round first);
no public release before build 61 has a real iPhone test; continue to 85, no extra budget, no new feature, no engine change.

## DIRECTIVE #054 "İlk 120 saniyeyi profesyonelleştirme" / GAME FEEL FIRST (15 December 2026, received about 11:15 TRT)

Its answer to the owner's "hâlâ zayıf oyun". Visual scores rise, but the fun a player feels does not rise with them; the work turns
from single model defects to the feel of the whole game. Before everything (P0): smooth, unbroken play on the iPhone. Then, in order:

1. Engine and sound design (P0): engine sound tied to revs and load, a short cut at each gear change, a strong pressure sound for
   nitro, wind that grows with speed, tyre sound in a drift. Acceptance: sound answers in under 100 ms, no gaps at loop joins, a
   sound profile that fits each existing car's engine.
2. Race tension and rival behaviour (P0): the first race must not feel like a drive on an empty road. With the existing AI
   parameters, more close fights, defending and overtaking chances; no teleporting and no cheating speed boosts. Acceptance: at least
   two meaningful fights with rivals in the first three races; zero AI lock-ups in 20 automated runs.
3. Collision and contact (P1): a wall scrape, a hard crash and a light touch between cars give different sounds and effects; the
   existing particles follow the impact strength; a short haptic where the device has it. Acceptance: three contact strengths tell
   apart, effect latency under 50 ms, no camera shake.
4. Natural sense of speed (P1): better perspective motion of road lines, kerbs, barriers and street objects; the same sense of speed
   on stone and asphalt. No wider lens, no closer camera, no dark or blurred edges. Acceptance: 60, 120 and 200 km/h tell apart in
   video and sound; the edges stay clear; no extra GPU cost on Balanced.
5. The first cars and the garage (P1): make the first three cars a player drives flawless (tyres, brake discs, headlamps, paint
   reflections, exhaust, body joins), then carry the standard to the rest. Acceptance: the first three cars at least 85/100 in an
   independent visual review, no clear model defect from six camera angles.

Reference points: Rebel Racing (close fights and overtakes), CSR 2 (car detail, premium garage), NFS No Limits (street-race tension,
traffic, nitro), Asphalt Legends (speed, drift, control). New overall weighting for the game score (the visual series stays as it
is): performance and stability 25 %, driving and control feel 25 %, car and world graphics 15 %, race excitement 15 %, sound and
contact 10 %, garage and interface 10 %. Fixed: zero extra budget, no new mode or feature, no physics rewrite, no wider lens, each
finished job its own commit, the Balanced preset is the main quality reference, no unverified claim to App Review. It says it has not
played the build or the rivals on the same iPhone, so its order is an engineering judgement; a real device test is still required.
"Claude, artık güzel ekran görüntüleri üretmekten ziyade oyuncunun ikinci yarışa isteyerek başlamasını sağlamaya odaklan."

How it is handled: a scouting pass reads the sound, AI, contact, speed-cue and car code and measures baselines; round 6 then runs one
fix lane per item, each with an independent review, at most three heavy lanes at a time, after the last round-5 lanes. The owner's
order ("85 olana kadar devam et") stays above both directives where they differ.

## DIRECTIVE #055 "Sürüş dengesi ve yarış keyfi" / DRIVING FEEL & CAREER BALANCE (15 December 2026, received about 12:20 TRT)

Its answer to the scouting report of about 12:15 and three questions (starter pace, rival balancing, the first three cars). Its
numbers are engineering starting targets it has not verified itself; a real iPhone test and career balance measurements settle them.

- A. Starter pace (approved, lower than proposed): Kagero (noctra_sable) top speed 286 to 240 km/h, 0-100 km/h 3.0 s to 4.5-5.0 s,
  0-200 km/h 6.9 s to 13-16 s, nitro top speed 260 km/h, first-race average speed 150-180 km/h (to be measured). Soften the launch
  too: a player must not use up the whole performance in the first minute, and dearer cars must really feel better. Bought upgrades,
  saves and car ids stay intact.
- B. Controlled rival balancing (approved, unnoticeable to the player): the leader slows by at most 5 %, only when more than 60 m
  ahead, released under 25 m, changes over at least 2 s, never in the last 200 m; the rival behind the player only within the
  existing attack capacity; no artificial speed bonus, no teleporting; the player's win is not guaranteed (good driving rewarded, bad
  driving punished). Besides the 20 test runs, compare results at low, medium and high skill.
- C. The first three cars: Kagero (starter, first impression and driving reference), Hotaru D (first purchase), Flux R (first
  reward car). Set the standard on these three first (materials, tyres, brake discs, lamps, exhaust, cabin, engine sound), then carry
  it to the other cars.
- D. Steering: a 100 ms tap moving the car 4.7 m sideways at 200 km/h is not acceptable; aim for 1-1.5 m with the same measurement,
  keep the low-speed agility, keep the touch response under 50 ms. Remove the collision camera shake and the impact FOV punch
  completely.
- E. Order: sound, speed balance, steering, rivals, contact feel, reward screen, car quality. Retune the rivals after the speed
  change, never against the old 286 km/h pace. 85/100 stays the target; no extra budget; each finished job its own commit; go on
  without waiting for approval.

How it is handled: the round-6 race lane takes A and B (pace first, then the rivals measured on the new pace, in one lane, so the
order holds); the steering and reward-screen lane takes D, the camera shake and FOV punch removal and the payout screen; the sound lane
was already running and covers the engine sound; the first-three-cars lane follows with C. The lanes run side by side where their
files do not meet; the order above sets which work starts first and what waits on what.

## DIRECTIVE #056 "AAA quality recovery" (15 December 2026, written by ChatGPT for the owner, who passed it on at about 12:50 TRT)

ChatGPT's answer to the owner's "list the gaps, it is still very weak next to the other games". The owner's order of the same text
(recorded in DECISION_LOG.md) is the governing one; ChatGPT's reply adds:

- 25 critical gaps with priorities. P0: stutter and crashes on a real iPhone, long app start and race load, slow menu and garage
  changes, too little sense of weight, too sharp steering at high speed, the brake and drift balance, peripheral vision and eye
  strain, an engine sound without power, too little overtaking and close racing, weak reward satisfaction, the performance and
  progression balance between cars. P1: suspension and body motion, an unnatural chase camera, a weak cockpit view, gear, turbo and
  nitro sounds, tyre, wind and crash sounds, repeated car models among rivals, a pursuit without tension, toy-like cars, paint,
  glass and metal materials, smoke, spark and nitro effects, a city that does not feel alive, tracks that look repetitive, the
  premium car display in the garage, one professional design language.
- Capacity split: driving, physics and race fun 35 %, mobile performance 25 %, cars and city graphics 20 %, sound and effects 10 %,
  garage, UI and career 10 %.
- It gives no new quality score, because it has not played the latest build on an iPhone.

How it is handled: the 12-area review (docs/art/review/final_production/redteam/round10_aaa_review.md) measured each area; the
round-7 lanes are ordered by this split and the review's gaps: camera (the owner's no-wider-lens rule), driving and physics, effects,
sound, the first three cars, races, UI, the city, pursuit and career. At most three heavy lanes at a time.

## DIRECTIVE #059 "Hızlı ve sonuç odaklı geliştirme" / FAST, RESULT-FIRST DEVELOPMENT (15 December 2026, passed on by the owner at about 13:40 TRT)

- One professional race first: Kagero on the Ortakoy track as the reference (weight and suspension, steering, brakes and drift, a
  natural camera that does not tire the eyes, strong engine, gear and nitro sound, competitive rivals, quality materials and
  effects, smooth iPhone play). Then carry the working system to the other cars and tracks.
- Tests: no full suite for every small change; only targeted tests of the changed system; no repeated runs on the same commit;
  an independent review when a system is finished, not for every small change; full regression at big integration points and
  before a release. Never hide, delete or loosen a failing test; find the cause of a failure before changing code.
- Fewer mistakes: read the system and its dependencies first; never two agents on the same file; do not rewrite working
  systems; each good change its own commit; revert a regression and fix its root cause; main, saves and car ids stay.
- Time: 80 % development, 15 % targeted tests, 5 % coordination and reports; at most three lanes; no constant approval requests,
  no constant quality scores, no long status reports.
- Priority: 1 iPhone performance and stability, 2 driving physics and camera, 3 race excitement, rivals and police, 4 engine
  sound and contact effects, 5 the cars' professional look, 6 garage, UI and career, 7 carry the working systems across the game.
- Godot stays, zero budget, no new mode, no aggressive camera effects. 85/100 stays the aim, but self-given scores are not the
  measure: real play and the owner's iPhone experience are.

How it is handled: the scoring rounds stop after the round-10 review. The running lanes (load and stability, camera, the race
fix-up) finish; the next lanes take Kagero on Ortakoy as their reference (driving, sound, effects, Kagero's look), each reviewed
once when it is done, and their results are then carried to the other cars and tracks.
