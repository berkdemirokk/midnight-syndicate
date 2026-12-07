# Quality scorecard, 2026-12-07c (head 5b503be4, branch day/premium-push)

Independent re-score with the same rubric, areas and weights as `QUALITY_SCORECARD.md` (54, head 43772b1b) and
`QUALITY_SCORECARD_2026-12-07b.md` (57, head 204209d4). The reviewer did not build any of this work. No capture was
run: `tasklist | grep -ci godot` returned 4 (limit 3), so only frames already on disk were judged (committed, or
untracked in the branch worktrees where named). Commit messages were not taken as evidence; every point below is
tied to a picture, a sidecar, a test log or a BLOCKERS entry that was opened.

## Result: 63/100. Target 90: NOT MET. Release bar (90): NOT MET.

| Area | Max | Old (07b) | New | One-line evidence |
|---|---|---|---|---|
| City and lighting | 25 | 14 | **17** | Taksim Low night now has Beyoglu facades with balconies, garlands, tram and Galata-type tower in the race view, 100-138k prims / 104-179 draws (`evidence/district_quality_20261207/before_after/taksim_tram_vista/sheet_low_night.jpg`); Nisantasi kit has real relief on Low (`.claude/worktrees/district-nisantasi-04179e/evidence/screens/nisantasi_sheet/nisantasi_concept_sheet.png`, untracked); golden Bogaz/Galata re-baselined with owner approval, report ok 6 / range_broken 0 / candidate_missing 5 (`evidence/golden/rebaseline_20261207/golden_report.json`); Dolapdere still dark boxes (`evidence/district_dolapdere/bays/bays_vs_concept.jpg`). |
| Vehicles, garage, UI | 40 | 24 | **25.5** | All S2 UI defects closed and visible in the frames: map markers no longer overlap, loading card has event, tip and progress (`.claude/worktrees/ui-polish-77be74/evidence/screens/ui_d1_sweep/district_map_tr_2556x1179.png`, `loadcard_tr_2556x1179.png`); Kestrel Strike fender tear gone, louvred intakes (`.claude/worktrees/cars-batch-e0c7a6/evidence/screens/hero_car/kestrel_strike/seam_fix/after/white_front34.png`), paint gate still 8/30 (`game/tests/car_paint_metrics.gd` CARS_FIXED). |
| Physics/AI, performance | 35 | 19 | **20.5** | Owner ear check filled, all 36 items "keep" (BLOCKERS.md "Audio ear check", 6b6eb2d3); race-start work merged with headless top-3 test (`game/tests/test_race_start_districts.gd`), district frames show player 2nd-3rd at 10 s but Bogaz still 5th (`evidence/golden/rebaseline_20261207b_old_high_low.jpg`); CI red on head (run 47894519742: 4 x `test_detail_profile` FAIL; run 47899827073 startup_failure); no iPhone number (B2 open). |
| **Total** | 100 | **57** | **63** | |

## Frames relied on (render blocks)

- `evidence/night_contrast/taksim_night_before_after.jpg`, `evidence/wet_road/wet_road_before_after.jpg`,
  `evidence/taksim_crowd/crowd_before_after.jpg`: sheets labelled High night (crowd sheet also Low night and High day).
  Sheets carry no sidecar of their own; the labels are the builder's. High desktop is not the phone view.
- `evidence/district_quality_20261207/before_after/taksim_tram_vista/sheet_low_night.jpg`: labelled `low_night`, with
  draws/prims burnt into each tile. No committed JSON sidecar for these tiles: accepted as Low only on the label and
  the visibly reduced shading; a sidecar-backed re-shoot is still owed.
- `district-nisantasi-04179e/evidence/screens/nisantasi_sheet/nisantasi_concept_sheet.png` and
  `nisantasi_gate/*.json`: the gate frames read `preset high, phone_profile false`; the sheet has `low_night` and
  `low_sunset` rows (untracked, sidecars not opened for the Low rows).
- `evidence/golden/rebaseline_20261207b_old_high_low.jpg`: old golden / new High / new Low phone, Bogaz and Galata.
- `cars-batch-e0c7a6/.../seam_fix/after/white_front34.png` with committed sidecar
  `evidence/screens/hero_car/kestrel_strike/seam_fix/after/white_front34.json`:
  `{"adapter": "NVIDIA GeForce RTX 5060 Ti", "lighting_valid": true, "msaa_3d": 2, "phone_profile": false, "preset": "high", "rendering_method": "mobile", "viewport_size": [1920, 1061]}`.
- `ui-polish-77be74/evidence/screens/ui_d1_sweep/*_2556x1179.png` (PNG untracked, 72 JSON sidecars committed),
  captured 2026-12-07 21:25.
- Every number on this page names the RTX 5060 Ti desktop. None is an iPhone number.

## What changed, judged on the picture

City and lighting (+3)
- Taksim (+1.5): the "mustard canyon" is gone. Low night shows cream Belle Epoque blocks with balconies and cornices,
  lit shop cards, festoon arches that read at 20-60 m, a red tram on the left lane, and the tower plus arch on the
  axis. Against `docs/art/refs_local/districts/03_Taksim_Istiklal.png` it still misses: wet cobble/setts (the road
  is plain asphalt with a lane line), visible tram rails on Low, flags on the facades, the warm-white vs. cool-sky
  contrast, and crowd density near the camera (the crowd is thin sprite-like figures past 15 m). Facades are one
  cream tone from end to end. The night-contrast change is barely visible side by side (slightly darker walls).
- Nisantasi (+0.75): stone joints, balconies, burgundy awnings, boutique windows with dress forms, street trees.
  Reads as a street, not boxes. Still uniform cream; the concept's tree canopy, marble pavement, bollards and
  terraces are missing; the shop interiors are flat cards; frames only in an unmerged worktree folder.
- Golden (+0.5): Bogaz and Galata re-baselined with the owner's approval ('Evet, yeniden çek', c9e7ccec);
  report ok 6, range_broken 0. Five garage candidates still missing, ranges still `provisional`.
- Landmarks (+0.5): Ortakoy mosque now lit gold at night and the bridge has deck lamps and cable lights
  (rebaseline sheet, bogaz_night High and Low). By day the mosque is still a pale low-detail block.
- Wet neon road, Yildirim, Dolapdere (+0.25 together): Taksim/Galata wet roads read well; Dolapdere and Yildirim
  streaks read as vertical smears. Yildirim gained people and bunting but the left kerb still shows flat white
  quads at night (`district_yildirim/p4_life/sbs_night_low.jpg`). Dolapdere is still dark flat boxes with a
  painted-on sign band; no lift car is readable in the race view; far from `06_Dolapdere.png`.

Vehicles, garage, UI (+1.5)
- UI (+1): map is a clean schematic with no overlap, names in Turkish (KARADENİZ, MARMARA DENİZİ, BOĞAZ); the side
  card fades at the scroll edge; loading card shows the event ("Ortaköy Gecesi"), a real progress bar and a tip.
  The loading card is still plain (no art, no car, no track preview). #10 (store, not shipped) and #17/#18 (owner)
  remain.
- Kestrel Strike (+0.5): the torn fender/door seam is gone and the intakes have louvres. Still visible in
  `white_front34.png`: a stepped white panel and dark slot ahead of the door (side intake reads as a gap), small
  boxy mirror, flat front lip. Better, not hero-grade.
- Paint gate: 8 of 30, unchanged; CARS_NEXT not started. Garage not re-captured. No points.

Physics/AI, performance (+1.5)
- Audio (+1): every ear-check row reads "keep (owner, 2026-12-07)". A person listened; credited. The reviewer did not
  hear the sounds.
- Race start (+1): gameplay-race is merged (b172ed65, a6a7aeb8), with a headless test that a good launch is top 3 at
  10 s. Frames agree for the districts (Taksim 3rd, Galata 2nd, Yildirim 2nd, Nisantasi 4th) but the golden Bogaz
  frames still show 5th of 6 at 10 s. No human play test.
- CI (-0.5): the integration head is not green. Run 47894519742 (c76722f8) has 4 FAIL in `test_detail_profile.gd`;
  run 47899827073 on 5b503be4 is a startup_failure. Last green ci: 47878363307 (Taksim facade kit merge). Shipping
  from a red head is not acceptable.
- Speed FOV camera: test only; no frame pair shows the change. No points.
- iPhone: B2 still open. No device number anywhere. No points.

## Gaps to 90 (27 points missing), ten largest, ordered by points

| # | Pts | What is missing | Evidence | Fix and done criterion |
|---|---|---|---|---|
| 1 | 4 | Any iPhone measurement (frame time, memory, heat, load time) | BLOCKERS.md B2 open; every perf number names the RTX 5060 Ti | Owner installs a TestFlight build from a green head, runs bogaz_night, taksim_night, nisantasi_night on Low 10 min each, photographs the perf card. Done: numbers with device model and iOS version in GRAPHICS_BENCHMARK.md; p99 and memory under the card's pass line or a fix list opened. |
| 2 | 4 | Paint on 22 of 30 cars still fails the gate | `game/tests/car_paint_metrics.gd` CARS_FIXED 8; CARS_NEXT untouched | Apply the Revenant/Strike recipe to CARS_NEXT, then the starter and career cars. Done: CARS_FIXED >= 20, studio before/after sidecars per car under `evidence/screens/hero_car/<id>/`, LOD0 <= 90k tris. |
| 3 | 2.5 | Dolapdere and Yildirim on Low still read as flat boxes; Yildirim night white quads at the left kerb; Dolapdere unlike its concept | `evidence/district_dolapdere/bays/bays_vs_concept.jpg`; `evidence/district_yildirim/p4_life/sbs_night_low.jpg` | Give both the Belle Epoque-kit treatment (relief, trim, lit recesses); Dolapdere: open lit garage with readable car on lift, roller shutters, cables, hillside lights in the race view. Done: Low phone-profile day/sunset/night frames with sidecars, no white quad, side by side with `06_Dolapdere.png`/`07_Yildirim.png`, <= 230k/230. |
| 4 | 2 | Taksim and Nisantasi still short of their concepts | `taksim_tram_vista/sheet_low_night.jpg`; `nisantasi_concept_sheet.png` | Taksim: wet setts with visible rails on Low, flags on facades, two or three facade tones, denser near crowd; Nisantasi: full tree canopy, marble pavement, bollards, boutique interiors with depth. Done: committed Low frames with JSON sidecars, lead side by side against the concept, budget held. |
| 5 | 2 | CI red on the integration head | ci run 47894519742 (4 x `test_detail_profile` FAIL), 47899827073 startup_failure | Fix the detail-profile regression and the workflow startup error. Done: ci green on the head that becomes the TestFlight build. |
| 6 | 2 | Race start and feel: Bogaz still 5th at 10 s; no human play test; speed feel not shown | `evidence/golden/rebaseline_20261207b_old_high_low.jpg` (bogaz rows 5/6) | Bogaz grid/launch to top 3 like the districts; owner plays one career chapter and logs notes; a 200+ km/h before/after frame pair for the speed FOV. Done: race_start tests green including Bogaz, owner notes in BLOCKERS, frame pair committed. |
| 7 | 1.5 | Golden set incomplete: 5 garage candidates missing, ranges provisional | `evidence/golden/rebaseline_20261207/golden_report.json` | Capture the garage_*_1129 candidates, owner accepts the set, `ranges_status` final. Done: `golden_compare.gd` exit 0 on the head. |
| 8 | 1.5 | Landmarks by day: Ortakoy mosque and bridge low-detail, Galata tower plain | `rebaseline_20261207b_old_high_low.jpg` bogaz_day rows | Own-built mosque with domes/minaret relief and bridge tower depth. Done: Low and High day frames, tris in budget. |
| 9 | 1.5 | Garage not re-captured with the new heroes; Strike still has a side-intake gap and boxy mirror | `seam_fix/after/white_front34.png`; no new garage frames | Fix the intake/door step and the mirror; re-capture the garage hero shots on the phone profile. Done: 20 studio shots + garage frames with sidecars, defects gone by eye. |
| 10 | 1 | Loading card and menus plain next to top mobile racers (no art behind the card, no car/track preview) | `ui_d1_sweep/loadcard_tr_2556x1179.png` | Track key art or the next car behind the loading card; one hero render on the main menu. Done: re-run `ui_d1_sweep`, `test_ui_fit` green. |

The ten sum to 22. If all land the score is about 85; the last 5 points will only show in a new review against the
best mobile racers (polish of motion, effects, crowd animation, car lighting).

Not checked: the full local test run, the engine sounds themselves, the compressed textures in a frame, the speed
FOV in motion, any phone. No fresh capture was taken (4 Godot processes running).
