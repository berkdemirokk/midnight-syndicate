# Quality scorecard, 2026-12-08 (head 4d817198, branch day/premium-push)

Same rubric, areas and weights as `QUALITY_SCORECARD_2026-12-07c.md` (63, head 5b503be4). Independent reviewer, did not
build the work. No Godot capture was run; only frames already on disk were judged. Commit messages were not evidence.
Every perf number below is the RTX 5060 Ti desktop, never an iPhone.

## Result: 67/100. Target 90: NOT MET. Release bar (90): NOT MET.

| Area | Max | Old (07c) | New | One-line evidence |
|---|---|---|---|---|
| City and lighting | 25 | 17 | **19** | Taksim cobble street, bollards with chain, static tram; Dolapdere lit bays and bunting; Yildirim terraces and skyline mosque; wet-road streaks no longer mirror columns. Still far from the concepts. |
| Vehicles, garage, UI | 40 | 25.5 | **27.5** | `car_paint_metrics.gd` CARS_FIXED now 27 names (was 8 in 07c), CARS_NEXT empty. Metric pass, not hero quality; garage not re-captured; UI gain is unmerged (see pending). |
| Physics/AI, performance | 35 | 20.5 | **20.5** | CI red on head with 5 failures (was 4). Budgets measured and held on desktop. B2 (no iPhone number) open. No new play-feel evidence. |
| **Total** | 100 | **63** | **67** | |

CI: `gh run list --branch ci-snap/integration-4d817198` gives run 47938715181, completed, failure. `gh run view --log-failed`:
`== 1223 tests, 5 failed ==`: test_detail_profile (2: districts resolve desktop values; built districts take desktop
ranges off the phone profile), test_far_scenery budget_night_and_day, test_landmarks lod0_stone_is_sliced_and_culled,
test_taksim_crowd crowd_placed_off_the_road. Confirmed red.

## Evidence per change

City and lighting (+2)
- Taksim (+0.75): `evidence/district_quality_20261207/before_after/taksim_street/sheet_tram_hero.jpg`. Day: real
  cobble setts, black bollards with chain, lit boutique windows with mannequins, Galata-type tower and arch on the axis.
  Night: warm facades, festoons. Against concept 03 it misses: the tram is a flat-shaded box with a toy cowcatcher and
  no readable "TAKSIM-TUNEL" face or interior, no rails in the road, the night road is dark asphalt with two gold
  smears instead of wet cobble with red/white reflections, facades are plaster-flat with no Belle Epoque ornament, no
  flags beside the tram, crowd is thin dark figures. Tram hero 220k/256 draws High night (desktop).
- Dolapdere (+0.75): `evidence/district_dolapdere/setpieces2/dolapdere_night_before_after.jpg` and `roadfix1`. Open
  garage bays with shelving and tyres, orange sodium lamps, bunting, tagged shutters; mirror columns gone, road still
  wet. Walls still show blocky stair-stepped pixel masses on the right and left (visible at top-right of the chase
  frames), and the district is still far from `06_Dolapdere.png`. Budget High 266,948 prims/262 draws, Low
  169,130/200 (desktop).
- Yildirim (+0.25): `evidence/district_yildirim/p10_final/sbs_night_low.jpg`. Terrace trees, bakery, lit mosque on
  the skyline, pass-4 sheet (`evidence/night_contrast/istanbul_night_pass4.jpg`) shows the left-side wet columns
  softened. Concept 07 still has a curved hill street, hanging laundry, a fountain square and cats; the game is a
  straight canyon. Low car-beside 223k (desktop).
- Nisantasi, Maslak, night passes (+0.25 together): parallax shop interiors with mannequins, pale stone kerb, banners
  merged to the head; Maslak curtain walls (`evidence/maslak/maslak_before_after.jpg`). Night pass 3 to 4 changes are
  small side by side; Galata and Taksim wet roads read well.
- Not credited: golden set still has 5 candidates missing (no new golden report).

Vehicles, garage, UI (+2)
- Paint (+2): CARS_FIXED lists 27 of 30 ids. Studio sidecars exist for batches 3 to 5 (high, lighting_valid). In race
  frames (player Kagero-type red car) the paint is smooth with rain beads and the wing/diffuser read well. Reviewer
  did not open all 27 studio shots, no garage frames were taken with the new set, and the metric measures normal
  noise, not beauty. Capped at +2 of the 3 the count suggests.
- Wheel-batch physics-tick crash fix and arden_ramjet Paint_White fix merged: correctness, no points.
- UI: no change on this head. Unmerged branch listed below.

Physics/AI, performance (0)
- Budgets: Taksim High night 345k, Yildirim High day worst 413k at LOD0 27 m (the 450k counter). All desktop.
- CI went from 4 to 5 failures and two of them are budget/landmark tests that guard the work credited above. Net 0.
- Race-start frames in the new sheets show 2nd or 3rd at 10 s (Yildirim 2, Dolapdere 3, Taksim 3, Galata 2,
  Nisantasi 4). Bogaz and human play test: nothing new.
- B2 open: no frame time, memory, heat or load number from an iPhone.

## Pending, NOT credited: origin/claude/ui-polish-77be74

Car names (no Turkish words), fonts, loading key art. CI red with 3 UI tests, unmerged, not on this head. Pending
about +1.5 (gap 10 loading card, plus menu polish) if merged green. Not in the 67.

## Gaps to 90 (23 points missing), ordered by points

| # | Pts | What is missing | Evidence | Fix and done criterion |
|---|---|---|---|---|
| 1 | 4 | Any iPhone measurement | BLOCKERS.md B2 open | Owner installs TestFlight build from a green head, 10 min each on bogaz_night, taksim_night, nisantasi_night, Low. Done: device model, iOS version, p99 frame time, memory, thermal state in GRAPHICS_BENCHMARK.md and under the card's pass line, or a fix list opened. |
| 2 | 4 | District art still reads as a game kit, not the concepts: Taksim tram and wet cobble at night, Dolapdere walls, Yildirim hill street | `sheet_tram_hero.jpg`, `dolapdere_night_before_after.jpg`, `sbs_night_low.jpg` against `docs/art/refs_local/districts/03,06,07` | Hero tram model with readable face and interior, rails and wet setts on Low, Belle Epoque ornament, flags; Dolapdere remove stair-step wall blocks; Yildirim curved street and laundry/fountain props. Done: Low frames with sidecars, lead side by side, budget held. |
| 3 | 3 | Hero cars: paint metric pass is not hero quality; garage not re-captured; Strike intake gap and boxy mirror; 3 of 30 cars left | CARS_FIXED 27; no new garage frames | Re-capture garage and 30 studio shots on phone profile, fix intake/mirror and the last 3. Done: 30 of 30, sidecars per car, defects gone by eye. |
| 4 | 3 | CI red on head | run 47938715181, 5 FAIL | Fix the 5 tests (the two detail_profile ones are a profile regression; the budget, landmarks and crowd ones are real guards). Done: green CI on the head that becomes the TestFlight build. |
| 5 | 3 | Race feel unproven: no human play test, Bogaz start, speed feel | BLOCKERS B20 open; no 200+ km/h frame pair | Owner plays one career chapter and logs notes; Bogaz top 3 at 10 s; speed FOV pair. Done: notes in BLOCKERS, race_start tests green incl. Bogaz. |
| 6 | 2 | Golden set and landmarks | 5 candidates missing, ranges provisional; mosque/bridge by day plain | Capture candidates, owner accepts, `golden_compare.gd` exit 0; own-built mosque and bridge relief. |
| 7 | 2 | Menus and loading card plain (pending UI branch) | ui-polish branch | Merge ui-polish green, key art behind loading card, one hero render on menu. |
| 8 | 2 | Unmeasured thermal/memory budget concept: 413k High-day worst is at the line | GRAPHICS_BENCHMARK, B23 | Settle the budget counter, cut headroom after the iPhone numbers. |

Gaps sum to 23. The last 4 to 5 points will be judged against best-in-class mobile racers (motion, crowd animation,
car lighting) and only show after the iPhone work.

## Time to 90 and to App Store

Pace: 54 -> 57 -> 63 -> 67 over 2026-12-07/08, about +3 to +4 per big parallel round, one round per 4 to 6 hours of
uninterrupted work, about 2 rounds per working day. Returns are diminishing: the cheap defects are closed, what is
left is hero modelling (tram, Dolapdere walls, Yildirim topology) and device work.

Critical path is owner-dependent, not compute:
1. Green CI head (agent work, 0.5 to 1 day).
2. iPhone test on a TestFlight build: build + TestFlight processing 1 day, owner session 0.5 day, review of a first
   external build 1 to 2 days (internal testers skip review). Expect thermal, memory and frame-pacing fixes after the
   first session: usually 2 to 4 working days of work and a second device pass (another 1 day). Owner supplies bundle
   id (B7), a borrowed 4 GB iPhone, and the trademark check for "STREET EMPIRE" and "Noctra".
3. Owner career play test (0.5 day) and the 2 GLB downloads (small, but owner approval and manual download set the
   calendar).
4. Art rounds, run in parallel with 2 and 3: about 4 rounds (2 working days) to reach about 80 on the rubric,
   4 to 6 more rounds to chase 90.

Estimate for score >= 90 with iPhone numbers: 8 to 14 working days. Estimate for App Store submission-ready (>= 90,
green CI, iPhone-validated Low profile, trademark and bundle id done): 10 to 16 working days; add 1 to 3 days Apple
review, so live in about 11 to 19 working days. The score bar is the risk: reaching 90 may need new kinds of work
(a hand-modelled hero tram and hero landmarks, animated crowd, car lighting), not more passes of the current kit. If
those are skipped the realistic ceiling on this rubric is about 82 to 85, and an iPhone result can pull points down
(B23 budget at 413k, mirror passes) rather than up.

Not checked: 27 studio shots individually, the audio, any phone, Godot captures (none run), ui-polish branch frames.
