# Final release report: STREET EMPIRE 1.0, final production candidate (2026-12-14)

**Verdict.** **Submitted to App Review on the owner's order, not released.** Version 1.0, build 54, commit b7ab853bc, 15 December 2026, 00:26 TRT, state "Waiting for Review". The
release after an approval is a manual step of the owner. The build passes every automatic test of the project, the store page is complete, and nobody in the
team has driven it on an iPhone. It is below the quality target: about 48 of 100 for the whole game in the last weighing (one build earlier), 66.7 and
64.2 for its pictures.

**Open before the App Store release:**

1. No physical iPhone test has been run by the team (**NOT RUN**). The owner looked at a TestFlight build on his phone at about 22:57 and
   reported serious problems, by name the driver camera; which build it was is not known. Nobody has driven the final build on a phone yet.
2. The quality target of 90 of 100 is **not met** (scores below). The last and strictest look gave about 48.
3. App Review: Submitted on 15 December 2026, 00:26 TRT, with build 54, on the owner's order of 23:45 ("push what you have done, send it to TestFlight and from there to the review"). State at 00:27: "Waiting for Review"; Apple names up to 48 hours. The public release stays manual. ChatGPT advised at 00:00 to wait for a test on a real iPhone first; the owner's order came first, and the submission can be taken back at any time.
4. One P1 of the third review is open: from behind, the tail of the Tenryu R looks broken (KNOWN_ISSUES.md). It is cosmetic.

Candidate code: **b7ab853bc**. Release branch: `rc/v1.0-final-production` (moves to b7ab853bc, without force, as soon as the career bot and the Windows build of this commit are green; until then it stands at 8f5352a57). It differs from 5be37f7d8 in the camera (all views, the countdown shot, a new driver view with wheel and live speed display), in driving, race
tension, sound, phone performance settings and street look (the last two hours, list "What changed last" in FINAL_RELEASE_REPORT.md).
Pictures named `phone_*` are from the last two commits, `new_camera_*` and `store_page` show the chase camera that is still the same; the other
pictures and the long drive are from 5be37f7d8 and show the old one. The older release branches
`rc/v1.0` (89d60096) and `rc/v1.0-final` (b0a3134a) and `main` were not touched.

The candidate of 16:00 was `8decac7bb`. The owner judged that build "still bad" and reopened development (directives #040 to #045);
the list "What changed this evening" is the answer to that. Fallback if the final code has a fault nobody has seen yet:
`eb672fc9f` (19:09), where all five workflows passed too (BUILD_EVIDENCE.md).

## Gate table (Issue #33 and directives #025, #026, #037, #041, #043)

| Gate | State on b7ab853bc | Where |
|---|---|---|
| ci: assets, licences, logic tests in four shards, seven districts and the city catalogue | **passed** (run 49390755395) | BUILD_EVIDENCE.md |
| Career bot: all events of the career, headless | **in progress** (run 49390966235) | BUILD_EVIDENCE.md |
| Windows build | **in progress** (run 49390972227) | BUILD_EVIDENCE.md |
| iOS build, archive and upload to TestFlight | **passed** (run 49390755243) | BUILD_EVIDENCE.md |
| Blender sources open and rebuild | **passed** on 13e106e76 (run 49361393298); no model and no Blender source has changed since | BUILD_EVIDENCE.md |
| Old saves load (versions 0 to 9), torn files recover | part of ci | `game/tests/test_game_state.gd`, `test_city_registry.gd`, `test_persistence_restart.gd` |
| Exported Windows package: every resource a player can reach opens, 73 events complete, 21 district and hour pairs start a race | checked on f21b33e90 (2488 of 2488 resources open, 73 events, 21 of 21 races start, 0 faults); **not repeated yet** on b7ab853bc | `pack_check/`, TEST_RESULTS.md |
| Film of the first minutes on a clean profile, real GPU | 126 s on 5be37f7d8 (first launch, first race, result, upgrade, second race); 34 s of the first race with the new camera on 3d92955ea | sent to the owner and to ChatGPT |
| Film of 60, 120, 200 km/h and nitro on the same road | done on 5be37f7d8 with the old camera | sent to the owner |
| Continuous driving | 8.3 minutes, eight races in a row, on 5be37f7d8; **not repeated** | PERFORMANCE_REPORT.md |
| RSS below 4096 MiB, p99 below 20 ms | met on 5be37f7d8 (3776 MiB, 17.51 ms); **not repeated** | MEMORY_REPORT.md, PERFORMANCE_REPORT.md |
| 20 race loads in a visible window | **not repeated**; last run on 60473fdeb | MEMORY_REPORT.md |
| 60 windowed real-time races, 16 mixed races | **not repeated**; last run on earlier code of the day | TEST_RESULTS.md |
| Pursuit stalls | fixed in the morning (50 of 50 repetitions on that code); its tests run in ci; the chase distances changed once more in b804ad1aa | `pursuit/` |
| Warning at photo_fronts.gd:357 | **not reproduced**, suspected line replaced | `photo_fronts/` |
| Independent score of at least 90 | **not met** (66.7 and 64.2 for pictures of 5be37f7d8; about 48 for the whole game on 88bafc9a8) | RED_TEAM_REPORT.md |
| Physical iPhone | **NOT RUN** by the team; the owner looked at a build on his phone at about 22:57 and reported serious problems | KNOWN_ISSUES.md, G1 |
| Owner's yes | TestFlight: **given** 14 December, 21:47. App Review: **given** 14 December, 23:45 ("push what you have done, send it to TestFlight and from there to the review"). Public release: not given, stays manual | |

## Scores

Nobody has given one score for the whole game. These are separate judgements with separate scopes; they must not be averaged.

| Source | Looked at | Cars | Garage | Istanbul | UI/UX | Average |
|---|---|---|---|---|---|---|
| ChatGPT, 13:50 | selected pictures of 60473fdeb | 78 | 79 | 84 | 76 | 79.25 |
| ChatGPT, 15:32 | selected pictures of 3d73a46b1 | 80 | 84 | 86 | not asked | 83.3 |
| ChatGPT, 18:05 | selected pictures of 5f674eac1 | not split | not split | not split | not split | 72 ("on these selected frames; the general gameplay may not be equal to it") |
| ChatGPT, 19:12 | selected pictures of eb672fc9f; no film seen, nothing run | 79 | not asked | 87 | not asked | 81.75 (with lighting 83 and sense of speed 78) |
| ChatGPT, 20:53 | the film of the first 127 seconds on 5be37f7d8, one frame every three seconds, sound not heard | 84 | 83 | 87 | 81 | 83 (with lighting 84, sense of speed 80, first two minutes 81) |
| ChatGPT, 22:17 and 22:26 | frames and a film of 34 seconds on 3d92955ea, the new camera | | | | | no score asked; no blocker for 1.0 in the camera, "no physical iPhone test was made" |
| Own weighing, 23:15 to 23:35: six reviewers (driving, race, sound, phone, first ten minutes, look), one who tried to refute them and ranked | code, headless races, measured mix and phone-shaped frames of 88bafc9a8; other games from general knowledge | 52 (look) | | | | **about 48** (driving 45, race 38, sound 46, phone 52, first ten minutes 47) |

Red team, round 3, on 5be37f7d8 (reviewer / verifier, desktop frames only): cars 65 / 62, garage 73 / 66, city 66 / 64, lighting 67 / 65,
UI/UX 69 / 68, camera 60 / 60 (capped, because smoothness cannot be judged from stills). Average 66.7 / 64.2. **The final code was not scored
again** by this team; camera, driving, races, sound and street look changed after that round.

The weighing in the last row is the only one that looked at the whole game as a player meets it, and it is the lowest. Its heaviest findings were worked on
in the last commits (next section); the result was not scored again.

## What changed last, after the owner's messages of 22:57 to 23:45

"I looked at it on the phone, there are serious problems", "the driver camera is terrible", "we are far behind the other games", "weigh all the
problems", "have the others solved too". Commits 88bafc9a8, b804ad1aa and b7ab853bc.

- **Driver view.** It was a lens on the bonnet. Now the eye sits in the seat: 20 cars show their own dash, the upper half of a wheel that
  turns and a live display with speed, gear and revs; six classics look past their windscreen frame, four cars without a usable cabin over the bonnet. The bumper view no longer
  enters the car ahead.
- **Driving.** Turning hard and leaning on a wall cost speed, a held drift pushes a little and fills nitro, the steering pads answer finely on a
  short tap, and a tap on the last red lamp gives a perfect start.
- **Races.** Rivals behind a leading player close up to the bumper, a boss far ahead eases off, overtaking and near misses are called out and give
  nitro, the last lap and the last 300 m are announced, the first rivals are slower for a newcomer, and the second and third event run in
  Galata and Yildirim instead of on the first street again.
- **Police.** The chase lasts: cars start 40 to 56 m behind instead of 75 to 88, and escaping needs 130 m instead of 90.
- **Sound.** Quieter rivals, a nitro that does not cover everything, an own redline and turbo for each engine, rain, stronger haptics.
- **Phone.** The resolution follows the load on the Medium preset, rivals switch to their simpler model earlier, shadows are cheaper, and the
  loading screen warms up the materials coarse to fine. The effect on an iPhone is **not measured**.
- **Look.** No black streets in shade, small cobbles, no rails that hang in the road, lighter barriers, more people, smaller dark pools behind the
  race texts.

Still true after these changes: never braking is about 3 seconds a lap faster than braking, and a car nobody steers can probably still win the
first race. The ranking puts the work that is left at about 65 working days (corners that need the brake, rivals that fight, cars that feel and
sound different, street and car detail, soundtrack, career order).

## What changed after the owner's message of 21:47

"The camera angles still have serious problems." He was right: on the phone's wide screen the player's car filled up to half the height, its
bumper was cut off by the lower edge and it hid the road ahead. The old frames and the new ones are side by side in
`final_frames/new_camera_before_after.jpg`.

- **Camera.** Both chase views are new. The whole car stays in the frame and takes about a sixth to a fifth of the width, the horizon keeps its
  place at every speed, and the road ahead is open. Bonnet and bumper view now sit on each car's own body instead of one fixed point.
- **Countdown.** The flight to the grid used to put the player's car under the brake and nitro buttons. It now stays clear of them.
- **Steering with thumbs.** A short tap used to leave the car standing across the road. With no pad held, the car now turns parallel to the road
  again. A tap of 0.25 s at 120 km/h moves it 4.5 m sideways instead of 9.7 m.
- **Nitro and speed.** The white light behind the car is halved, the blue flames stay. The asphalt shows no speed streaks below 100 km/h.
- **Before that, from the third review** (13e106e76): tram rails and lane lines lie flat in the road, white rivals keep their shape at night,
  the road studs are small, and the menu shows version and build number.

## What changed this evening (since 8decac7bb)

- **The starter car.** The Kagero is a new body: a wide red coupe with its own rear bumper, a deep number plate pocket, C-shaped
  lamps, a low dark carbon diffuser with thin fins and two steel pipes, tyres with tread, seats behind real glass. Before, it was a
  nearly black, smooth shape; its first diffuser of the evening was a large grey tray and was rebuilt after ChatGPT's second look.
- **The first rival.** The Lumessa stands in front of the player on nearly every grid. It has a real tail now (black lamp band with four
  round lamps, bumper with a plate recess, finned diffuser, four pipes, engine louvres), framed side windows, shut lines, swept head
  lamps and tyres with tread. Before, it was a smooth shape with two pairs of red rings.
- **Speed.** The lens, the road's streaks, dust and grit follow the real km/h; the asphalt streaks fully from 162 km/h. (The camera of this
  step was replaced later in the evening, see above.)
- **Nitro.** Two short, soft blue-white jets instead of cones, a push that reaches the camera at once. After ChatGPT's second look
  the jets became a third shorter and 40 % dimmer, and their lamp no longer turns the evening road white.
- **Sound.** The engine note follows the rev counter (median error 7 cents, before 62), each upshift falls by the gear ratio with a short
  cut and an exhaust crack, nitro is a hiss, a burst and a roar, light contacts are heard over the engine, and the music is back in the
  race 4 to 5 dB under the engine. Measured from the real mix (`sprint/sound.md`); **nobody has listened to it yet**.
- **Stone streets stay stone.** In Taksim and in the Bosphorus back street the speed streak turned the setts into long planks; setts now
  take half of it and keep their joints.
- **Districts.** Taksim, Yildirim, Nisantasi, Dolapdere, Galata and Maslak share one natural evening light; before, street lamps at full night power painted them orange. The night road of Galata and Taksim shows its stone instead of black. Red paint stays red beside sunlit stone.
- **People and traffic.** Photo people instead of faceless figures, yellow cabs with a lit sign, traffic with a face and lit
  head lamps, shop names that no longer repeat next to each other, the bridge ends in a hill instead of mid-air.
- **Garage.** A calm dark room with a mirroring floor; RACE takes the car on screen; the car strip follows a finger.
- **Menus and HUD.** Drawn touch buttons, a nitro bar, new full-screen pictures of the districts on the career, loading and first
  launch screens, one accent colour (lime), short readable lock texts, a question before RESTART and QUIT.
- **Faults seen in the film of the first minutes (19:15) and fixed.** The drift hint lay over the start lights and the countdown; a white
  ferry behind the standings wiped the header row out; a white rival burned to a flat sheet in the day sun; every race loaded behind
  up to four pictures with a bar that started twice (now one picture and one bar from the menu to the grid); the board called the
  player "Nova Rike" after the race HUD had said "You"; the race gauges flashed up for half a second before the countdown; a shop sign
  stood in the crown of the tree beside the first start line (and in 56 other places on that street); twenty cars wore a blank number
  plate from six metres on, so the player saw empty plates in front of him in every race; the touch help of the first launch described
  the layout of November (steering beside the map, nitro left of the brake) in all four languages; the reward line of the first win
  ran off the left edge of the screen; the word "BAŞLA" at the start covered the standings.
- **Faults found by the review of 18:15 and fixed.** The pause button could not be pressed with a second finger after the first
  pause of a race; a tap on a far car in the collection froze the garage; locked career events named the wrong event; the music
  stayed quiet after RESTART; a rival could wear the player's colour; the police light bar was burned white.

What changed earlier in the day (pursuit stalls, memory, objects on the road, release build without Barcelona) is in
TEST_RESULTS.md, MEMORY_REPORT.md and the entry of 14 December in PROGRESS.md.

## What a player gets

73 events in seven Istanbul districts by day, at sunset and at night, 30 cars, upgrades, paint and rims, a basic police
chase, traffic, replay, four languages, offline, free, no purchases, no ads, no data collection.

## Open work, in order

1. The owner drives the TestFlight build on his iPhone (10 to 20 minutes: camera, steering, frame rate, heat, touch, notch, sound). The menu
   must show the build number of this report. If he finds a blocker, the submission can be taken back and the build replaced.
2. Apple's answer. The release after the approval stays manual: the game appears in the store only when the owner presses the button.
3. The checks that were not repeated on this code (TEST_RESULTS.md, "Not run on this code").
4. Owner checks: store name clearance, a native reader for Spanish and Catalan.
5. 1.0.1, in ChatGPT's order of 22:26, each with a measurable goal:
   - driving physics: weight transfer, drift, steering; no unwanted slide in 20 controlled manoeuvres from 60 to 200 km/h;
   - professional car models: body, glass, rims and interior of all 30 cars, checked from six camera angles (first the tail of the Tenryu R);
   - race tension: rival aggression, overtaking, nitro response; in 20 races no artificial stall and at least three real changes of place;
   - sound: engine, turbo, exhaust, gears, tyres; the sound follows the revs within 100 ms;
   - mobile graphics: at least 58 fps on average for 20 minutes on the target iPhone.
   Then police heat 2 to 5, roadblocks and special units.

## Reports

INDEX.md lists all documents and evidence folders.
