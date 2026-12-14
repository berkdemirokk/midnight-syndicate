# Test results: final production candidate (2026-12-14)

Candidate code: **b7ab853bc**, release branch `rc/v1.0-final-production`. It differs from 5be37f7d8 in the camera (all views, the countdown shot, a new driver view with wheel and live speed display), in driving, race
tension, sound, phone performance settings and street look (the last two hours, list "What changed last" in FINAL_RELEASE_REPORT.md).
Tests ran on the development PC (Windows 11, RTX 5060 Ti) or on
GitHub's runners. **Nothing here ran on an iPhone.** Every race was driven by the test driver (autopilot), not by a person.

The owner reopened development at 16:08 and asked for fewer tests and a better game. So the long local suites were not all repeated.
This file keeps two lists apart: what ran on the final code, and what ran on earlier code of the same day.

## On the final code, b7ab853bc, and on the steps before it

Every row names its commit. b7ab853bc changes only the driver view (seat position, lens, height of the speed display) against b804ad1aa.

| Check | Result |
|---|---|
| Driver view, race camera framing, car specs, detail levels: four test files, headless, on b7ab853bc | 51 tests, 0 failed |
| All 30 cars from the driver's seat on the grid (GPU, iPhone shape, b7ab853bc) | looked at: wheel and live display in view in 20 cabins; six classics with windscreen frame and bonnet; four cars without a usable cabin over the bonnet |
| First race in the driver view, six moments (GPU, iPhone shape, b7ab853bc) | looked at: the road ahead is open, the display follows the speed |
| Race, pursuit, handling, economy, onboarding, districts, HUD, touch, detail: targeted files, headless, on the working copy of b804ad1aa | about 300 tests; 8 failed on the way (police distances, star times, one HUD line) and were repaired; 0 failed at the end. The handling file ran before one value was set back (price of a hard turn 0.45 to 0.30); ci repeats it |
| Races in the iPhone's shape on the GPU, b804ad1aa: Ortakoy at sunset, Galata by day, police chase at night | exit 0, no error; looked at: no black blocks, no rails in the air, rivals within half a second, the chase on at 18 s |
| The exported Windows program | checked on f21b33e90 (2488 of 2488 resources open, 73 events, 21 of 21 races start, 0 faults); **not repeated yet** on b7ab853bc |
| Camera, speed feel, road look, wet road and effects: nine test files, headless, on 3d92955ea | 79 tests, 0 failed |
| Camera, framing and replay: three test files, headless, on f21b33e90 | 47 tests, 0 failed. New check of the countdown shot: the car ends at 0.83 of the width (limit 0.84) |
| One race from the countdown to the results board on the GPU, in the iPhone's shape (f21b33e90) | exit 0, peak 2.03 GB |
| Share of the width the player's car takes on the phone (3d92955ea) | Kagero 0.15 to 0.23 without nitro, 0.14 to 0.17 with it up to 220 km/h |
| A tap of 0.25 s on a straight, before and after the steering help (5f7d15014) | 120 km/h: 9.7 m sideways and 11 degrees off, now 4.5 m and 1.6 degrees after 1.25 s |
| Film of the first race, 34 seconds, 60 fps (3d92955ea) | looked at as a sheet by the lead, as a film by ChatGPT: no blocker in the camera |

## On 5be37f7d8, the code of 20:46 with the old camera

| Check | Result |
|---|---|
| ci, eleven jobs | passed (run 49351798120) |
| Eight races in a row in one process, off-screen window | 8.3 minutes, 60.0 fps, worst p99 17.51 ms, 0 of 29768 frames over 40 ms, peak 3776 MiB. The harness ends every run after 600 s, so the planned ten races became eight |
| Exported Windows package, headless | same result as above |
| Third round of the independent review | 31 findings (4 P1 entries, three different faults); three P1 entries fixed in 13e106e76, one open (tail of the Tenryu R) |
| Film of the first two minutes, sheets of both rebuilt cars | looked at by the lead and by ChatGPT |

## CI and builds

See BUILD_EVIDENCE.md for run numbers and links. ci on b7ab853bc: 1543 logic tests in four shards and 60 tests of the city matrix, 0 failed.

## Not run on this code

- Physical iPhone: **NOT RUN** by the team.
- The long drive, 20 race loads, 60 windowed races and 16 mixed races, frame time and memory. Since the last measurement the camera, the rivals'
  detail distance, the crowd, the phone resolution rule and the driver view changed. None of it was measured.
- A person driving with two thumbs, and anybody listening to the sound.

## Earlier today, on earlier code (not proof for the final code)

| Check | Code | Result |
|---|---|---|
| Five GitHub workflows (ci, career-bot, Windows, iOS without upload, Blender assets) | 8decac7bb | all passed |
| Exported Windows package: 21 district and hour pairs start a real race off-screen | 3d73a46b1 | 21 of 21, no error |
| Exported package: every scene, model, picture, sound and script opens | 3d73a46b1 | all but three old diagnostic scripts that nothing in the game uses |
| 20 race loads, memory and frame time | 60473fdeb | peak 2430.2 MiB, worst p99 18.11 ms, 0 of 6020 frames over 40 ms |
| 60 windowed real-time races of three events | commits before 60473fdeb | 60 of 60 finished, 0 stalls |
| Pursuit events, headless, 50 repetitions | the fix of the pursuit stalls | 50 of 50 without a stall (`pursuit/REPS.md`, repeated by a second reviewer) |
| Objects standing inside the kerb, scan of all tracks | 3d73a46b1 | Taksim 2871 to 12 entries, Nisantasi 999 to 14, Bosphorus 77 to 11, Yildirim 63 to 27; the rest are flat shade cards and edges |

Until 88bafc9a8 forces, grip, rivals, race rules and career data were the same as at 16:00. b804ad1aa changed them: the price of hard turns, walls
and drifts, the rubber band of rivals behind and ahead of the player, the distances of the police chase, the street of three events and the star
times of one time trial. So every older race result above describes the game **before** that commit.

## Changed test expectations

These tests were changed on purpose this evening because the look they pin was changed on purpose. No limit was widened to let a
failing feature pass.

| Test | Old | New | Why |
|---|---|---|---|
| Kagero size and body rays | old body | 4.358 x 2.000 x 1.291 m | new body |
| test_road_tone, night rows of five districts | black mirror values | damp road values | the night road was a black mirror |
| test_car_paint_glare, mirror tint by day | 0 | 0.6 | red paint turned cream beside sunlit stone |
| nitro flame test | cones | camera-facing jets | new flame |
| rear lamps at rest and braking | 2.8 / 6.0 | 0.75 / 1.9 | the old levels burned out to orange and white |
| test_polish, touch pads | words on the pads | drawn icons | new pads |
| test_events, first career card | ortakoy_night | the event marked NEXT | the career opens on the next event |
| onboarding hint | leaves after 40 s | leaves after 9 s | it covered the first race |
| onboarding hint, start | 6 s after the race load | 2 s after the car passes 20 km/h; new check: nothing shows on the grid | it covered the start lights |
| test_feel_fx, length of the nitro jet | at least 1.4 m | between 1.0 and 1.1 m | at 200 km/h the long jet was one white beam (directive #044) |
| test_loading_screen, bar at the hand-over to the race | 100 % | 40 % | the race's warm-up shows the same picture and fills the rest |
| test_car_materials, number plates | not tested | all 30 cars show their number on the second level of detail | 20 cars wore a blank plate from 6 m on |
| test_street_props, trees | not tested | no tree within 3.2 m of a hanging shop sign | signs stood in the crowns along the Bosphorus street |
| test_road_look, streak at 130 km/h | 0.3 to 0.7 | 0.55 to 0.95, same width | the road had to show speed before 200 km/h |
| test_road_tone, Galata night | 0.8 | 2.5 on Medium and High | the road was pure black between the lamps |
| test_bogaz_look_pins, Maslak at sunset | stock head lamp beam | 7 % | the beam drew a white fan on the evening road |
| test_pursuit_mode, test_pursuit_state | police 75 to 88 m behind, escape at 90 m | 35 to 60 m, escape at 130 m | the chase was over after 8 seconds |
| test_detail_profile, rivals on Medium | simpler model from 50 m | from 32 m | cheaper for phones |
| test_economy, test_persistence_restart: star time of one time trial | 60 s lap on the old street | 72 s and 60 s on the new one | the event moved to Yildirim |
| test_events, test_ui_career_districts | second and third event on the Bosphorus | Galata and Yildirim | seven early races ran on one street |
| test_iphone_perf_pass, test_race_warmup | fixed resolution and one warm-up pass on phones | resolution follows the load, coarse to fine warm-up | phone lane of the evening |
| test_time_of_day, evening streets | not tested | lamps at a tenth, signals at a fifth, own values for Low | new evening light |

## Objects of the test run that a reader may trip over

- Three old diagnostic scripts (`ai/diag_solo_track.gd`, `ai/diag_track_profile.gd`, `net/net_lan_smoke.gd`) are in the package although
  their helpers are not. Nothing in the game refers to them.
- The release build lists 73 events. The 12 Barcelona events exist only in debug builds (85 events there), so the career bot reports 85.
