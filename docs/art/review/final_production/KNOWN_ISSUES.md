# Known issues: final production candidate (2026-12-14)

Candidate code: b7ab853bc. P0 blocks the release, P1 must be fixed before a public release, P2 can ship documented. The
reviewers' own lists are in `redteam/`.

## Open gates (why there is no App Store release yet)

| # | Gate | State |
|---|---|---|
| G1 | **Physical iPhone test** | **NOT RUN** by the team, no device was available to it. The owner looked at a TestFlight build on his phone at about 22:57 (build unknown) and named the driver camera as the worst fault; it was rebuilt after that and nobody has seen the new one on a phone. No iPhone frame rate, memory, battery, heat, touch or safe-area result exists. Every number in this pack comes from the development PC. |
| G2 | **Quality target 90 of 100** | **NOT MET.** Scores and their scope are in RED_TEAM_REPORT.md. |
| G3 | TestFlight and App Review | Submitted on 15 December 2026, 00:26 TRT, with build 54, on the owner's order of 23:45 ("push what you have done, send it to TestFlight and from there to the review"). State at 00:27: "Waiting for Review"; Apple names up to 48 hours. The public release stays manual. ChatGPT advised at 00:00 to wait for a test on a real iPhone first; the owner's order came first, and the submission can be taken back at any time. |
| G4 | App name clearance ("Street Empire") | Not done. No trademark search was made by a lawyer or a registry service. |
| G5 | Spanish and Catalan texts (store and game) | Machine written, not read by a native speaker. |
| G6 | Long local suites on this exact code | Not repeated on the last code: the long drive (last on 5be37f7d8), 20 race loads (last on 60473fdeb), 60 windowed races (last on earlier code of the day). |

## The owner's iPhone play of build 54 (15 December 2026, about 02:50 TRT)

| Complaint | State on production/quality-2026-12-15 |
|---|---|
| Stutter in races | Most likely shader compiles on the phone: the export was headless, so nothing was baked. TestFlight build 61 (bf8aa9edd, 15 December 2026) is the first with baked shaders (66 Metal shader files in its export log); the baker does not cover every pipeline. The city build of a race no longer blocks one frame for 1.7 to 3.5 s (0.19 to 0.42 s since 1b002f150, desktop), but other parts of the load still hold single frames of 0.4 to 2.9 s on the desktop. Not measured on the phone. |
| Crashes, no crash log | Not reproduced, no device log. Likeliest cause: Godot issue 125817 (4.7.2), a deadlock when a mesh loads on a cold shader cache and the queued pipeline tasks fill every pool worker; iOS then ends the frozen app (watchdog 0x8BADF00D). The same deadlock stopped the shader-baking iOS export on the 3-vCPU CI runner (own stack samples, run 59). Builds up to 54 had no baked shaders, so every first load was cold. Since bf8aa9edd the export bakes (66 files, run 60) and the phone's pool has 16 workers instead of 6; on a device: NOT RUN. Also suspected: memory (iOS ends an app that grows too big without a crash report). Leaving a race now releases the track caches, once the race scene is freed (36f2b2458; released earlier, the renderer met freed materials: an engine error in CI). 14 races in a row on the 7 tracks (desktop): texture memory in the menu stays at 594 MB from the second race on, no growth; the first race leaves about 420 MB resident for good: about 7 MB of it are file textures, the rest the renderer's own atlases and buffers (desktop sizes; the phone's reflection atlas is a quarter of the desktop one). The flight log records abnormal ends on the phone. |
| Slow menus | Screen changes 140 to 400 ms on the desktop (were up to 1.5 s). |
| Long start | The main menu shows its interface before the 3D stage (268 ms to ready on the desktop, was 1397); on the phone the baked shaders should matter most. Not measured on the phone. |
| Too fast, tiring, sides unreadable | Calm camera (28011183d): narrower lens, no shake, no blur. |

The owner's own report from the phone (Settings > Graphics > DEVICE REPORT > COPY) is the only evidence that can close these rows.

## Gameplay

- **Braking is not needed (P1 of the weighing, open).** A test driver that never brakes is about 3 seconds a lap faster than one that does, and a car
  nobody steers can probably still win the first race. Walls and hard turns cost more speed since b804ad1aa, not enough to change that.
- **Rivals do not fight (P1 of the weighing, open).** They close up behind a leading player and ease off when far ahead, but they neither defend
  nor plan a pass.
- **The police chase is a basic mode (P2, planned for 1.0.1).** It lasts longer since b804ad1aa (in one run on the Bosphorus the chase was on at 18 s
  and over at 26 s; before, about 8 s), then the rest of the event is a race. Heat levels 2 to 5, roadblocks and special units are not reachable in normal play and are not promised in the store text.
- **Early career balance (P2).** Erken kariyerde bazı trafikli etkinliklerde güvenli sürüş yapan ajan düşük yıldız
  alabiliyor; insan denge testi sınırlı. (In some early events with traffic the cautious test driver can get few stars; testing
  of the balance with people is limited.) In the first race the rivals are slower since b804ad1aa; in headless runs the newcomer came second.
- Traffic contact is frequent on the narrow part of the Bosphorus street (two lanes of oncoming traffic on 10 m of road).
- "All 30 cars can be raced" is proven for loading, specification and physics. Only a part of the fleet was driven in full races
  by the test driver.
- Every race in this pack was driven by the autopilot or by a test driver that presses the pads like a beginner. Nobody in the team has judged
  the touch controls, the difficulty or the feel on a phone.
- The new camera was checked on frames in the iPhone's shape and on film. The app is for the iPhone; on an iPad it runs in
  the iPhone's shape, and nobody has looked at it there.
- About 31 of the 73 events use the Bosphorus track. Weather and modes vary little.
- Driver view: cabins are simple up close, the display is the same in every car, and ten cars have no full
  cockpit: six classics show only the windscreen frame and the bonnet (Nightforge Belvane Mk I and Mk II, Arcturus Mk II, Vesper Mk I, Linnet Mk I,
  Tidewater Mk I), and four have no usable cabin, so the view looks over the bonnet (Aerovane Cassira and Vantaro, Ravenholt Windmere and
  Marlowe).

## Cars

- **Tenryu R: its tail looks broken from behind (P1 of the third review, open).** Two chrome tips stand away from their outlets and the plate is
  cut by the bumper edge. First car on the list for 1.0.1.
- **Two of 30 cars were rebuilt today: the starter Kagero and the Lumessa.** Vantaro has lumpy rims and an exaggerated shape;
  Aurelion has a small rear badge and a scar on the front fender. The other cars are planned for 1.0.1.
- Lumessa: its bumper ends in a square step in front of the rear arch, and from the front the windscreen frame is a hard straight
  edge. In full warm sun the Kagero's exhaust tips read ivory rather than steel.
- Rivals switch to a simpler model from 6 m on (Low preset: always). Some show dents or dashed seams there. Beyond 50 m (phones 20 m,
  Low 12 m) the simplest models follow: their number plate is a white patch, and on the Low preset they look crumpled.
- Traffic is one sedan shape; one car in three is a yellow cab. Beside the player a dark traffic car can be a black shape at night.
- Aurelion: the exhaust tips read as closed white cups from behind. The Tenryu R still shares much of the Kagero's outline.
- Glass and carbon roofs keep a small white dot from the camera light. Red paint still turns lighter and a little pink on faces
  that mirror the sky by day.
- Saved games keep the rim colour they were saved with.
- Above about 227 km/h a wheel turns more than half a turn per physics tick, so on a display faster than 60 Hz the in-between
  frames can show it turning backwards.

## City and light

- The houses on the hill at the end of the bridge and on the far shore are simple boxes with roofs; they hold at 300 m, not nearer.
- People are eleven photographed (AI-generated) persons in different clothes, so a face can come back. Nobody sits at the Yildirim
  cafe tables.
- Some Taksim shops have an empty board: a repeated shop name was removed there.
- Wet road reflections can break into bars at speed, because the mirror
  picture is one frame old on every second frame.
- The border between the near and the far shadow range can be seen on an empty road at sunset.
- In the narrow streets little of the golden sky is seen, so their sunset reads as early evening beside the Bosphorus.
- Four districts (Maslak, Yildirim, Taksim, Nisantasi) have a grey sky at sunset. By day the deepest shadows of Taksim, Dolapdere and Maslak
  are nearly black.
- Beside the road some end walls carry sign strips with dashes instead of letters, and some side walls far away are plain.
- At the start the tyre smoke lies over the car's own rear tyres.

## Garage, menus and HUD

- The floor mirror of the garage breaks into a dotted pattern on the upgrade screens.
- Turkish screens mix the decimal comma and the decimal point (12,1 and x1.50).
- The garage walls and shelves are plain up close. A pure black car keeps large black areas between its highlights.
- On the collection and purchase screens REAR 3/4 stays close to a side view: the free area there is too low for a real one.
- Once another paint or rim is chosen, the factory colour cannot be chosen again.
- Long Spanish and Catalan race names can end in an ellipsis in the career list.
- QUICK RACE starts a race without a choice of track; the free race with a choice is inside the career card.
- Time trials and drift sessions do not show the time or score that the next star needs.
- The nitro flame flickers in place while the game is paused (harmless).
- Thumb reach, notch and text size were checked in a desktop window of the phone's size only.

## Audio

- All long test runs used the silent audio driver. The mix was measured (pitch against the rev counter, levels, clipping, ducking), but
  nobody has listened to this candidate on a phone speaker or headphones. The engine's timbre is a hybrid of a recording and
  synthesis, and the levels of rivals, nitro and music changed once more in the last commit: the owner should listen to it first.
- Four engine families serve all cars, so many cars sound alike.

## Technical

- **Shutdown warning `7 RIDs of type "Texture" were leaked.`** Every windowed run on Windows ends with it. An empty Godot 4.7.2 Mobile
  project with one `ReflectionProbe` reproduces it (`probes/README.md`). The count does not grow with the number of races.
  Recorded as engine shutdown behaviour, not as a proven driver bug.
- **The warning reported at `photo_fronts.gd:357`: NOT REPRODUCED.** It appeared in none of the runs tried for it. The suspected line was
  replaced and has tests (`photo_fronts/ROOT_CAUSE.md`). Not claimed as a proven fix.
- Windows builds run without Godot's driver pipeline cache, because it grew by about 0.4 GiB per session and stayed in memory
  (MEMORY_REPORT.md). iOS never had this cache. A file left by an older build is not deleted.
- **iOS SDK.** Build 61 was made with the iOS 26.5 SDK; Apple's upload warned that from April 2027 uploads need the iOS 27 SDK, so the CI's Xcode has to move before then.
- The headless career bot prints "resources still in use at exit" notices: audio streams that still play when the process ends.
- With `--verbose`, each windowed run on this PC prints two Vulkan loader errors about Steam layer files that are registered on the PC
  but missing. PC configuration, not the game.
