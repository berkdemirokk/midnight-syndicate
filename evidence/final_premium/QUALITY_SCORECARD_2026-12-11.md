# Quality scorecard, 2026-12-11 (head cdb3327c, branch production/visual-reconstruction)

Same rubric, areas and weights as `evidence/final_premium/QUALITY_SCORECARD_2026-12-08.md` (67, head 4d817198). Independent review: one scorer and two skeptics per area. The final score per area is the median of the three, rounded to 0.5. No Godot capture was run. Only frames already on disk, sidecar JSON, code, tests and CI logs count as evidence. Commit messages and the review READMEs are not evidence. Every perf number below is from the RTX 5060 Ti desktop, never from an iPhone.

## Result: 73/100. Target 90: NOT MET. Release bar (90): NOT MET.

| Area | Max | Old (12-08) | New | Scorer / skeptic / skeptic | One-line evidence |
|---|---|---|---|---|---|
| City and lighting | 25 | 19 | **20.5** | 20.5 / 20 / 20.8 | Bogaz night now follows concept 01. Galata has the slate-cone tower and bay-window rows. Nisantasi has plane trees and stone boutiques. Every Low frame is inside 230 draws / 230k. Taksim, Yildirim, Maslak and Dolapdere are still far from concepts 03, 07, 04 and 06. |
| Vehicles, garage, UI | 40 | 27.5 | **30** | 30.5 / 29.8 / 30 | ui-polish is merged (menu hero, loading key art, onboarding backdrop). Results and HUD are rearranged. The career list scrolls. Catalogue renames and price sort are done. The hero cars have not changed, and three of them share one body. The garage tree is still a primitive. |
| Physics/AI, performance | 35 | 20.5 | **22.5** | 23 / 22.5 / 22.5 | The 5 old CI failures are cleared on d9120ed8 (green). Bogaz finishes top 3 at 10 s in frames and in CI. The head has no completed CI run, and the last completed run is red. No iPhone run (B2). |
| **Total** | 100 | **67** | **73** | | |

## CI state (read-only `gh run list` / `gh run view --log-failed`)

- Last green run: `ci` 48680197734 on d9120ed8. Logic shards 351+315+343+317 tests, 0 failed. All city-matrix jobs passed. d9120ed8 is an ancestor of the head, 18 commits back.
- Last completed run: `ci` 48693270786 on 5ea0e8db, **failure**. 2 tests failed: `test_ui_career_districts.gd::test_row_info_shows_whole_parts_that_fit` and `test_gap_fixes.gd::test_row14_no_vram_compressed_3d_texture_without_mipmaps`. The fixes are claimed in da6eacf5 and 49286f8f. No CI run has verified them: their runs (48696813579, 48696822244, 48696883893, 48696891804) were cancelled.
- Head cdb3327c: push run 48698515733 was **cancelled**. PR run 48698519284 was **in_progress** when checked. Earlier runs 48663859319 (f3fa930c) and 48676127796 (ff7c72b9) also failed, so the branch keeps switching between green and red.
- Verdict: CI on the head is **not proven green**.

## Evidence per change

City and lighting (+1.5)
- Ortakoy/Bogaz night (+0.65): `docs/art/review/ortakoy_round2/bogaz_night_low.jpg` and `bogaz_night.jpg` against `docs/art/refs_local/districts/Gorseller/01_Ortakoy_Bogaz.png`. They show the moon and clouds, the red H-frame bridge, a lit mosque with minarets, a yali, cafe terraces with red umbrellas and red streaks on the road. The Low road is still mostly dry. The day frames (`bogaz_mosque_day_low.jpg`, `bogaz_day_low.jpg`) earn no credit: the mosque is boxy, the hill looks like a cartoon, the sea texture is tiled, and a STREET RACING/NOCTRA board sits on a white barrier. The "before" pane on these sheets is round2_base, which is already post-12-08 work.
- Galata (+0.5): `docs/art/review/districts_round1/galata_before_after.jpg` and `districts_round2/galata_r1_r2.jpg`. The pink road, the NAR EVI neon and the stubby tower are gone. The tower now has a slate cone on the street axis, and the rows show bay windows, awnings, bougainvillea and wet cobble on Low night. This is the closest match to concept 02. The night sky is still too blue.
- Nisantasi (+0.4): `districts_round1/nisantasi_before_after.jpg`. Photo-real plane trees, a stone facade, ROSE TERZI and SAFIR boutiques with burgundy awnings. The Low night road reads as dry brown asphalt, and the trunks glow orange.
- Yildirim (+0.2): the bakery, bufe, bunting and skyline mosque were already in the base and already credited on 12-08. New this round: the facade texture swap, a red shopfront and a small hillside vista under a purple sky (`districts_round2/yildirim_r1_r2.jpg`). The street is still a straight canyon, and the bakery and bufe are flat white cards.
- Dolapdere (+0.15): `districts_round1/dolapdere_before_after.jpg` shows lit garage bays with lifts and tyres, and the orange blow-out is gone. The stair-step roof blocks and the smog sky remain.
- Taksim (+0.1): `districts_round1/taksim_before_after.jpg`. The setts, rails, festoons, crowd and bollards were already in the base. New: a patisserie window and stronger warm streaks. There is still no tram, no flags and no Belle Epoque ornament.
- Maslak (+0.05): `districts_round2/maslak_r1_r2.jpg` adds only a far gantry and a skyline tower.
- Deduction (-0.55): the budget reporting is overstated. `docs/art/review/districts_round2/README.md` quotes single-frame counts (Nisantasi High 246 / 253,568), but the sidecar 60-frame average is 396 / 355,022 (`combo_d2/nisantasi_night.json`). Galata High fell from 376 to 321 average, not "to 245". High got heavier on Dolapdere (365 to 404), Taksim (394 to 401) and Nisantasi (385 to 396). The claim "every Low frame got lighter or stayed level" is false: Dolapdere Low rose from 190/193 to 201/203 draws, Taksim Low rose from 172 to 175/177, and Yildirim night Low rose from 197 to 204. Every Low frame is still inside budget. The district texture guard fix has not passed CI.

Vehicles, garage, UI (+2.5)
- ui-polish merged (+1.5): eec0c770 is an ancestor of d9120ed8, which had green run 48680197734. That meets the 12-08 condition "merged green". Frames: `scratchpad/ui/garage_career/fix/tr/ui_main_tr_tr.png` (hero car, 4 art tiles, OYNA is the dominant control), `ui_loading_tr_tr.png` (Maslak key art, brand and car name), `ui_onboarding_tr_tr.png` (Bogaz backdrop). This closes 12-08 gap 7.
- Results/HUD (+0.25): `fix/tr/ui_results_tr_tr.png` shows a large "2." with stars and larger cash/REP. It is still a dark table with no car and no podium, 5 buttons share one row, and the red primary is still YÜKSELT. In `fix/tr/ui_hud_tr_tr.png` the nitro gauge is now a vertical segmented bar.
- Career/garage (+0.5): `scratchpad/uicmp_2.jpg` shows a scrolling list, the SIRADAKİ tag and a KİLİTLİ reason. `catalog/fix/garage_phone_*.png` shows START HERE and segment bars. Every card is at 0/5, so no frame shows a filled level. START HERE sits on TYRES for every car. The career-list test failed in run 48693270786, and its fix has no green run yet.
- Catalogue (+0.25): 6b67bc6a renames Altessa to Lumessa and Kante GT-R to Kante GT, sorts the strip by price, and adds the test `test_garage_order_is_by_price` (`game/tests/test_car_shop.gd:204`). The bars are still weak. NITRO shows 3.2 for the S, SS and M cars. The SS Lumessa shows ACCELERATION 9.5, below Kagero at 10.2 and Stampede at 11.9 (`garage_phone_kestrel_vanta.png`, `garage_phone_noctra_sable.png`, `garage_phone_arden_shaker.png`).
- Localisation / 3-size sweep: 0. TR, EN and ES were already in the 12-08 baseline. `results_hud/fix/sweep_tr/main_1334x750_tr.png` shows the hero car's nose cut off.
- Not credited: hero car quality. `ui_main_tr_tr.png` shows Aurelion with wavy paint, a sticker-like badge plate and a box roof scoop. Kagero, Lumessa and Aurelion share one fascia, vent and lamps. Stampede is flat with blown-out lamps. The garage tree is a primitive, and the floating STREET EMPIRE sign is clipped by the car roof.

Physics/AI, performance (+2.0)
- CI (+0.75 of the 3-point row 4): the 5 failures from 12-08 are cleared in green run 48680197734 on d9120ed8. The row needs green CI on the head, which is not met (see CI state).
- Race start (+1.0 of the 3-point row 5): `scratchpad/combo2/bogaz_day_low.png` shows 3/6 at 00:10.03 and 172 km/h. `combo_d2/taksim_night_low.png` shows 3/6 with gaps from -0.36 to +1.10 s. `combo_d2/yildirim_night.png` shows 2/6. The CI log of 48680197734 has `test_race_start_districts` passing with places 2 to 3 on all 7 setups, including bogaz and bogaz_same_car. The test also accepts a close 4th (line 44), so the gate is softer than "top 3".
- Budget cuts (+0.25): Galata High night went from 235,980 to 212,667 prims, and Nisantasi from 393,317 to 355,022 (`combo_d/*.json` vs `combo_d2/*.json`). The worst High is 404 draws (dolapdere_night) and 356,578 prims (taksim_night), inside 500 / 450k. Every sidecar has `render.phone_profile=false` and scaling 0.67.
- No points: desktop p99 (`combo_d2/taksim_night.json` 5.365 ms) comes from single 60-frame samples. The same Taksim cell reads 111 fps in districts_base and 240 fps in combo_d2. The speed shake, haptics, near-miss and apex-clamp commits (ca275193, 6f2a42ed, 92ab1f81, 0b8f8f8a) are backed by code and tests only, with no frames and no human play. Rival AI is unchanged (`use_racing_line` off). Bogaz High at 267 / 315,099 matched round 1, so B23 is not closed.

## District status (Low preset, sidecar `perf.draw_calls` / `perf.primitives`, 60-frame avg, RTX 5060 Ti desktop, phone_profile false; budget Low 230 draws / 230k)

| District | Concept | Low day draws / prims | Low night draws / prims | Status | What is left |
|---|---|---|---|---|---|
| Ortakoy/Bogaz | 01_Ortakoy_Bogaz | 140 / 195,466 (`combo2/bogaz_day_low.json`) | 149 / 195,963 (`combo2/bogaz_night_low.json`) | Night is close to the concept. Day is mid-tier. | Baroque mosque silhouette and relief, real Asian-shore massing in place of the cartoon hill, remove the sponsor barrier from the mosque view, stronger Low wetness with red reflections |
| Galata | 02_Galata | 195 / 144,835 | 198 / 143,565 | Best concept match | Deep night sky instead of blue, tower base, cafe chairs on the pavement. High avg is 321 draws, not 245. |
| Taksim | 03_Taksim | 175 / 208,013 (heaviest Low prims) | 177 / 205,597 | Low night is good but mostly carried over from 12-08 | Hero tram with a readable TAKSIM-TUNEL face and interior, flags, Belle Epoque ornament, red/white wet reflections. High avg is 401 / 356,578. |
| Maslak | 04_Maslak | 134 / 140,700 | 134 / 126,301 (lightest) | Off concept | Replace the neon arcade with a lobby or glass frontage, add an elevated highway curve and lit tower tops with skyline glow, wet Low road |
| Nisantasi | 05_Nisantasi | 166 / 168,110 | 189 / 172,350 | Big day gain, weak night | Wet Low road with red tail-light reflections, a lit boutique side on the left, less orange glow on the trunks. High avg is 396 / 355,022. |
| Dolapdere | 06_Dolapdere | 201 / 167,000 | 203 / 164,012 | Small gain | Remove the stair-step roof blocks, add the OTO SERVIS hero sign and a car on a lift, a night sky instead of smog, replace the plain concrete wall in the day frame. High avg is 404 draws (highest). |
| Yildirim | 07_Yildirim | 201 / 161,527 | 204 / 157,943 (most Low draws) | Still a straight canyon | Curved hill street, laundry, fountain square, cats, 3D bakery and bufe instead of white cards, deep night sky, fix the High mirror smear. High avg is 402 / 260,246. |

All Low frames are inside the 230 / 230k budget (`GRAPHICS_BENCHMARK.md` line 645). These are desktop proxies only.

## Gaps to 90 (17 points to reach 90; 27 points to 100), ordered by points

The points sum to 27 = 100 - 73.

| # | Pts | What is missing | Evidence | Fix and done criterion |
|---|---|---|---|---|
| 1 | 4.0 | Any iPhone measurement | BLOCKERS.md B2 open (line 6) | The owner installs a TestFlight build from a green head and plays 10 min each on bogaz_night, taksim_night and nisantasi_night on Low. Done: device, iOS version, p99 frame time, memory and thermal state recorded in GRAPHICS_BENCHMARK.md. |
| 2 | 3.0 | Hero car quality and body variety | `ui_main_tr_tr.png`, `garage_phone_noctra_sable.png` vs `garage_phone_kestrel_vanta.png`, `garage_phone_arden_shaker.png` | Fix the wavy paint, the badge plate, the box scoop and Stampede's flat look. Make Kagero, Lumessa and Aurelion different bodies, or drop one. Done: 30 of 30 studio shots on the phone profile with sidecars, defects gone by eye. |
| 3 | 3.0 | CI not green on the head (perf 2.5 + UI 0.5) | 48693270786 red (2 failed). Head runs 48698515733 cancelled, 48698519284 in progress | Stop the push/PR cancel churn. Done: a completed run on the head with 0 failed across all 4 shards and the city matrix, including the career-list test and the texture guard test. |
| 4 | 2.0 | Race feel not proven by a person | B20 open. No frame above 174 km/h. Feel props never rendered | The owner plays one career chapter and logs notes. Done: notes in BLOCKERS, a 200+ km/h FOV GPU frame pair, and GPU frames of the shake, bollard and delineator props with their draw cost. |
| 5 | 1.75 | Budget counter and phone profile (perf 1.5 + city 0.25) | B23 open (line 28). Every sidecar has phone_profile false. READMEs quote single-frame counts | Decide B23. Report the 60-frame avg in the review READMEs. Re-capture round 2 with `--phone-profile`. Cut the 396-404 High night draws or accept them in writing. |
| 6 | 1.5 | iPhone UI | B2. No touch overlay in `ui_hud_tr_tr.png` | Done: real-device frames of the menu, garage, results and HUD, with touch controls, the Dynamic Island safe area and 44 pt or larger targets. |
| 7 | 1.5 | AI quality on the head | No race_start_probe / gameplay_ai90 run on this head. drift_bogaz and maslak_elite blocked | Done: stuck, reset and wall-hit counts on all 8 tracks, a career bot run on the head, and both blocks resolved. |
| 8 | 1.25 | Taksim hero tram | `taksim_before_after.jpg`, no tram in any frame | Done: a Low night frame with sidecar showing a tram with a readable face and interior, flags, ornament and red/white reflections, inside budget. |
| 9 | 1.0 | Yildirim hill street | `yildirim_r1_r2.jpg` vs 07 | Done: Low day and night frames with a curved street, laundry, fountain and cats, 3D shopfronts, and no High mirror smear. |
| 10 | 1.0 | Results payoff | `ui_results_tr_tr.png` | Add a hero car or podium render, and make NEXT EVENT the red primary. Done: a frame sequence of the reward moment. |
| 11 | 1.0 | UI motion and feel | All UI evidence is stills | Done: a harness capture or video of the count-ups, transitions and garage camera. |
| 12 | 1.0 | Garage scene | `catalog/fix/garage_phone_*.png` | Replace the primitive tree, move the STREET EMPIRE sign clear of the car, and thin the control groups around the car. |
| 13 | 1.0 | Perf proof beyond single frames | 111 vs 240 fps on the same Taksim cell | Done: a 90 s moving desktop run per district with p99, load time and the run-to-run spread. |
| 14 | 0.5 | Maslak to concept 04 | `maslak_r1_r2.jpg`, `combo_d2/maslak_night_low.png` | Done: no arcade, an elevated highway curve, a lit skyline and a wet Low road in Low frames. |
| 15 | 0.5 | Dolapdere to concept 06 | `combo_d2/dolapdere_night_low.png` | Done: no stair-step roofs, an OTO SERVIS sign, a car on a lift and a night sky. |
| 16 | 0.5 | Ortakoy day | `ortakoy_round2/bogaz_mosque_day_low.jpg`, `bogaz_day_low.jpg` | Done: a baroque mosque, real shore massing, no sponsor barrier in the mosque view, and the sea tiling gone. |
| 17 | 0.5 | Low wet roads and night skies | `nisantasi_before_after.jpg`, `galata_r1_r2.jpg`, `yildirim_r1_r2.jpg` | Done: wet Low roads on Nisantasi and Maslak at the Taksim/Galata level, and deep night skies on Galata and Yildirim. |
| 18 | 0.5 | Small UI defects | `fix/tr/ui_map_tr_tr.png`, `sweep_tr/main_1334x750_tr.png` | Done: the map ÖDÜL row is not clipped, no QUIT button on iOS, and the car nose is not cut at 1334x750. |
| 19 | 0.5 | HUD on a live phone-profile race frame | `ui_hud_tr_tr.png` | Done: touch controls visible, a larger position chip, and "%10" instead of "% 10" in Turkish. |
| 20 | 0.5 | Stat bars that tell cars apart | NITRO 3.2 for every car. The SS car has the shortest ACCEL bar | Done: bars differ by class in garage frames, plus a test. |
| 21 | 0.5 | Owner trademark and font decisions | B18, B4 | Done: the owner signs off on the maker and model names and the display font. |

Sum: 4 + 3 + 3 + 2 + 1.75 + 1.5 + 1.5 + 1.25 + 1 + 1 + 1 + 1 + 1 + 8 x 0.5 = 27.

## Method note

This is an independent review. None of the reviewers built the work. Per area, one scorer and two skeptics judged only the evidence on disk: real capture-harness frames opened by eye (the concepts in `docs/art/refs_local/districts/Gorseller/`, the round base, round 1 and round 2 district frames, the Ortakoy round 2 sheets, and the UI base and fix frames), the sidecar JSON 60-frame averages (`perf.draw_calls`, `perf.primitives`), code and tests read with git, and read-only `gh run list` / `gh run view --log-failed`. Commit messages, builder reports and README claims were not used as evidence; where a README and a sidecar disagreed, the sidecar was used. The area score is the median of the three reviewers, rounded to 0.5. No Godot, Blender or capture run was made for this card. Every perf number is from the RTX 5060 Ti desktop with phone_profile off. The iPhone was not run (B2 open), so no iPhone item gets any credit. Not checked: the 30 studio car shots one by one, every EN/ES frame, audio, and the outcome of the in-progress head run 48698519284.