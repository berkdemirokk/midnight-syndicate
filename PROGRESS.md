# Progress

## Session 2026-12-15, afternoon (local PC and GitHub CI): development only, the shop, builds 62 and 63

The owner's orders of the afternoon: complete everything, fix the App Store Connect rejection and upload the new version,
put prices in ("para kazanmalıyız"), and then "artık test hiç yapma sadece geliştir şuan". From that point no test suite,
probe, capture or GPU run was made here: every change below is **compiled and read by a second agent, not run or seen**.
CI runs by itself on a push. iPhone: **NOT RUN**.

Merged into production/quality-2026-12-15 (c49bda21d to 6a1aa1a68, 34 commits):
- Shop (4b4b25124): five one-time packs, pack cars in the garage at once, StoreKit plugin in every tag build.
- perf4 (6d9aba54e): exact grid lookup for track progress, car materials kept between races, guard, roadside and event
  dressing built in slices.
- camera2 (0e14556af): one lens at every speed, a readable rev display in the driver view, the view's name on a change.
- drive2 (6868224a5, aa509e95d): shallower and longer drift at speed, a nitro tap that burns the tank, body dive by weight,
  a 0.1 s tap at 200 km/h moves the car about 1.3 m (arithmetic).
- race2 (6d085311f): gaps in words, PASSED BY calls, a rear-attack sign, one visible mistake per rival.
- sound2 (9bab5339d, b3ae34857): city bed, passing engines, horns, launch and nitro roar, sirens with Doppler; the city's
  sound also in races without traffic.
- fx2 (c73072252, dacb6307e): denser drift smoke, sparks along the wall, braking marks, a slightly larger nitro flame.
- pursuit2 (6e5c0264d): police that keep pace, ram from heat 3 and bust, a wide roadblock with one open lane, a chase arrow
  and distance, civilians at 50-79 km/h on wide roads.
- uicareer (d95e86428, e096e41a8, fb3eea8f9): menus opened from memory, results that name the next car, a class rating,
  slower cash with a replay rate and district income, stronger upgrades, prices in order inside each class.
- 6a1aa1a68: a car standing at the wall drives off again (CI had measured 12 km/h after 2 s with the pad into the wall).

Second readers found five real breaks before the merges (perf4 guard delay, camera2 rev display, the roadblock's parked
car, a stale drift cash check, the free race's old pay rule); all repaired.

CI on c49bda21d (run 49522772126): 12 failing checks, all from the 240 km/h starter that directive #055 ordered, except the
wall crawl above, which was real. The checks now pin the ordered pace. CI on 6a1aa1a68: run 49528833188, started 11:24 UTC.

App Store Connect: five product drafts (names, EN/TR texts, review notes, 175 countries). Prices and the review screenshot
are missing; nothing was submitted. Apple's questions on build 54 have a new answer text for build 63
(docs/store/APP_REVIEW_REPLY_2026-12-15.md). TestFlight: ios-release-3 = run 62 (aa509e95d), ios-release-4 = run 63
(6a1aa1a68), both building at the time of writing.

Known and open: the first-launch look of the new effects, camera and police (nobody has seen a frame), phone memory with
menus held, the Titan's launch time after its new top speed, the orange ring seen in a nitro frame (cause not found),
civilian body shells, a menu-idle prebuild of the starter's meshes.

## Session 2026-12-15 (local PC, RTX 5060 Ti, and GitHub CI): the owner's first real iPhone play (branch production/quality-2026-12-15)

The owner played TestFlight 1.0 (54) on his iPhone 16 at about 02:50 TRT: stutter, crashes, slow menus, a long start, a
game that felt too fast and tired the eyes, the sides of the picture unreadable. App Store Connect showed no crash log.
ChatGPT's directive #048 put stability, smoothness and driving comfort before any other work. Build 54 stays in App
Review until the owner decides; nothing was sent for review in this session.

What really changed (all on production/quality-2026-12-15):
- 22d925b2b: the iOS export no longer runs `--headless`. Godot's shader baker does nothing in a headless export, so every
  build up to 54 shipped without precompiled shaders and the phone compiled each one itself, at the start, in the menus
  and in the middle of races. The workflow exports with the Metal driver (Vulkan as a second try) and stops when the
  pack holds no baked shader.
- 840863875: the three new road textures (manhole, manhole normal, gully) VRAM-compressed; CI had failed on 06332fe67.
- 28011183d: calm chase camera. Near and far lens 50 to 56 degrees at 16:9 (about 85 to 93 across the phone, was 58 to
  75, about 118), camera 7.5 to 6.9 m behind the car centre (was 6.2 to 4.7), no speed shake, no blur at all (the nitro
  edge blur was still on), lighter vignette, road streak at 35 %. Tests that pinned the old values were changed to the
  new decision, none removed.
- 3168ad53a: review fixes of the round-2 code (a knocked-down rival lost its catch-up grip; the pavement crowd's kerb
  test searches near its spot instead of the whole line).
- Lanes merged in 8ec521c7b, ab70330ee and 4ad5d331b:
  - flight log (2f39d7af3, 888623cfc): `user://flight_log.json` keeps the start time, screen changes, races (load time,
    fps, frames over 20 and 50 ms, shader compiles after GO, memory) and abnormal ends; Settings > Graphics > DEVICE
    REPORT > COPY puts the report on the clipboard. Shown only where the performance card is allowed (TestFlight and
    debug builds).
  - menus (6264efb77, d7ec0d8f7): fades 0.12 s, the interface first and the 3D stage after it, the main menu's
    showroom parked between visits, car scenes, textures and shaders held between screens and dropped when a race loads
    or the system warns about memory; the garage builds its room over three frames; the career list builds the rows of
    the other districts a few per frame.
  - race load and memory (c62824f3e, 17ba7f0e2): the loading picture shows from the first frame, the build gives frames
    back between its steps, a retry reuses the track scene (it read it from disk again, 8.2 s), and leaving a race
    releases the track's material, tree, car-material and traffic caches.

Measured, desktop only (RTX 5060 Ti, 2556x1179, phone profile); none of this is an iPhone number:
- Menus on the merged code: second visits 140 to 250 ms from the tap to a ready screen (before: 290 to 1100), the main
  menu's first start 268 ms (1397), the garage 235 to 394 ms (1100 to 1494), its longest frame 262 to 426 ms behind a veil.
- Race load, Taksim night: about 7.6 s to a ready race plus 1.6 to 2.3 s of warm-up, not shorter yet; the loading bar
  now moves. One frame of about 3.2 s remains: CityBuilder._ready (headless: road 141 ms, buildings 339, props 315,
  lights 168, roadside 79). That is the next target.
- Texture memory after leaving a race: 627 MB before, 504 MB now (main menu alone 151 MB); about 350 MB stay resident
  and are not explained yet.
- A Taksim race frame in the phone profile: 128 to 218 draw calls, 117k to 220k primitives, about 797 MB video memory.
- 14 races in a row, the 7 tracks twice, back to the main menu after each (devtools/scenarios/memory_loop.gd, phone shape):
  texture memory in the menu 151 MB at the start, 578 MB after the first race, 594 MB after the second and the same
  594 MB after each of the other 12; video memory flat at 810 MB; static memory 235 MB after the first race, 256 MB after
  the seventh, 260 MB after the fourteenth. No growth from race to race; the first race leaves about 440 MB behind for
  good (renderer atlases and caches kept at their high-water mark, not traced further). Load to the racing frame,
  warm-up included: 4.3 to 9.4 s.
- The main menu took its car scene from a threaded load and never collected it, so the loader kept every car the
  showroom had shown for the whole session; it now collects it (9111d635d, with the memory_loop scenario).

Later the same night:
- efc444a22 and 36f2b2458: the cache release after a race waits until the race scene is really freed (Router frees the
  old scene at the end of a later frame than the one it leaves in) and is skipped when the next scene is a race. Released
  earlier, the material library's materials had the track's nodes as their last owners, and the renderer met a freed
  material while it freed a node's instance: "material_get_instance_shader_parameters: Parameter "material" is null",
  which failed test_flow_e2e in CI on 4ad5d331b and 9111d635d. Reproduced headless on the way from a race to the garage;
  only MaterialLibrary's clear caused it (found by clearing the caches one at a time).
- 7613cbb83 and 19a078be9: the iOS export streams a sample of its log, prints a heartbeat every five minutes (log lines,
  the last line, CPU and memory of Godot and of Apple's shader compiler service) and the end of its log after a failure
  or timeout; the import is its own step and its cache is saved right after it; the job may run 355 minutes. Build runs:
  56 (22d925b2b) cancelled at its 120-minute limit with no record of the bake; 57 (ios-perf-3, 7613cbb83) reached 12 %
  of the pack 47 seconds into the export and then printed nothing for over half an hour; 58 (ios-perf-4, 19a078be9,
  all the fixes above) started at 02:25 UTC.
- What stays after the first race (GPU run, desktop, Taksim night, phone shape): of the imported files, the resource cache
  holds 28 in the start menu and 98 after the race; the textures among the new ones add up to about 7 MB (the Taksim
  crowd atlas 5.3 MB, the garland and the flag), the rest are sounds and a font. Texture memory went 151 -> 578 MB, so
  about 420 MB of it are textures that no file owns: the renderer's own (reflection atlas, shadow atlases, render
  buffers), allocated once and kept, which matches the flat 594 MB over 14 races. Not itemised further. The desktop
  runs use the desktop sizes: the reflection atlas is 256 px there and 128 px on a phone (project.godot), so the phone's
  share is smaller; measured on a phone: NOT RUN.
- App Store Connect: the age-rating answer "Alcohol, Tobacco, or Drug Use or References" set to None (the game has
  none, owner's word); the rating stays 13+ because of the realistic-violence answer, left as it was.
- The iOS export hang is Godot issue 125817 (4.7.2-stable, open): on a cold shader cache, a mesh whose later surface
  brings an uncompiled shader makes the loading thread wait for the shader-compile tasks while it holds
  SceneShaderForwardMobile::singleton_mutex, which every queued pipeline-compile task needs; once those tasks occupy all
  pool workers nothing runs again. Run 58 (ios-perf-4) sat at 0.0 % CPU from 14 % of the pack and was cancelled with 57.
  f7c2fe06c makes a stalled export take stack samples and stop after ten silent minutes; ios-check-11 (run 59, without
  the fix) then showed exactly the issue's stacks: the main thread in condition_variable::wait under the export, all
  three WorkerThreads in recursive_mutex::lock (3 vCPU runner), for both the Metal and the Vulkan export.
  bf8aa9edd: the editor ignores threading/worker_pool/max_threads, so the export runs through a small sysconf interposer
  (DYLD_INSERT_LIBRARIES) that reports 64 CPUs to Godot only. ios-check-12 (run 60): "WorkerThreadPool: 64 threads",
  the Metal export finished in 8.5 minutes with 66 baked shader files in the pack, archive and IPA built. The first
  build ever with baked shaders. The same deadlock is the likeliest cause of the owner's "crashes" on the iPhone 16 (six
  cores, so six workers, and no baked shaders up to build 54): the issue's reporter saw it on an iPhone 16 Pro when a 3D
  scene loaded, and iOS ends the frozen app with watchdog 0x8BADF00D. The crash logs could not be read (App Store Connect
  asked for a new sign-in). In the game (same commit) the iOS pool has 16 workers instead of one per core, with the
  low-priority share cut to 0.0625 so resource loading still uses one thread, as before. ios-perf-5 (run 61, bf8aa9edd)
  builds the TestFlight copy with the device-report card.

Tests: CI on 28011183d green (all jobs). Local targeted runs 0 failed, except test_flow_e2e, which fails locally on
every commit of the day, including those CI passes. Cause, measured: the test waits for the race a fixed number of
physics frames (1200); headless on this PC 1200 frames take about 15 ms of real time, while the background load of the
Bosphorus track takes over 100 ms, so the wait ends first (a separate script that waits longer reaches the race after
about 2,100 frames). On the CI machine the frames are slower and the wait is long enough. The game waits in real time,
so this is not a hang on a device; the test was left as it is.

Not run: any measurement on an iPhone (NOT RUN), including whether build 61 still freezes or stutters; a spread race
build on a display after the merge.

Quality rounds after the night (owner's order: keep working until the independent score reaches 85, commit every finished
piece):
- Round-4 score of ac12913c3 (docs/art/review/final_production/redteam/round4_ac12913c3.md, 0626273ea; reviewer then
  verifier, out of 100): cars 72/70, garage 77/72, ui 72/68, city 74/73, lighting 73/72, camera 66/65; average 72.3/70.0
  (round 3: 66.7/64.2). The +0 reward after the first race was the capture's tutorial flag, not the game (5d942517e: the
  scenario now records the win in a throwaway profile).
- ChatGPT's DIRECTIVE #052 recorded (513693874): driver view, garage and race-UI acceptance, targets of 85 to 88 per area,
  a visual change that costs performance does not merge.
- Merged into production/quality-2026-12-15, each lane with an independent reviewer who accepted it:
  - 75be24a9d driver view round 1 (darker cabin, more road, a lit dash display, no flyby at the start);
  - 6f4d272b8 light round 2 (warm Maslak and Dolapdere sunset skies, night road streaks with a fixed phase, a Bosphorus
    headlight pool, lighter Taksim day shadows, softer smoke); 08c3253b9 keeps the second read per streak tap to the
    Quality preset, because the iPhone 16 runs Balanced and the extra cost was never measured on a phone;
  - 82d6b4bff cars round 2 (Aurelion tail and pipes, Kagero intakes and diffuser, Tenryu R mesh grille, varied rivals in
    the district captures);
  - 4591f4329 garage (smooth floor mirror, a front fill on the opening view, Turkish decimal comma in police runs and gaps);
  - 7b32c9a8d city (Galata shutters, Maslak day interiors, Taksim jamb stripes, one parasol glow for every terrace);
  - 8b7c76aa7 load (Taksim crowd, Nisantasi kit and roadside helpers built over frames, track and car files on worker
    threads). Longest single frame of a race load, desktop: Taksim at night 2.2-2.3 s to 0.28-0.33 s; still over 500 ms
    on five tracks (Ortakoy 2.4-2.9 s in PhotoFronts.setup, Galata 1.1-1.3 s, Yildirim and Maslak 0.7-0.9 s, Dolapdere
    0.65-1.0 s). Not measured on a phone.
- Tests: targeted headless runs after the merges, 207 tests and 121 tests, 0 failed; asset validate 1785 records, 0
  failing. CI on 8b7c76aa7 started.
- Round 5 started on 8b7c76aa7 in six lanes with a reviewer each (load hitches, race UI, garage, cars, city, light), and the
  driver view's second round against #052 A.

Not run: any iPhone measurement or play (NOT RUN); the owner's device report from build 61 has not arrived.

## Session 2026-12-14 (local PC, RTX 5060 Ti, and GitHub CI): final production candidate (branch production/final-2026-12-14, Issue #33)

Owner's order: finish today, together with ChatGPT as creative and technical director (directives #024 to #047, recorded
in `.ai-coordination/CHATGPT_DIRECTIVES.md`). Graphics frozen at 13:40, defect fixes of directive #038 frozen at 15:31.
Candidate of 16:00 = 8decac7bb (game files as 3d73a46b1). **Candidate code of the evening = b7ab853bc.**

What really changed since de0cae954 (commit SHAs):
- Pursuit stalls (bdfa8a4e3, 0b6c64885, de6694d30): the AI keeps a lane target between two-way traffic on the narrow
  Bosphorus street, police cars leave the road after the chase, a chase that ends by losing the police reads ESCAPED.
- `photo_fronts.gd:357` (f23965767): hidden instances are compacted instead of scaled to zero; the warning itself was
  never reproduced.
- Memory on Windows (15a390d9f): Godot's driver pipeline cache is off there; 20-load suite 4.2-4.6 GiB -> about 2 GiB.
- Cars: Aurelion front end (a4624e68c) and exhaust tips (2562debe8), Kagero side silhouette (f4cba1dd1), Lumessa body
  (f5d5093d4 and three fixes 9e4d7c63d..77820e7a7), satin rims (477c6c1ad, 1eff2278f), Aurelion carbon (0aa77c9c6), race
  paint by day and night (b1817f2e5, 867a77313), garage light and dark paint floor (477c6c1ad, 33b5b4f42), all 30
  thumbnails (3dcecd0d6, 60473fdeb).
- City: Bosphorus and Ortakoy by day, sunset and night, also on Low (3adb6b157, 39ed77cc5, 6d71503fa, 7faacf2ab), head
  lamp glare (b452bc175).
- Release content: release builds list Istanbul only, 73 events (785a96747); 15 event briefs (d68b13d5e); store texts in four
  languages follow the build (f0c5de8d3, b01c007d6); credits and export audit (9bac0b295).
- UI: pursuit HUD goal line and police run card (63152e386, 6a71fa247), Catalan garage texts, text-fit tests per screen.
- Defects found by the independent red team on 60473fdeb and fixed under directive #038: tyres keep their size at speed, upright
  tail emblem, no pale box (0bdbe55d8, e1c6189c0); cars cast a sun shadow in races, no burned roof spot (800f55386); the chase HUD
  leaves the screen (0e380e04a); trees, bollards, people, tram masts and the gateway arch stand behind the real kerb
  (bf4e06185, d9e1ccc20); Maslak glass towers (a9f0fc4fc); nitro and lamp effects (6d991fad9); night road of Maslak and Dolapdere,
  grey day asphalt (c3cc57190); starter car splitter and wheel wells (d7d3a6d47); title face, minimap arrow, solo HUD, PLAY
  (5667e8105); real 3/4 garage views and the right upgrade preview (3d73a46b1).

Evening sprint (16:08 to midnight, directives #040 to #047). The owner judged the 16:00 candidate (8decac7bb) "still bad", asked for
fewer tests and for ChatGPT's list of what is missing compared with other games. What changed after 8decac7bb:
- **Starter car:** the Kagero is a new wide coupe with its own bumpers, plate pocket, lamps, diffuser, tyres and glass (eb506d0d8,
  453c36d44), red from the factory (8305d943e), with a low dark diffuser and two steel pipes after ChatGPT's second look (2eea62abd).
- **First rival:** the Lumessa has a real tail, window frames, shut lines, swept lamps and tyres with tread (02845ac70).
- **Speed:** lens, camera height, road streaks, dust and grit follow the real km/h (5a93b588d, fde8ee3cc); stone streets keep their
  stones (c16490d9f).
- **Nitro and lamps:** two short soft jets, deep red tail lamps that keep their shape (8d7748859, c16490d9f).
- **Number plates:** 20 of 33 cars wore a blank plate from six metres on; every rival shows its number now (5be37f7d8).
- **City:** one natural evening light in the seven districts, night stone in Galata and Taksim, photo people, yellow cabs, shop names that
  do not repeat, row houses behind the lane ends, no facade pipes in the air (7cfbfc9f8, 676ffcadd, 34544f645, 0adb31329, 80ac2ea98);
  plane trees keep 3.2 m clear of the hanging shop signs (ff9bc5ac3).
- **Paint:** red stays red beside sunlit stone, white keeps its shape in the sun (80ac2ea98, a3645fc61, 07e9e46e4).
- **Garage, menus, HUD:** calm dark garage with a mirroring floor, drawn touch buttons, nitro bar, career cards and locks that can be
  read, lists that follow a finger, a question before RESTART and QUIT (54acb7ac0, 47ad30c3f, 725a1d748, 7144ed4d3, ea12eec97).
- **First minutes, from the film:** one loading screen with one bar from the menu to the grid (bf5f8400b), the drift hint waits until the
  car rolls (07d2c7082), standings readable over the moving street (38da63067), the player reads "You" on the board (a96d71c02), the race gauges wait for GO
  (119eacfd2).
- **Faults of the independent review fixed** (e01456d46): pause button after the first pause, frozen garage after a far tap, wrong event
  in lock texts, quiet music after RESTART, a rival in the player's colour, burned police light bar.
- Two faults of the review of the evening's last code fixed (c6d34d831).
- The touch help of the first launch described the layout of November in all four languages; it names the pads where they are now (744c6700c).
- New pictures of the districts and of the cars in the menus (74f612d31, eb672fc9f, 34bfec0c0, 081006247).
- **After the owner's message of 21:47 ("the camera angles still have serious problems", "send it to TestFlight"):** new camera in all four
  views: the whole car in the frame, a steady horizon, bonnet and bumper view on each car's own body (5f7d15014, 3d92955ea); the countdown
  shot keeps the car clear of the touch buttons (f21b33e90); with no pad held the car turns parallel to the road again (5f7d15014); half the
  light behind the car under nitro, no speed streaks below 100 km/h (3d92955ea).
- **After the owner's messages of 22:57 to 23:45 ("looked at it on the phone, serious problems", "the driver camera is terrible", "far behind other
  games", "have the others solved too"):** driver view from the seat (88bafc9a8), in 20 cars with the upper half of a turning wheel and a live
  speed, gear and rev display, with an open road (b804ad1aa, b7ab853bc). A weighing of the whole game against other racers gave about 48; its
  heaviest points were worked on in b804ad1aa: hard turns and walls cost speed, drifts pay, rivals close up on a leader, bosses ease off, longer
  police chases, early events on three streets instead of one, call-outs for overtaking, near misses and the last lap, calmer mix, resolution
  that follows the load on phones, no black streets, no rails in the air. Not scored again, not driven on a phone.
- Third independent review (5be37f7d8): 66.7 / 64.2. Fixed from it: rails and lane lines flat in the road, white rivals at night, road studs,
  version line in the menu (13e106e76).
- **App Store Connect:** store page complete in English and Turkish (texts, seven screenshots each with the new camera, privacy, age rating 13+,
  free, 173 countries, review note), release manual. TestFlight build **54** (b7ab853bc) is the version 1.0 in App Review: submitted 15 December 2026, 00:26 TRT, on the owner's order of 23:45, state "Waiting for Review" at 00:27.
  On 15 December the marketing URL was entered in both languages (the owner asked for it at 00:29), the price was read again on the page (0.00),
  and a header picture and a search results picture for the store wait in the Asset Library; Apple takes them after the first version is approved. A real start page for the
  marketing URL is ready on the local branch `pages-marketing-2026-12-15` (fca2243df) and waits for the owner's word.

Test evidence (details in docs/art/review/final_production/):
- b7ab853bc: ci passed (49390755395), career-bot passed (49390966235), Windows passed (49390972227), iOS passed (49390755243).
- Driver view, camera framing, car specs and detail levels on b7ab853bc: 51 tests, 0 failed. Races, pursuit, handling, HUD, economy, onboarding,
  districts on the working copy of b804ad1aa: about 300 targeted tests, 0 failed at the end.
- Exported Windows package: **passed** on b7ab853bc, on the program of run 49390972227 (2489 resources open, 73 events, 21 of 21 races start, 0 faults).
- 5be37f7d8 (old camera): eight races in a row, 8.3 minutes, 60 fps, worst p99 17.51 ms, peak 3776 MiB, off-screen window.
- Physical iPhone: NOT RUN by the team. Not repeated on the final code: the long drive, 20 loads, 60 windowed and 16 mixed races.


Not done: physical iPhone test **NOT RUN**; quality target 90 not met (about 48 for the whole
game in the last weighing). Next: see FINAL_RELEASE_REPORT.md, "Open work, in order".

## Session 2026-12-12 (local PC + GitHub CI): directive #016 final RC integration (branch visual/aaa-overhaul, local int-tmp)

What really changed (integration SHA 2501869e):
- CI root cause (653aa19b): the test runner inherited the player's settings.cfg (language tr), so CI (English) and local runs disagreed. The runner now resets the persisted settings in memory and never writes the player file. Also a wide-lens fallback and garage root pitch +2 deg.
- Save failure is reported (d7487498 + 6c37545e): a save_failed signal and a throttled TR/EN/ES/CA notice; the last good save is kept, and the next commit retries.
- Purchase flow test (cb8f92dd). Garage bay and columns out of the preset views (5e7cba18).
- UI: BUY and upgrade rows fit at 1334x750 (426c507a). An audit of 11 screens x 4 sizes x 4 languages fixed 122 violations (9f3bc920).
- Memory (2501869e): MaterialLibrary, Greenery and RailPanels caches are released when a different track is built. The first attempt (exit-time clear, 407e987e) broke the time-of-day restore and was replaced.
- Licence rule: credited OFL-1.1 fonts allowed (owner decision 2026-12-12, 8da36709).
- Evidence pack docs/art/review/final_rc/ (6ff53938, e0618fcb + reports): 8 tracks day+night, 16/16 races, 0 errors.

Test evidence:
- Local 4 shards on 2501869e: 354/394/348/313 = 1409 tests, 0 failed.
- CI 49014323096: asset-validation, city-matrix and shard 0 pass; shard 3 fails 1 test (test_garage_view_clear, 18 poses, CI only).
- build-ios 49014358776 success (no upload).

Not done: rc/v1.0-final (CI not green); TestFlight upload of this RC (needs owner yes); real iPhone test NOT RUN. Owner feedback 2026-12-12: the visuals lag behind a bridge/highway golden-hour reference video; next focus is the visual vista after the RC.

## Session 2026-12-11 (local PC, RTX 5060 Ti): Godot final production and quality rescue (branch production/visual-reconstruction, draft PR #31)

What really changed (commit SHAs on integration/r4-28-29 = production/visual-reconstruction):
- Hero cars: Kagero and Lumessa get their own bodies built from parameters (8904a360), Aurelion its own reshape
  (0a3a3b76); round 2 (13946827): Aurelion back above the wave-12 floors (LOD0 89,098 >= 82,000, wheel rig 29,552 >=
  29,000, floors unchanged) with mirror pods, paint noise p99 7.8 (gate 9); Kagero 23 in rims, deep intake, finer carbon;
  Lumessa 1.187 m high (was 1.358). Same-colour, lamps-off studio comparison (hero_compare capture): three different
  silhouettes. Kagero and Lumessa are NOT at sheet parity (independent review: still toy-like) -> B39.
- Car pipeline: rebuild_vehicles.py backs up and restores on any failure, 1800 s per Blender step (0ebfb9e2). Two
  Kagero rebuilds give the same counts but not byte-identical GLBs (Blender vertex-set order).
- Daylight, 7 districts (c06c31b2): neutral shaded asphalt (wet_asphalt light() port, day-only sun_neutral and bounce),
  matte Taksim setts by day, Yildirim road no longer inside the vista hill, traffic sedan plate "34 FY 8127". Judged on
  7 day reels before/after on the GPU. Still open: Dolapdere brown patch in one frame, pink roof reflection on Nisantasi.
- Rival AI: lanes inside the real road span with a 4 m cache that takes the tightest of 3 samples (7934f1a2, 0ebfb9e2);
  squeeze yield; a pass still brakes for traffic and the tram (73d20b30). Bogaz edge ride 14.9 s -> 3.2 s, same seed.
  Taksim reverse: tram obstacle flips with the track (79ea4b65): career bot P1, stuck 0, teleports 0.
- Brake lamps 6.0, race paint mirror emission capped at 1.2 (d9f4812b, d484e97a). Night GPU re-check still owed.
- Warm-up: covers LOD crossfade, skinned wheels, traffic, skids, spray (0ebfb9e2); the canvas ghost kept a freed
  QuadMesh RID and logged 'mesh is null' every warm-up frame (222 per Bogaz) -> fixed; the Bogaz tram-rail MultiMeshes
  were drawn into the High planar mirror they sample ('same texture in framebuffer attachment and a uniform', 33) ->
  road layer now covers MultiMeshInstance3D (d3ba68ff). GPU A/B on race_bogaz: both 0 after.
- Golden path (evidence/benchmark/run_benchmark.py desktop, now --camview=near): 92.1 s with game audio, menu ->
  garage -> Kagero -> Ortakoy -> GO -> nitro -> drift (58) -> P3 to P1 -> finish 54.0 s -> results; 0 errors during the
  run. Desktop RTX 5060 Ti, High, 1920x1061, 30 fps movie. NOT an iPhone recording.
- Difficulty: two A/Bs failed their gate; defaults kept for 1.0 (d3e1f047) -> B42.
- iOS: local headless export of 13946827 succeeded (docs/release/IOS_PERF_CANDIDATE_LOCAL_2026-12-11.md): bundle ID
  unchanged, build_info stamped, pck 1.06 GB (B40). Device test NOT RUN. Upload/TestFlight NOT DONE (needs the owner).
- Tooling: GPU runner waits for windowed Godot only; headless jobs take the CPU lock; stale-lock janitor; career bot
  stall dump (736e0f5b); probe quits 1 on an unknown key (49fa6966); camera tests independent of the saved view (78c585db).

Tests: local full suite at 619cedcf 1364 tests, 4 failed (2 Aurelion floors -> fixed in 13946827, 2 camera tests ->
fixed in 78c585db). Local career bot at 619cedcf: 85/85 events, 0 engine errors, stuck 5, teleports 1 (B41).
CI on 619cedcf: only the 2 Aurelion floors failed. CI on the final commit: see PR #31 (not reported here before it ran).

Not done (and why): Kagero/Lumessa sheet parity (B39); night GPU check of the brake lamps; quiet cold/repeat shader
soak re-measure; premium garage pass; Taksim tram visibility; iPhone run (B1, B2). Independent score stays 73/100: no
new scoring run.

## Session 2026-12-10/11 (local PC, RTX 5060 Ti): visual reconstruction rounds 1-3 on the six other districts, UI and garage (branch production/visual-reconstruction, draft PR #31)

What really changed (every change judged on real GPU frames at the same camera, before against after, through the
serial runner; review sheets in docs/art/review/districts_round1/, districts_round2/, districts_round3/):
- District round 1 (ec376d9f, 21a57cdb, 0d2b3ecc, 7ba48e74, 5c630b0e, cd5df56f, 2898ea3b, 04d3ae57): Maslak glass towers,
  Galata spire, facade rows and no pink road, Yildirim apartment rows, Dolapdere lit bays, Taksim infills, Nisantasi facades.
- UI round 1 (25e89010, da1040ba, 6b67bc6a): results hero column, HUD nitro bar, scrolling career with a NEXT tag,
  START HERE chip, catalogue dominations fixed (garage_stats uses the traction-control cap of the geared starter).
- District round 2 (8311dace, aee855d5, 2537c3a4, 29f29334, 71b84f3d, ff485162, dbb0c239): Maslak gantry, Galata concept
  tower with fewer High draws, Yildirim vista, Dolapdere orange fix, Taksim warm signs, Nisantasi awnings.
- Independent score 99a6bbd9: 73/100 (was 67), evidence/final_premium/QUALITY_SCORECARD_2026-12-11.md. The round 1 and 2
  READMEs were corrected to 60-frame averages (the single-frame COUNTS line understated High night).
- Round 3 (2c31e2ab, a8324aa3, 5ccc39df, de4d5c8c, 3d026126, 725310da): navy moon skies on Galata, Yildirim and Nisantasi;
  wet Low film on Nisantasi and Maslak; Maslak row_02 frontage and crisp crowns; Dolapdere workshop board and navy sky;
  Ortakoy day water, hill groves and an open mosque quay; city map reward line, no QUIT on phones, TR %N; garage stat
  bars on real performance and a cleaned-up wall sign.

Perf (desktop, NOT iPhone; 60-frame sidecar averages, render scale 0.67, phone_profile false): every Low frame of the seven
districts is inside 250 draws / 230,000 prims (highest: Dolapdere night Low 208 draws). High night is 241-405 draws;
which counter is the High budget is still B23.

Tests: the suite runs in GitHub CI on push (owner rule); the local PC is for GPU work only. Round 3 test edits:
test_road_tone, test_time_of_day, test_maslak_dress, test_istanbul_dolapdere, test_ui_main_menu, test_hud_percent_lang,
test_loading_screen, test_ui_district_map, test_ui_garage_preview. CI result on the round 3 head: see PR #31.

Not done (and why): iPhone run (B2, needs the owner's device and a TestFlight build); merge of PR #28 (districts art) and
PR #29 (cars and landmarks) needs the owner's yes; the play test of the duel bosses (B20) needs the owner; the bigger HUD
position chip (HUD at 15 of 16 draws); Taksim tram. Score target 90 not met: 73 independent.

## Session 2026-12-10 (cloud, no GPU): visual reconstruction, Ortakoy sea side first (branch production/visual-reconstruction, base main 2aaee500)

What really changed:
- Bogaz/Ortakoy: the sea-side sponsor-board row (EventDressing) now stops outside the start/finish zone
  (`open_side = -1`, 90 m before and 70 m after the line). That row stood exactly on the far-shore water line in the chase
  view and hid the Bosphorus (gap audit 2026-12-09 #8). Land side unchanged (435 barriers); the grid keeps 20 sea-side
  barriers. Files: `game/world/event_dressing/event_dressing.gd`, `game/race/race_scene.gd`, test in
  `game/tests/test_event_dressing.gd` (`test_open_sea_side_keeps_only_the_grid_barriers`).
- BLOCKERS B37 (7-district reference ZIP not available) and B38 (no GPU, no reachable owner PC).

Look evidence (CPU only, NOT GPU evidence): `--capture=tod_tracks --only=bogaz:<tod> --preset=low` at 960x540 on
llvmpipe; sidecar render block: adapter "llvmpipe (LLVM 20.1.2, 256 bits)", adapter_type cpu, gallivm_perf nopt,
lighting_valid true, preset low, phone_profile false, msaa_3d 0. Before/after day and night, same scenario and car;
the autopilot position differs by about 0.3 s between runs. After: the quay wall, iron railing, promenade lamps and the
water with shore-light reflections read on the left, where before there was a strip of boards. The frames are not
committed (repo rule since 82968c18); they were only looked at in the session.
Open look notes from the same frames: the left bridge tower reads as a flat grey slab by day; a `WindStreaks` particle
shows as a long white diagonal across the night sky in a 1 fps CPU still (check on a GPU at 60 fps before touching it);
the wet road still smears into blob reflections on Low.

Not done (and why): GPU frames, perf numbers, iPhone run, 90 s video, the 7-district pass, car catalogue, garage/menu
and game-feel items of the 2026-12-10 directive. No GPU in the cloud container and no owner PC reachable (B38); the
reference ZIP is missing (B37). The tools REA, Replica, Superpowers, Mobile Gamedev and RenderDoc are not installed in
this session and were not used.

Tests: full suite at the start, 1314 tests, 0 failed (headless, cloud container); `test_event_dressing` 9/0 and
`test_crowd` 4/0 after the change.
## Session 2026-12-10 (cloud lane, no local GPU): scorecard gap 2, district art (branch cloud/districts-art, draft PR berkdemirokk/midnight-syndicate#28 into integration/merge-all-2026-12-08)
- Base integration/merge-all-2026-12-08 82968c18. Frames: GitHub visual-preview (lavapipe, desktop Low, night, 960x540, GALLIVM_PERF=nopt, every sidecar "lighting_valid": true, "phone_profile": false). Look previews, not GPU or iPhone evidence. Before: run 48585372045; after: runs 48609920076 (Taksim, Yildirim) and 48617290072 (Yildirim cesme fix). Sheets in the shared side-session notes folder (districts-art/).
- Finding: the scorecard (2026-12-08 10:06, head 4d817198) judged frames from before lane C/D. On 82968c18 the Low night frames already show the tram with lit board, headlamp and windows, rails and wet setts, flags, three stone tones, garlands (Taksim); curved cumba consoles instead of the stacked-box "stair-step" blocks (cb193b46), walls and kerb wall following the grade (Dolapdere, new dolapdere_gate frames on the 6-8 % climb and descent); the wide hill street with curves, terraces and mosque vista (Yildirim).
- Taksim (taksim_tram.gd): enamel red brighter with a faint night self-light, interior glow 1.6 -> 2.6, LOD1 window glow 1.4 -> 2.2. The Low night frames read the body maroon-black before; red now holds (tram_rear/tram_face shots, new in taksim_gate). Primitives and draws identical before/after.
- Dolapdere: no code change; the stair-step blocks are gone on the base. New capture scenario devtools/scenarios/dolapdere_gate.gd (grid + 7 fixed cameras).
- Yildirim: laundry (yildirim_street_life.gd) every 26 m instead of 55, 6.5-10.5 m up, 45 % of spans with a second line a storey higher, Low range 90 -> 140 m from the chunk centre, cloth glows with window light after dark (0.3 night, 0.12 sunset). Before, one line was in view at night; after, lines criss-cross the street in street/grid/balkan views. The cesme stood buried inside the bufe kiosk (the kiosk has no collider, so the clearance check missed it); it now keeps 4 m off it and its stone is floodlit. New cesme / cesme_road shots in yildirim_gate.
- Budgets (lavapipe desktop Low, not iPhone): Taksim peak 123,113 prims / 188 draws (unchanged). Dolapdere peak 111,377 / 210 (unchanged). Yildirim peak 206,148 / 218 (before 203,660 / 219), every shot within +0.1k to +2.5k prims of before (run 48651553419). The 234k first reported was a capture-timing artefact: the two new cesme shots ran before the gameplay frame while the race kept going, so it was taken 10 s later with a rival beside the player. The cesme shots now go after the gameplay frame (lap clock 01:44.98 before and after). After lead review the Low laundry is also lighter: 100 m range, no stacked second line (High unchanged). The car-beside state itself (~234k at 01:55) exists on the base too and was never measured by the before set: a worst case for the GPU phone-profile pass.
- Workflow: visual-preview.yml sets GALLIVM_PERF=nopt. A second dispatch cancels a running preview (concurrency): put every job in one preview.json. tod_tracks dolapdere on lavapipe hit the 120-min job cap.
- CI: green on the PR head (logic shards 0-3, city matrix, asset validation, Windows export).
- Left: GPU frames on the phone profile; the Low car-beside budget on Yildirim; concept details not attempted (Belle Epoque ornament relief on Taksim, cats).
## Session 2026-12-10/11 (local, no Godot or Blender renders on this PC): cars and landmarks, scorecard gaps 3 and 6 (branch cloud/cars-landmarks, draft PR berkdemirokk/midnight-syndicate#29, base integration/merge-all-2026-12-08)
- Cars 30 of 30 in CARS_FIXED (6d92c422): noctra_volta, noctra_sovereign, noctra_titan paint re-smoothed on the shipped LOD0 with the new
  assets_src/pipeline/repaint_lod0.py (the vinish sources are not on this machine); Blender noise p99 21.5/19.9/20.0 -> 8.2/6.3/7.4. CI green.
- Strike headlamps (a94f9747): assets_src/vehicles/redesign_firestorm/add_projectors.py adds one projector per side under the light blade
  (M_Trim housing, M_LightFront core, M_Glass dome) on the shipped LOD0; the parts join existing nodes and materials, LOD0 surfaces stay 23,
  nodes 18, +384 triangles. Seen on lavapipe studio frames (run 48641287327, strike_studio_low nose_closeup / front34).
- Strike intake and mirror: the rework from 979401b2 / db18b8b1 checked on frames (run 48584788288 strike_studio_low): rounded body-colour
  mirror shell, dark scoop intake, no gap.
- Garage on the phone (Low) profile: run 48584788288 garage_strike_low, 4 shots, preset low, phone_profile true, lighting_valid true,
  draws 168-195, prims 72-88k (Low budget 250 / 230k).
- Night rain (c7d1e6c9): car_night_rain holds the car (lavapipe reached GO before the close views) and adds rain_rear34_brake; tail bar and
  brake step read, glow stays thin on Low. REAR_REST / REAR_BRAKE not retuned from a CPU frame (4.0 bloomed into a blob, gap audit row 17).
- Landmarks: near mosque by day already carries modelled relief (arched windows, courses, crenellation; run 48641287327
  bogaz_mosque_day_low_light, draws 111 prims 114k in the landmarks-only scene). Bridge by day was plain: 25cd3472 adds a pale box-girder
  fascia with a shadow line and a rib every 12 m, and a key light on the kit towers by day (night unchanged, no new draws, about +1k tris).
- Preview tooling: visual-preview.yml gets GALLIVM_PERF=nopt, a kept render.log, per-job tries / try_minutes / godot_args and a 50 min job
  cap; bogaz_landmarks skips the race warm-up (eacc7814, it walks the whole route, hours on lavapipe, and the paused tree held the capture
  timeout); new bogaz_landmarks_light scenario (track, far shore, mosque, no race). The full race scene on Bogaz still stalls on lavapipe
  shader compiles after bld_ahsap_row_c.glb (verbose log, run 48641287327 bogaz_race_diag). The light scenario passed once (run
  48641287327) and then stalled on every try in runs 48651004438, 48659538425, 48667094411, 48674533899 (track without its kit
  buildings: stalls on another SceneForwardMobileShaderRD variant) and 48681125457 (LP_NUM_THREADS=0). BLOCKED: the 25cd3472 bridge day
  relief is built in CI (test_far_scenery green) but not yet seen on a frame; it needs a GPU capture:
  godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=bogaz_landmarks --tods=day --views=bridge,mosque --preset=low --phone-profile
- Commits: 6d92c422, c7d1e6c9, eacc7814, a94f9747, b5343c5b, 25cd3472, 0c666d2d and the preview-tooling commits after it. CI green on
  25cd3472 and 0c666d2d.
## Session 2026-12-10 (cloud, no GPU): near-car speed references (branch claude/project-thread-dkgepx, commit f36aa7be, local only: not pushed, the owner decides on push/PR because a push starts CI)
- New game/world/roadside/roadside_near.gd + roadside_paint.gdshader: painted kerb blocks on both kerbs of every CityBuilder track (red/white on bends < 140 m radius +-12 m, weathered black/white on straights, jittered lengths against strobing), the same paint on the edge barrier face (only where a ray hits the road model's structure_NN 0.18-0.45 m behind the kerb: 0 panels on City 01 and Maslak, which have no barrier), road studs on both edge lines every 8 m and in the lane-dash gaps (new CityBuilder.lane_lines_m from each build_road config, 12 scenes), glowing at night. Built a physics frame after the track from ray-measured kerb steps. No new asset.
- Cost (headless CPU, not a device number): one MultiMesh per 48 m of lap, 6-9 in range on Medium, no shadows/colliders/lights.
- Tests (Linux container, Godot 4.7.2 headless): test_roadside_near passes on 8 tracks (kerb fill 0.97-0.98, no paint on the road side of the kerb face); 10 related suites 68 tests, 0 failed.
- Left: GPU look on the owner PC (docs/release/GPU_CHECK_ROADSIDE_NEAR_2026-12-10.md); lamp-pole shadows across the road were not done.

## Session 2026-12-09 (cloud): gap audit code fixes, rows 2, 3, 10-17 (branch cloud/gap-fixes; PR berkdemirokk/midnight-syndicate#26 merged by the owner at 7148fa01; the row 11/12 follow-ups, evidence and this section came after and go in a new draft PR)
- Base integration/merge-all-2026-12-08 82cf24ca. One commit per row of docs/release/GAP_AUDIT_2026-12-09.md, each with a test group in the new game/tests/test_gap_fixes.gd. Code reading and headless runs only: no iPhone or GPU numbers.
- Row 2 (f8f0091f, 34480723): RaceScene.retry() waits for the old world's tree_exited plus one frame before _build_race(), so two worlds never live at once; a double tap is ignored; pause RESTART still works. Unused RaceScene.preloaded_track is released (in _load_track, on retry, on _exit_tree); LoadingScreen drops finished background loads when it leaves before the hand-over. RaceHUD._unbind skips freed emitters.
- Row 3 (fdc0c053): new core/memory_relief.gd, called from Router on NOTIFICATION_OS_MEMORY_WARNING: drops the preloaded track, and outside a race the wheel-batch, draw-merge and traffic mesh caches (in a race live cars share them). The garage drops off-screen car thumbnails (26 of 30 in the headless test) and reloads them on scroll.
- Row 10 (92ab1f81): Settings.buzz(ms, amp, impact): impacts skip the 250 ms gap and do not start it, 80 ms between impacts. New pulses on drift start (race_hud) and wall-scrape start (one hook line in chase_camera). Haptics toggle respected.
- Row 11 (caacd3f5, c9df5a73): crowd_grade gives clothes one of three tints (warm, cool, dark) of the card's own colour at 45 % saturation instead of the near-black palette. Shader only, same draws.
- Row 12 (23070148, 1b3dacd3): the City pools existed (61 baked additive quads) but did not read. City 01 strength 0.3, radius 12 m, and a new CityBuilder lamp_pool_cool_gain (default 1.0) at 2.0 for the dim cool LED set. No lights, same two draws.
- Row 13 (6252f53f): GraphicsPreset._phone_low: phone Low scale 0.8, scaling_confirmed_on_device true (owner decision, not a device measurement), dynamic floor 0.7. Desktop Low unchanged.
- Row 14 (51a0869c, 8c496731): the nine lossless textures under assets/vehicles/shared are VRAM compressed (panoramas ETC2/BC1; tail atlases and tyre face ASTC 4x4/BC7; tyre normal RG), estimated -70.7 MB iOS VRAM if all resident; mipmaps on the 18 compressed Barcelona impostor copies (+0.7 MB est.). KEEP_LOSSLESS emptied in test_memory_diet and tools/texture_diet.py. This reverses the 2026-12-03 keep-lossless decision per the approved row: garage softness needs a GPU look.
- Row 15 (0b8f8f8a): new race/near_miss.gd: a rival crossing the player's front-back line within 3 m above 80 km/h adds 0.12 trauma via ChaseCamera.add_trauma (reduced motion scales it) and a 12 ms buzz; 2 s cooldown.
- Row 16 (09a2885d): EASY/NORMAL/HARD row on the onboarding controls step; Hard 1.04 -> 1.08 (SKILL_CAP still caps).
- Row 17 (04a32205): CarMaterials.REAR_REST 4.0 -> 2.8.
- Tests (Linux cloud container, Godot 4.7.2 headless, CPU): test_gap_fixes 17/17; 32 related suites 271 tests, 0 failed (settings*, onboarding, iphone_perf_pass, memory_diet, perf_*, device_preset, thermal_guard, lamp_pools, taksim_*, mobile_readiness, sign_textures, car_*, reduced_motion, driver_camera, speed_feel, feel_*, race_scene, race_start, race_warmup, garage, city_01, istanbul_taksim, detail_profile, barcelona_eixample, career_bot). After the row 11/12 follow-ups: test_gap_fixes, test_lamp_pools, test_taksim_crowd, test_city_01 38/38.
- Look (lavapipe, phone profile, NOT GPU evidence): evidence/cloud_gaps/ with README and render blocks. Taksim day crowd on Low (Medium was killed for memory before its first shot): dark kerb band gone, muted varied clothes. City night Medium grid: road ahead goes from black to a cool pool with lane lines (blue 1.7 -> 39 of 255). The GitHub visual-preview runs (preview/gap-fixes-before/-after) were shut down by the runner mid-render; the workflow on those branches only adds GALLIVM_PERF=nopt.
- Left: GPU captures against the golden frames (crowd, City night, garage car with the compressed textures); iPhone checks of phone Low 0.8, haptics and the near-miss punch; GitHub CI on the final head.

## Session 2026-12-09 (cloud, no GPU): apex racing line clamped to the real kerbs (branch claude/gifted-rubin-j3a65h, base cloud/speed-feel aac9dcc7)
- Cause: `CityBuilder._ready()` ran `_build_line()` before `_load_corridor()`, so `Track._build_apex_line` clamped the
  apex offset with the fallback `Track.get_road_span` (+-width/2 around the layout racing line). That layout line is
  already shifted up to 3.2 m from the road centre, so the shift was applied twice.
- Fix (`game/world/city_01/city_builder.gd`, `game/world/track.gd`): the corridor loads before `_build_line()`. The apex
  clamp now uses each kerb line on its own (`get_kerb_span`, the measure `test_corner_review` uses) through a new
  virtual, `Track._line_kerb_spans()`. CityBuilder overrides it with a walk that searches the nearest centreline sample
  near the previous one (+-40 samples, full scan only as a fallback), not one full scan per sample. A road narrower than
  2 x 1.5 m margin pins the line to the road centre. `get_road_span`/`get_kerb_span` share one `_nearest_c`/`_centre_lat`
  helper (same results as before). The track layout data is unchanged. `set_reversed` still mirrors the clamped line.
- `test_corner_review` now has a check: 0 `line_past_kerb` runs on every track. A run still open at the end of the lap
  now counts too. Result: Dolapdere 4 -> 0, Nisantasi 5 -> 0, Yildirim 4 -> 0, Taksim 2 -> 0, the other four stay 0.
  The smallest kerb room left is 0.26 m (Nisantasi) beyond the car half width.
- Who reads the apex line: NOT the AI rivals or the career bot. `AIDriver.use_racing_line` is off (measured worse on
  2026-11-28; `test_racing_line` asserts it stays off), so rivals steer on the centre line plus bend bias. The readers
  are the player's ASSIST steering mode (`PlayerDriver._assist_steer`/`_assist_speed`: pure pursuit to the line and, with
  no pedal held, its line speed) and `RoadsideRhythm.line_distance_stats`.
- Before/after, container (Linux, 4 vCPU, CPU headless, fixed 60 fps, Low preset, no parked cars, Noctra Sable from grid
  slot 0, two laps). New probe `game/devtools/line_lap_probe.gd`. JSON: `evidence/racing_line/line_lap_probe_{base_aac9dcc7,fix}.json`.
  - AI solo (control, skill 1.0): identical to the hundredth on all 8 tracks; stuck 0, resets 0 everywhere, both runs.
  - ASSIST, no input (lap 1 / lap 2 s, wall-contact s / touches / hits):

    | track | before | after |
    |---|---|---|
    | Dolapdere | 94.20 / 92.47, 4.18 s / 23 / 6 | 95.33 / 93.63, 3.27 s / 14 / 6 |
    | Nisantasi | 59.85 / 58.03, 1.87 s / 15 / 4 | 60.67 / 58.83, 0 / 0 / 0 |
    | Yildirim | 70.72 / 69.08, 0.38 s / 9 / 3 | 71.78 / 70.17, 0 / 0 / 0 |
    | Taksim | 67.38 / 64.65, 0 | 67.52 / 64.77, 0 |
    | City 01, Maslak, Bogaz, Galata | unchanged (Bogaz keeps 7.73 s / 26 / 2 at s 1138-1465, 150-187 km/h: not a line issue) | unchanged |

    The laps are about 1 s slower on the three hairpin tracks because the line speed no longer counts on an apex past
    the kerb. No time below 5 km/h in any assist run. Still open: the assist car touches the wall in the Dolapdere
    hairpin at s 748-758 (26-40 km/h) and at s 2496, although the line keeps 0.41 m or more of room there. That is
    assist steering (6 deg cap) or hairpin geometry, not the line.
- Roadside side effect (`test_roadside_rhythm` metric): the smallest prop-to-line distance goes 0.0 -> 2.0 m (Dolapdere),
  0.1 -> 2.0 (Nisantasi), 1.2 -> 2.3 (Taksim), 0.4 -> 2.2 (Yildirim).
- Tests (container, same 31 files on base and fix: test_city_01, all test_istanbul_*, test_ai_*, test_wave11_ai,
  test_career_bot, test_career_stuck, test_racing_line, test_steer_assist, test_roadside_rhythm, test_speed_feel,
  test_corner_review, test_traffic*, test_pursuit_tactics, test_yildirim_details): base 148/0 failed, fix 148/0 failed.
  5-car AI `wall_s` moved 0.1-0.2 s on Bogaz, Galata and Maslak: their line did not change and the AI does not read it,
  so this is run-to-run noise. No other metric moved. Load time: no measurable change (noise from parallel runs, within +-300 ms).
- Career bot: unchanged by construction (it drives AIDriver, racing line off). `career-bot.yml` now also triggers on
  `game/world/track.gd` and `game/world/city_01/city_builder.gd`, so the push runs it on GitHub.

## Session 2026-12-09 (cloud, no GPU): speed feel at the same km/h (branch cloud/speed-feel, base integration/merge-all-2026-12-08 d06bd741)
- Roadside references: new game/world/roadside/roadside_rhythm.gd (RoadsideRhythm), called once from CityBuilder._ready after the parked cars (`_build_roadside`, `roadside_enabled` export), so every CityBuilder track gets it (the 8 race tracks and Barcelona). Kit props already in the repo only: prop_street_bollard_stone (220 tris, 2 surfaces) every 6 m on both kerbs, staggered; prop_street_bollard_flex (red-white delineator, 240 tris, 3 surfaces) every 4 m on the outside of bends tighter than 140 m radius (runs of 3+). They stand 0.2 m behind the corridor edge (kerb + 0.5 m), behind the TrackGuard wall, with no colliders. Placement goes through the builder's own checks (corridor margin, building line, box colliders, layout furniture and lamps, street dressing), plus a new global check against the corridor of every other stretch of the circuit. Each kind is one MultiMesh per mesh per 48 m of lap, no shadows, view range bollards 55/80/100 m and delineators 70/110/130 m (Low/Medium/High). `--no-roadside` switches it off for A/B runs.
- Counts (headless, Medium): City 571 bollards + 167 delineators, Maslak 672 + 53, Bogaz 687 + 24, Galata 415 + 85, Yildirim 441 + 97, Dolapdere 744 + 95, Taksim 586 + 79, Nisantasi 302 + 75. Fill 0.92-1.0 of the 6 m slots. Most roadside MultiMesh surfaces within view range at any point on the lap, before frustum culling: 16 (Bogaz) to 31 (Nisantasi). That is an upper bound on the added draws. NOT a measured frame: no lavapipe race frame finished (see below). Distance to the racing line: median 7.2-9.9 m. Only 0-16 % sit within 2-6 m: the kerbs are 5.25-9 m from the centre, so nearer would mean on the road.
- Speed shake (game/camera/chase_camera.gd): ChaseCamera.speed_shake_level(kmh, top) is 0 up to 120 km/h (was 190) and pow(t, 1.6) up to the car's top speed (was a fixed 290). It drives the existing speed shake and sway, a new road rumble (three incommensurate tones, 9 mm at top speed) and a pitch tremor (0.12 deg at top speed). It is separate from the nitro and hit trauma. camera_shake, reduced motion (off 0, low half) and the Steady style (x0.4, new) scale it.
- Nitro-only radial blur (game/fx/post_fx.gd, shaders/post_grade.gdshader, one-file hook outside the lane): it reuses the existing PostFx pass (already a fullscreen screen copy for the grade and vignette, hidden on Low), so it adds no pass. Blur taps: Medium 3, High 4, Low 0. blur_for() is 0 without nitro at any speed, so the 2026-11-30 speed-blur ban stands. While nitro burns it is 0.55 (x0.4 from a crawl, x0.5 on Steady); the centre stays sharp. Cost estimate, not measured: about 6M extra texel reads on a 2556x1179 frame, roughly 0.3-0.6 ms on a phone-class GPU, and only during the boost.
- Corner review (new tests/test_corner_review.gd, from the racing-line speed profile the AI drives). Slowest corners: City s1788 73 km/h, Maslak s2148 70, Bogaz s120 81, Galata s1444 78, Yildirim s1384 36, Dolapdere s740 35 / s804 39, Taksim s1904 50, Nisantasi s456 42. The racing line leaves less than a car's half width to the kerb (the AI aims at the wall) on Dolapdere (4 stretches, worst -2.0 m at the s740 and s804 hairpins), Nisantasi (5, worst -2.0 m), Yildirim (4, including its slowest corner) and Taksim (2, -0.8 m). City, Maslak, Bogaz and Galata have none. Cause: code, not data. CityBuilder runs `_build_line()` (apex line) before `_load_corridor()`, so the apex clamp uses +-width/2 around a layout line that is already shifted up to 3.2 m. No data change fixes it cleanly (a smaller `width` would also cut the AI's lanes), so nothing was changed; it is filed as a follow-up task.
- Capture: tod_tracks gets --sim-clock (shot at the race clock, so lavapipe before/after pairs land at the same spot), a _no_roadside suffix, and kmh/sim in the player line.
- Tests (cloud container, Godot 4.7.2 Linux headless, --fixed-fps 60): test_speed_shake (new, 2), test_driver_camera 30/30 (the no-blur check became test_nitro_ignition_blur_is_nitro_only), test_post_fx, test_reduced_motion: 38 tests, 0 failed. test_corner_review (new), test_roadside_rhythm (new), test_city_01, test_istanbul_{bogaz,dolapdere,taksim,nisantasi,yildirim}, test_detail_profile, test_memory_diet, test_mobile_readiness: 72 tests, 0 failed.
- NOT done: the lavapipe before/after frames (City, Taksim, Bogaz, Medium, phone profile). Every local Medium race render was killed for lack of memory in this 15 GB container (exit 137, at 960x540 and at 640x360, alone or beside tests), after "lighting_valid=true" and before the shot. The visual-preview CI run 48284705446 (branch preview/speed-feel) lost its render steps the same way. So there are no draw/primitive frame numbers and the props have not been looked at in a render: this needs a GPU capture (owner PC) or a bigger runner. Command: `capture=tod_tracks --only=<track>:day --preset=medium --phone-profile --sim-clock [--no-roadside]`.
- Commits: ca275193, 6f2a42ed (+ this PROGRESS commit).
## Session 2026-12-09: cloud lane race camera (branch cloud/race-camera, draft PR berkdemirokk/midnight-syndicate#22)
Started at 12:01 Turkey time, after the 11:45 hard deadline; the work went on its own branch and merges nothing.
- Owner feedback: "while playing we only watch the car's rear". game/camera/chase_camera.gd now has player views near, far, bumper and hood. The existing camera_toggle action (C, pad Y, the touch camera button already in touch_controls.gd) cycles them. The choice is saved in user://camera_view.cfg by the new game/camera/camera_view_store.gd, not in Settings: game/core/settings.gd belongs to another lane, and folding the view into the main save is a small follow-up there.
- Near chase (new default, preset N): 3.9 m back (4.8 m at top speed), 0.86 m high, the look point 12 m ahead at 1.8 m. In the headless 16:9 test the car centre sits at 0.64 of the frame height, with the tail at 0.83. Lens 64 to 86 deg with speed. Far = the old preset D.
- Turns and drifts: direction lag 0.32 s (was 0.25), corner swing 1.05 m (0.7), look-in 3.6 m (3.0), drift swing 1.6 m (1.2). Nitro: push-back 1.2 m (0.85), held 0.8 m (0.6), FOV kick +9 deg (+6), punch 4 deg (2), trauma 0.18 (0.12). Reduced motion and Steady still scale all of it. Wall, ceiling and side-wall checks are unchanged.
- Grid intro (race_scene already calls start_grid_intro at the countdown): the path now bows 4 m out to the car's right, a flyby, and lands on the selected view at GO. The view button is ignored during the intro.
- Capture override: --camview=near|far|bumper|hood.
- No changes in game/race/** or game/vehicles/**.
- Tests (Linux cloud container, Godot 4.7.2 headless, CPU): test_driver_camera 30/30 (3 new tests: view cycle and save, near framing, flyby hand-over; 4 retuned) and test_speed_feel (nitro hold follows nitro_hold_back_m) pass; test_reduced_motion and test_wave11_feel pass. test_race_scene, test_race_start and test_replay could not run locally (asset import incomplete in this container); CI runs them.
- Follow-up (after the merge of PR 22): race_scene calls camera.set_mode(CHASE) at GO, which dropped a saved bumper or hood view at every race start. ChaseCamera.set_mode(CHASE) now gives the player's view (HOOD for bumper and hood); new test test_go_keeps_a_saved_car_mounted_view. The lead's integration commit 09327489 raised the near chase to 1.55 m, because from 0.86 m the rear wing cut the road on the GPU, and gave far its own preset F. The headless framing test had missed this.
- Tests after the follow-up (cloud container, headless): test_driver_camera, test_speed_feel, test_race_start, test_race_scene, test_replay 64/64 pass; before it, the same set plus test_reduced_motion and test_wave11_feel gave 73/73.
- Previews: visual-preview runs a CPU renderer without GALLIVM_PERF=nopt, so every frame says "lighting_valid": false (look preview only, not evidence). Base 10 s frame: car rear centred on a straight, the complaint. The first after-run (8 jobs) and the base 16 s job hit the 120 min job limit with no output; a rerun with --timeout gave far and hood (pre-fix, so a chase) at 10 s; near and bumper froze with no output (evidence/cloud_camera/README.md). A 40 min local lavapipe render in the cloud container produced no frame.
- Known limit: on a phone wider than 16:9, wide_look_drop_m lowers the look point, so the car sits a little higher in the frame than in the 16:9 test. Not measured on an iPhone.
## Session 2026-12-09 (cloud): iPhone 16 stutter pass, safe fixes from code reading (branch cloud/iphone-perf, base integration/merge-all-2026-12-08 6ec9cbee)
- Context: TestFlight ios-perf-2 (9260bbfa) stutters on an iPhone 16 (iPhone17,3). No device frame-time numbers exist; everything below is code reading and repo-recorded triangle/draw figures. NOT iPhone numbers.
- Already at head and in ios-perf-2 (checked with merge-base, not redone): touch steering single smoothing stage (415a3911; test_touch_steer: 90 % wheel lock in 0.167 s at 200 and 300 km/h), showroom MSAA 4x on phones on Medium/High (8353627a), MSAA 2x on Balanced, device auto-pick (iPhone16,x+ -> Balanced), thermal guard.
- Frame pacing (diagnosis cause D): Settings.engine_max_fps. On a phone whose vsynced panel runs at the cap (iPhone 16: 60 Hz, cap 60) Engine.max_fps is 0 and vsync alone paces; the sleep limiter on top can wake late and miss a vblank (a doubled frame). 30 cap, 120 Hz panels, unknown refresh, vsync off and desktop keep the limiter. All five Engine.max_fps writes go through _apply_fps_cap().
- Phone Balanced budget (GraphicsPreset._phone_medium, phone profile only): sun shadow filter SOFT_LOW -> SOFT_VERY_LOW, anisotropy 16x -> 8x; MSAA 2x, probes, glow, particles unchanged. Desktop Medium and the golden frames are unchanged. Needs a look check on the next phone-profile capture (shadow penumbra, road grain at 8x).
- Rival LODs: RaceConfig.rival_lod3_start_phone_m = 60. Phone Medium/High rivals take LOD3 (about 2k tris, 3 materials) from 60 m instead of CarLod's 140 m; LOD2 is about 7k tris and 8+ draws (figures from car_lod.gd / race_config.gd notes). Cars without a LOD3 stay on LOD2.
- Per-frame writes: CarVisual (brake-light energy, disc heat and energy), LampGlow.set_gains (3 shader params) and PursuitMode (police lamp energy) wrote material parameters every frame for every car; they now write only on a change (exponential follows snap the last 0.002). RaceScene._check_stuck calls get_colliding_bodies() (a new Array) only below 12 km/h.
- Tests (cloud, Linux headless Godot 4.7.2): new test_iphone_perf_pass (8 tests) pass; test_perf_presets 6/6, test_touch_steer 5/5, test_pursuit_survive/menu pass. After the cloud import, 25 related suites (car_asset, car_materials, car_living_parts, car_lod3, car_licensed, detail_profile, race_scene, race_warmup, pursuit_*, settings*, thermal_guard, perf_*, device_preset, mobile_readiness, memory_diet, capture_meta, touch_*, feel_pass, iphone_perf_pass): 209 tests, 0 failed on this branch; the same list on clean head 6ec9cbee: 201 tests, 0 failed (+8 = the new file).
- Left for the device: perf card photo (p50/p95/p99, GPU ms) on build with this branch; whether Godot iOS reports 60 from screen_get_refresh_rate() on an iPhone 16 (if it reports -1 the limiter stays on, i.e. no change); scaling_confirmed_on_device still false.
## Session 2026-12-09 (cloud): signs and textures crisp on the phone (branch cloud/signs-textures, draft PR #19)
- Trigger: owner on iPhone 16, TestFlight ios-perf-2 (9260bbfa): signs sparkle and blur. Builds on 6ec9cbee (plate and Nisantasi emission impostor mipmaps).
- Audit of every texture .import under game/assets: 123 imports without mipmaps. 71 are UI or branding (2D, correct as is), 18 are unused Barcelona impostor copies (left alone, see test_mobile_readiness), 9 are Barcelona street plaques and 9 are the shared cc0 sets concrete_slab_wall, dirty_concrete and granite_tile_03 (lossless, used by Maslak). Only ns_trim_* (2048 px, cap 1024) and the plaques (cap 256) are capped below their source size.
- Fixes (imports and sampler flags only): plaques get mipmaps (size stays 256x128); the 9 cc0 imports move from lossless to VRAM compressed with mipmaps (normals as RG); the Manrope-Bold glyph atlas gets mipmaps (Taksim Label3D shop signs, tram boards); ns_boutique_cards and ns_banner get high-quality compression (ASTC/BC7); ns_facade.gdshader samples albedo and emission anisotropically; neon.gdshader eases HDR energy toward 1.5 on strips under about 2 px and samples its mask anisotropically.
- VRAM (estimated from iOS formats, not measured on a device): Nisantasi +0.8 MB, Taksim about +0.1 MB, Barcelona +0.1 MB, Maslak -22 MB (7 lossless 1024 px textures went from 28 MB to 6 MB).
- New test: tests/test_sign_textures.gd (lettering textures HQ with mips, plaque mips, every cc0 texture VRAM compressed with mips, sign-font mips, sign shader filters).
- Tests (cloud container, Godot 4.7.2 Linux): test_sign_textures, test_world_materials, test_memory_diet, test_bcn_street_plaques, test_mobile_readiness, test_fx, test_day_road_interior: 55 passed, 0 failed. validate: 1714 records, 0 failing. GitHub CI on 9a005bac: asset-validation, all city-matrix jobs and build-windows green; logic-tests cancelled (superseded or timeout).
- Look preview (lavapipe, phone profile, preset low; preset high ran out of memory): evidence/cloud_signs/{before,after}. The still frames at 960x540 match. Shimmer and ETC2 artefacts need a GPU or iPhone check.
- Commits: d6fe5ca6 (fixes), 9a005bac (test, PROGRESS), af748c4d (after frames; it also reverted the fixes by mistake), then the restore commit with the before frames.
- Not done: ns_trim cap (+6 MB); Label3D texture_filter and MSDF, taksim_card.gdshader and Yildirim signs (in other lanes' district files).
## Session 2026-12-09 (cloud, no GPU): city detail lane, scorecard item 1, partial (branch cloud/city-detail, draft PR berkdemirokk/midnight-syndicate#21)
- City 01 and Maslak scenes: `impostor_walls = true`. Back-row (`building_lod2_only`) and far LOD2 impostor boxes now take the wall texture of their own LOD1 (the existing window_atlas wall_mix path, already on in Dolapdere, Yildirim, Taksim, Nisantasi) instead of the flat painted atlas wall. No new assets, no extra draws. Back-row boxes stand from about 14 m (City) and 18 m (Maslak) of the road edge (centre distance, from the layout JSON). Commit 8149a64b.
- Evidence (lavapipe, not iPhone; desktop detail profile, Medium, 960x540, lighting_valid true): evidence/cloud_city/{before,after}/. City before (base commit, separate worktree) 239 draws / 177.0k primitives, after 227 / 178.5k. The lavapipe run is slower than real time, so the "10 s" shot lands at 7.4 to 7.9 s on the race clock and the car is at a different spot in each run: the City pair shows different buildings and does NOT prove the blank planes are gone. Needs a GPU capture (owner PC or a fixed-s scenario) to judge.
- Tests (headless, Godot 4.7.2 Linux, cloud): test_city_01, test_istanbul_maslak, test_maslak_dress, test_rail_panels: 23 passed, 0 failed.
- Maslak before frame (640x360, base, player s=431): 177 draws / 148.8k primitives; a different spot from the after frame (s=491), so again not a like-for-like pair.
- Maslak after frame (640x360, lavapipe, not iPhone): 135 draws / 139.6k primitives. A large blank beige plane still fills the upper right: at player s=491 it is the right-side first-row tower bld_mt_sloped_b (layout s=516, towers kit), not a back-row impostor, so impostor_walls does not touch it. Next step: give that tower kit's blank side/podium faces a facade material (towers catalog / maslak_dress), then re-capture at a fixed s.
- Not done: item 2 (Dolapdere/Yildirim stair-stepped walls) not started; item 3 (parked cars): City and Maslak already build 80 parked cars each, no change.
- Cloud notes: a local Medium race render on lavapipe peaks near 14 GB RSS and is killed after the shot (the shot and COUNTS line are written first); the visual-preview CI Yildirim job was shut down by the runner (likely the same memory). Local import of the project takes about 15 min.

## Session 2026-12-08 (day): Lane B round 6, feel-first FX: nitro burst, contact FX, daylight drift smoke, world-space speed streaks (branch claude/lane-b-cars-8d729c)
- Nitro (game/fx/nitro_flame.gd): longer flame (0.9-1.5 m), a 0.3 s ignition pop (flame x1.6, light x2.5, road flash x3.5 in the light pool), an orange heat colour at the halo root, and x2.2 glow by day (CarFx passes daylight = headlights off). New game/fx/air_trail.gd: two thin world-space ribbons from the rear body corners while nitro burns, capped at 3 m and faded inside 1.5-4 m of the lens (an uncapped 18 m ribbon ran past the chase camera as white slabs). One draw, player only.
- Contact (game/fx/sparks.gd): 90 sparks (was 60), faster and larger quads (0.11 x 0.85 m); a new 12-puff grey-brown debris emitter per burst, hidden between bursts.
- Drift smoke (game/fx/tire_smoke.gd, car_fx.gd): the puffs stood still in the world, so at 90-130 km/h the car pulled every puff past the chase camera at once and none showed. They now leave with 95 % of the car's velocity (explicit, CarFx passes car.linear_velocity), with a tight spread at speed and 3-5 m/s2 damping, so the cloud hangs at the rear wheels and peels off. Whiter puffs (0.9 grey), alpha held longer, and smoke keeps at least 0.7 of its puff count on Low (was 0.4). The test_smoke_gate caps hold (alpha 0.3, 2 m, 2.5 m lens fade). Honest limit: the chase camera sits 4.4 m from the rear wheels, so a trailing cloud is inside the 2.5 m lens fade; the smoke reads from the side view, barely from the chase view.
- Speed cue: new game/fx/wind_streaks.gd, 40 thin world-space streaks around the camera from 150 km/h, full at 230 km/h; one GPUParticles3D draw, player only. They follow get_camera_3d() and the car's speed, so they do not depend on Lane A's camera.
- Paint in sun: not changed. Low paint already has clearcoat 0.35 and roughness 0.04, and the sun highlight shows on the roof and wings. A finer sun flake was tried and reverted (blocky glitter from object-space cells).
- Budget, counted per node on Low: wind 1 draw / 160 tris, air trail 1 / <= 44, debris 1 / 24 only while a burst lives, smoke no new draw / +68 tris. Total <= +3 draws, < 0.3k prims. Frame sidecars: cruise 203/203 draws (day), 206/206 (sunset).
- Found, not changed (not lane B): the radial SpeedLines overlay (game/fx/speed_lines.gd, made by race_scene, nitro only) draws large white wedges on the phone frames; it is a screen-space radial effect, which the owner banned.
- FX pre-warm (lead must-fix before TestFlight): new game/fx/fx_warm.gd. RaceWarmup parents it to its ghost rig, so the nitro flame and pop, AirTrail, sparks, debris, tyre smoke and WindStreaks emit in front of the main warm-up camera behind the black card (behind the camera they would be culled and compile nothing). It re-bursts every 0.2 s and is freed with the warm-up. test_race_warmup asserts each one draws. Not measured on an iPhone yet.
- Nitro road pool (Lane A sunset frames showed a big saturated blue patch): the pool and the player's nitro light are warm orange now. On a dry road the pool is 0.9 m (was 1.6) at 0.25 strength with no day glow multiplier, and the light is at 0.4 energy. The full pool is kept only when CarFx.wet_road is set (race_scene: tod.audio_wetness > 0, the night road). Frames: after_{day,sunset,night} nitro and nitro_side.
- New capture scenario devtools/scenarios/fx_feel.gd (--tod, --car, --track): cruise, paint_front34, nitro, nitro_side, drift, drift_side, scrape, scrape_side; drives nitro, drift and the wall scrape with the autopilot paused.
- Tests after merging day/premium-push (local, RTX 5060 Ti): test_car_*, test_garage*, test_race_scene, test_race_warmup, test_fx, test_drift_fx, test_smoke_gate, test_wet_fx, test_speed_feel and the new test_feel_fx (7 tests) give 192 passed, 0 failed (the air trail now sits on the car layers for the fill-light check). After the pre-warm and pool fixes, the full suite gives 1274 passed, 0 failed. validate: 1714 records, 0 failing.
- Evidence (phone profile, preset low, RTX 5060 Ti, all lighting_valid true): evidence/screens/hero_car/fx_feel/{before,after}_{day,sunset}/ plus after_night/. Before = round 5 FX code with the fixed scenario. Sheet: sheet_lane_b_round6.jpg.

## Session 2026-12-08 (day): Lane B round 5, Strike grille violet removed, garage stage pool (branch claude/lane-b-cars-8d729c)
- game/fx/underglow.gd (lane B for this fix only): the player's Underglow OmniLight sits at y -0.38 (was -0.2), its range is 2.0 m (was 3.0), and its falloff is omni_attenuation 2.0. The first two changes alone left one faintly violet slat; the falloff removed it. The Strike's engine-cover louvres show no violet at night, and the faint accent stays on the tarmac by the car (grid frame). Night chase frames of Vanta, Sable, Sahil, GTR and Atmaca Modified show no violet either. test_wet_fx footprint check tightened: range <= 2.0 m, light y <= -0.35.
- Garage plate pool (garage.gd): the plate's floor-shader pad was (0.22, 0.24, 0.3) over the default 4.5 m radius, wider than the 2.85 m plate, so no pool showed. It is now a warm pad (1.0, 0.95, 0.88) that falls off at 1.9 m on every tier, brighter on Low (no mirror, no stage spot there). It is albedo plus a little emission, so no extra light reaches the car and the top does not blow out. The round 4 stage spot stays (not on Low).
- race_night_living: --chase-only switch.
- Evidence (garage on the phone profile, High and Low; race on desktop high, NOT phone; all lighting_valid true): evidence/screens/hero_car/garage_r5/{low_before,low_after,high_after}, lane_b_night/r5_<car>/, r5b_kestrel_strike/. Sheet: sheet_lane_b_round5.jpg.

## Session 2026-12-08 (day): Lane B round 4, real grid shot, garage stage light, grille purple traced (branch claude/lane-b-cars-8d729c)
- grid_front was black because the pre-race warm-up draws behind a black card (RaceWarmup). race_night_living now waits for that node to go (as race_bogaz does), then shoots 0.4 s into the countdown: a real front three-quarter frame of the car on the grid.
- Strike rear grille purple: not the lamp_glow halo. It is present with living parts off, and gone in an A/B with the Underglow hidden (new --no-underglow switch). The player's violet Underglow OmniLight (game/fx/underglow.gd, not lane B) shines up through the engine-cover louvre gaps. Not changed here.
- Garage (game/ui/garage/garage.gd): it already had a red-edged turntable, a mirror floor, a soft shadowed key with fill and rim, and a 0.12 rad/s idle spin after 4 s. Added one soft shadowless overhead stage spot on the turntable (energy 2.2, 34 deg, not on Low). Honest look: a small lift of the top highlights; the plate pool is subtle.
- Tests after merging day/premium-push (local, RTX 5060 Ti): the round 3 files plus test_garage and test_garage_look give 97 passed, 0 failed. validate: 1714, 0 failing.
- Evidence (garage on the phone profile, preset high; race on desktop high, NOT phone; all lighting_valid true): evidence/screens/hero_car/garage_r4/{before,after}, lane_b_night/r4_strike, r4_strike_noglow. Sheet: sheet_lane_b_round4.jpg.

## Session 2026-12-08 (day): Lane B round 3, disc glow mask, finer paint drops, Sahil tailgate, Nisantasi panorama, Vanta wing (branch claude/lane-b-cars-8d729c)
- Brake disc glow (game/vehicles/car_visual.gd + new disc_glow.gdshader): the per-car emissive copy of M_BrakeDisc is gone. Each brake now gets one additive annulus on the disc's friction band (62-96 % of the disc radius, 2 mm outboard, hidden when cold), so the wheel face and spokes never glow. Heat only builds at brake >= 0.5 and >= 90 km/h, scaled by speed/160; it cools with a 1.2 s constant and shows from heat 0.35. The colour runs dim red to orange, peaking at about a third of the old emission. Flat sub-1 cm plates (vintage cars) still get no ring.
- Paint "flake": the glitter was the rain drops in car_paint.gdshader, not flake. CarMaterials RAIN_DROPS went from 0.55 to 0.28 and drop_cells from 70 to 100/m (smaller, finer, lower contrast). Strike paint noise p99 is 5.6 (cap 6).
- Bosfor Sahil tailgate (assets_src/pipeline/detail_vehicle.py tailgate(), vintage_wagon only): the lower tailgate sits 4 mm behind the body inside a 6 mm dark shut line (Trim). Its Wood_Panel infill sits 8 mm deeper inside a 25 mm sloped maple moulding. LOD0 is 52,264 tris (+132).
- Nisantasi panorama re-baked with bake_street_pano --road-fill. The road half below the horizon is a smooth fill of the horizon band, so there is no cube-face seam. Manifest sha updated.
- Wing: prepare_vehicle.py gets a generic "node_boxes" config rule: faces of the listed engine materials inside a box go to their own node, with its origin at a pivot. kestrel_vanta.json splits its stock carbon rear wing into "wing" (154 tris, pivot on the hinge), LOD0 only. The Vanta LOD0 surface ratchet goes from 23 to 24 (test_car_validation.gd, commented): the wing is its own draw. test_car_living_parts now checks the shipped Vanta wing rather than a hand-made node. race_night_living gains the nisantasi track.
- Tests (local, RTX 5060 Ti): the same 11 files as round 2 give 83 passed, 0 failed. validate: 1714 records, 0 failing. THIRD_PARTY_LICENSES regenerated.
- Race-night capture (desktop preset high, NOT phone profile, lighting_valid true, Bogaz unless named; grid_front still black from the countdown overlay): frames in evidence/screens/hero_car/lane_b_night/r3_{strike,sahil,vanta,strike_nisantasi}/, sheet evidence/screens/hero_car/sheet_lane_b_round3.jpg.
- Honest look: the Vanta at 135 km/h after a hard stop shows a dim red disc behind clean spokes. The Strike shot came at heat 0.25, so no glow, which is correct for its shorter stop. The Strike body reads as smooth metallic at chase distance, though a faint fine speckle still shows close up. The Vanta wing pitches up as an airbrake on braking. The Sahil tailgate shows the shut line and a recessed panel, but the inset is subtle at race distance. The Nisantasi roof reflection shows no seam.

## Session 2026-12-08 (day): Lane B round 2, district night reflections, living parts, night lamps, Sahil wood (branch claude/lane-b-cars-8d729c)
- Night street reflections per district: devtools/scenarios/bake_street_pano.gd bakes the game's own track at night (six 90-degree views 1 m above the grid slot, cars hidden) into the paint shader's equirect mapping. New street_pano_istanbul_{bogaz,dolapdere,galata,nisantasi,taksim,yildirim}_night.jpg (1024x512, VRAM-compressed with mipmaps), picked up by race_scene.gd's existing street_pano_<track>_night lookup. Maslak and City 01 keep their earlier panoramas. Nisantasi shows a seam in the road half (the paint damps that half at night). Day stays on the shared street_pano_day.jpg.
- Living parts (game/vehicles/car_visual.gd): brake disc heat from brake input x speed, cooling with a 2.8 s time constant; every M_BrakeDisc surface (brake nodes and the wheel-batch rig) gets one per-car emissive copy, compiled at load. Flat plate "discs" under 1 cm thick (the vintage cars' wheel faces) never glow. Wing angle: a model node named "wing" pitches 14 deg on hard braking and -4 deg on nitro. No car ships a separate wing node yet (Strike has a ducktail), so it is inactive until a car's wing is split out in prepare. CarVisual.living_parts is a static devtools switch for before/after.
- Night lamps (game/vehicles/lamp_glow.gd + .gdshader, one draw per car): head lamp lens halos, tail halos (2.4x on the brake), and for the player soft beam cones in the air. Built from each model's lights_front/lights_rear meshes; on when the car's Headlights are on (sunset/night). The halos face the car's own forward (a model sits 180 deg turned under its tilt node; the first try had them reversed).
- Bosfor Sahil wood: new engine material M_Wood (prepare_vehicle.py KNOWN/VC_TARGETS/SPEC, CarMaterials, the test_wave12_heroes contract list): part tone (vertex colour) x procedural grain (assets_src/vehicles/shared/make_wood_grain.py -> car_wood_grain.jpg), object-space triplanar, clear coat. Wood_Panel/Wood_Frame moved off M_Interior (which wore the quilted upholstery); dark mahogany panels and light maple frame through source_colours. Sahil LOD0 52,132 tris (prepare count), 12 LOD0 materials. Panel gaps still come only from the frame/panel tone contrast: no geometry change.
- Tests (local, RTX 5060 Ti): test_car_living_parts (new, 3), test_car_licensed, test_car_materials, test_wave12_heroes, test_memory_diet, test_car_validation, test_car_paint_surface, test_car_asset, test_car_wheel_batch_physics, test_car_lod3, test_race_scene: 83 passed, 0 failed; re-run of living_parts + licensed after the halo fix: 17 passed. validate: 1698 records, 0 failing. THIRD_PARTY_LICENSES regenerated with asset_factory.py licenses.
- Race-night capture (devtools/scenarios/race_night_living.gd, Bogaz night, 3 rivals, desktop preset high, NOT phone profile, lighting_valid true; before = living_parts off + the Bogaz panorama moved aside, Sahil before = the round 1 GLB): sheet evidence/screens/hero_car/sheet_lane_b_round2.jpg (local), sidecars in evidence/screens/hero_car/lane_b_night/. Its grid_front shot is black in every run (countdown overlay), so 3 of 4 shots count. Captures ran through tools/capture_queue_kill_after_summary.sh (copied from day/premium-push).
- Honest look: discs glow orange through the Strike's spokes after a 1.6 s stop from ~165 km/h (a flat even glow, no hot ring). Tail glow is clearly visible in the chase view. Head lamps and beams read at night. The Sahil reads as wood at race distance now (grain and varnish highlights on the tailgate), but the tailgate is all frame-tone maple: no inset panel, so it still reads as a box from behind.

## Session 2026-12-08 (day): Lane B round 1, Bosfor Sahil/Moda proportions, Kestrel Strike outlet, mirror and lip (branch claude/lane-b-cars-8d729c)
- assets_src/pipeline/detail_vehicle.py: new presets vintage_wagon (bosfor_sahil) and vintage_open (bosfor_moda); plain "vintage" (galata, kartal, lale, pera) is unchanged. shape_vintage works on the separate fender shells: 8 cm lower over each axle (the source left ~18 cm of air over the tyre), 35 % less outboard flare, the pinched outer tips 55 % shorter and folded up off the floor; open paint seams close to ~4 mm (close_seams); the wagon greenhouse 8 % lower. A vertex-smoothing pass was tried and dropped (it crumpled the double-shell fender ends).
- assets_src/vehicles/redesign_firestorm/redesign.py (kestrel_strike): the panel between the front arch and the door is pulled flush (outlet_flush, +6.7 mm) and painted, with a real outlet on it (near-black throat, raised dark bezel, three carbon louvres inside it); the mirror pod is 40 % further out on its arm and 15 % longer, glass refit to the new pod; the carbon lip's bottom rows slide 55 mm forward and the leading edge 6 mm down (front_lip), so it is a blade, not a flat band. firestorm-redesign.blend rebuilt from ConceptCarRender02.blend.
- LOD0 (prepare report count): sahil 52,458, moda 53,573, strike 69,074 (budget 90k). LOD1-3 rebuilt. Paint noise p99: sahil 5.1, moda 3.0, strike 5.6 (gate 12). Tests: test_car_licensed, test_car_validation, test_car_paint_surface, test_car_asset, test_car_wheel_batch_physics: 36 tests, 0 failed (local). validate: 1691 records, 0 failing; THIRD_PARTY_LICENSES regenerated (also refreshed stale sha rows of earlier paint batches).
- Studio batch (car_studio_any, RTX 5060 Ti desktop, preset high, NOT phone profile, all lighting_valid true): before/after frames in evidence/screens/hero_car/<car>/lane_b_r1/, sheet evidence/screens/hero_car/sheet_lane_b_round1.jpg (local, frames are not in git).
- Honest look: Strike reads better (no dark gap before the door, a visible splitter, a real mirror). Sahil/Moda read clearly better side-on (fenders hug the wheels, lower roof), but from the front 3/4 they still look toy-like: bulbous hood, flat black wheel discs, big round lamp "eyes", a flat black chassis plate under the grille. Not fixed this round.

## Session 2026-12-08 (02:00): Taksim High night budget, tram moved off the lap-1 pack (branch claude/district-taksim-7963cb)
- Merged day/premium-push 26892fc3 (night passes 1-4, crowd pass 2, the test_detail_profile fix). The Taksim crowd is now this lane's.
- Root cause of the High night overage (A/B, High night chase): with the tram's AI obstacle at s 470 the field reached it at ~10 s and braked (autopilot 107 km/h against 225 km/h with the obstacle off), so the chase frame was taken in a bunch beside the crowd: obstacle on 480,984 prims, obstacle off 360,646. The tram moved to s 650 (same straight, inside the rails, between the 640.37/660.37 surface-ray samples, 114 m before the arch); the lap-1 pack no longer brakes for it inside the first 10 s.
- Crowd (High): 3D figure density 0.9 -> 0.55, range 58 -> 45 m, 20 m chunks with LOD0 (1100 tris) to 18 m and LOD1 (287 tris) beyond, figures out of the wet-road mirror; cards x0.7 on High at night. Tram LOD1 past 60 m.
- Capture spot 3 (s 625, 25 m behind the tram on the chase line) added; at 25 m the 3.2 m car fills about a tenth of the frame height and shows its rear, not the concept's lit front.
- Capture, RTX 5060 Ti, desktop profile, all lighting_valid true, chase + 4 spots: High night max of 3 runs 345,434 prims / 361 draws (runs 344,828 / 344,759 / 345,434); High day 357,744 / 333; Low 207,913 / 187. All inside the budgets (High night target <= 420k). One extra High night run crashed (segfault after a car_wheel_batch.gd MultiMesh interpolation warning, no Taksim frame in the trace) and was replaced.
- Sheets: evidence/district_quality_20261207/before_after/taksim_street/sheet_{night,day}.jpg, frames + sidecars in frames/, the 3 High night sidecars in high_night_runs/.
- Tram hero spot (lead, last item): --spot=638:-2.4:1.2:0.3:40:3.0, 12 m to the tram front, 2.4 m left, tower and arch behind. Headlamp (emission 8 at night) and destination board (3.2) were already emissive on both ends; no material change. High night 220,194 / 256, day 255,141 / 236, lighting_valid true. Sheet evidence/district_quality_20261207/before_after/taksim_street/sheet_tram_hero.jpg. Against concept 03: the night windows stay dark (the concept glows warm inside), the car reads blocky, the rails barely show.

## Session 2026-12-08 (night): Taksim wet setts, centre-rail tram, cast-iron bollards (branch claude/district-taksim-7963cb)
- Base: day/premium-push c76722f8. Lead task (owner-approved 5-part fix, Taksim part): cobble street, tram on centre rails, bollards instead of the kerb wall.
- game/world/istanbul_taksim/taksim_street.gd (new, Street node): road M_Asphalt swapped for one M_Cobble ShaderMaterial on wet_asphalt (cobblestone_floor_08, Poly Haven CC0, already in the manifest; no download), lane markings sunk 0.3 m under the setts, kerb wall meshes layers = 0 (colliders kept). 2038 cast-iron bollards (2 m apart, |lat| 5.8 m) with a sagging chain, MultiMesh chunks of 20 m, no shadows, out of the wet-road mirror, High range 40 m.
- Tram on centre rails at s 470 (between the 20 m surface-ray samples); five AIDriver static obstacle points (group ai_static_obstacle); sun shadow only by day. Road beside the body is 4.05 m each side, not the 4.5 m the lead asked for (10.5 m road).
- game/ai/ai_driver.gd (lead-approved): senses ai_static_obstacle nodes under the track like ambient traffic; empty on every other track. +18/-11.
- Bug found and fixed: the bollard lathe was wound counter-clockwise, so with culling off Godot flipped its normals and the posts read cream on High by day.
- CI run 47915862728 on 81b8ffaa: 1219 tests, 4 failed, all test_detail_profile on Nisantasi values (not this lane). Every Taksim, AI, race and traffic test passed; test_istanbul_taksim three AI races stuck 0, teleports 0, sprint 4 cars moving.
- Capture, RTX 5060 Ti, desktop profile, all lighting_valid true (chase + 3 spots, night and day): Low peak 202,846 prims / 165 draws (pass). High day peak 386,507 / 301 (pass). High night chase 471,289 / 370: OVER the 450k budget. The peak (max of 60 frames) swung 369k-483k over seven High night runs of nearly the same content; a street-off A/B read 349k, but the A/B split did not reproduce, so the overage is not cleanly attributed. Sheets: evidence/district_quality_20261207/before_after/taksim_street/sheet_{night,day}.jpg, frames and sidecars in frames/.
- Open: High night budget; the tram reads small from the current camera spots (concept 03 shows it large and close).

## Session 2026-12-07 (night): Taksim tram, Galata-type tower, gateway arch (branch claude/district-taksim-7963cb)
- Base: day/premium-push f2c4912b (fast-forward). Lead task: heritage tram + rails on the Istiklal straight, Galata-style tower and a monument arch at its end, lit at night, within budget.
- Tram: assets_src/world/taksim_tram/build_tram.py (original red/cream one-car tram, no livery/number/logo): LOD0 8150 tris (lit interior, benches, passengers, bogies), LOD1 2714 tris; game/world/istanbul_taksim/taksim_tram.gd places it parked at s 290, 7.0 m left (behind the kerb guard, body 5.8-8.2 m out), with two inset steel strips (one mesh) along s 40-840 under it. Headlamp, markers, destination board and interior glow by time of day; see-through glass; props-layer collider.
- Placement note: a tram in the road edge (lat -3.8) failed test_istanbul_taksim (AI stuck recoveries; sprint "only 2 of 4 cars moving": the ambient traffic lane runs at the road edge), so the tram and rails sit on the kerb-side strip of the sidewalk, not in the road.
- Vistas: assets_src/world/taksim_vista/build_landmarks.py: Galata-type tower (4532 tris, conical cap, lit gallery) placed by apply_sites.py 720 m out on the straight's axis at y 40, x1.25, glow 1.8 (it replaces the clock tower on this axis); gateway arch (5674 tris) spanning the road at s 764 (piers on the sidewalks, lit frieze, lanterns, attic relief, lamp urns). Dressing keeps garlands and flags off the arch; the crowd keeps clear of the arch and the tram.
- Tests: test_taksim_crowd (new test_tram_beside_the_line), taksim_square, district_taksim, istanbul_taksim, wall_glance/head_on tracks: 30 tests, 0 failed (local headless).
- Frames (RTX 5060 Ti, all lighting_valid true), chase + 3 spots, max per run: High night 368 draws / 360k prims, High sunset 320 / 363k, Low night 179 / 217k, Low sunset 178 / 217k. Sheets with concept 03: evidence/district_quality_20261207/before_after/taksim_tram_vista/sheet_*.jpg. Lap peak, GPU ms and iPhone: NOT RUN.

## Session 2026-12-08 (night): Dolapdere realism, Low LOD0 50 m, road surface frames (branch claude/district-dolapdere-75ea05)

- dd_facade.gdshader (Dolapdere-own; wet_facade/ns_facade untouched), swapped in by DolapdereDressing._age_walls: per-building
  paint and age, plaster loss over CC0 brick, rust runs, soot stains, original posters/tags (dd_decals.png, make_dd_decals.py),
  parallax relief (High 0.035 m, Low 0.018 m) to 50 m. Draw count unchanged (one copy per source material).
- dd_clutter.glb (build_dd_clutter.py, Blender): AC, downpipe + shoe, junction box, conduit, raycast-placed, merged per 30 m
  cell (3 draws a cell), track material copies (material_looks apply). Downpipes walk down to the real eave.
- Low LOD0 35 -> 50 m (lead test change c4130739).
- Captures (RTX 5060 Ti desktop, lighting_valid true, High + Low): evidence/district_dolapdere/realism2 (sheet
  dolapdere_realism_concept_before_after.jpg), road surface sheet evidence/road_surface/road_surface_before_after.jpg
  (frames realism1). Budgets, worst frames: High 247 draws / 252,941 prims; Low 165 draws / 160,294 prims (caps 500/450k,
  250/230k). Not measured on an iPhone.
- Honest gaps: day High reads clearly older (tags, dirty brick, AC); Low and night change little; ashlar/stone walls are
  not facade materials so the ochre blocks stay clean; road surface detail is subtle in race view; the before frames are
  older evidence from before the day/premium-push merge, so not a clean A/B. Logic tests on CI.

## Session 2026-12-07 (late): Dolapdere bays, lift cars, street cables, night laundry (branch claude/district-dolapdere-75ea05)

- Merged day/premium-push 25b69277 (incl. 730f7374, capture harness swallows real input).
- place_bay_lights.py (layout pass): workshop_fluor fills 5 -> 8, one back-wall wash per bay (6 new omni). M_CeilingStrip energy x1.8 in the Dolapdere material_looks.
- game/world/istanbul_dolapdere/dolapdere_dressing.gd (new, Dressing node in the track scene): a LOD2 rival car (kestrel_marten, bosfor_sahil, bosfor_lale; already credited, no download) on the lift of each hero workshop's open bay, col_body hull hidden, paint and lamps overridden; 4 sagging cables across the street (s 270, 1662, 1735, 330; facade-to-facade raycast) with 28 hanging bulbs, warm-lit and one pool light each when lamps are on; cloth materials desaturated to 25 % colour at night.
- Capture (desktop RTX 5060 Ti, phone profile NOT RUN), all lighting_valid true: High peak 318,355 prims / 344 draws, Low peak 152,314 / 219. Sheet evidence/district_dolapdere/bays/bays_vs_concept.jpg; sidecars in bays/frames.
- Tests: 6 Dolapdere files, 29 tests, 0 failed. validate 1627 records, 0 failing.
- Open: the lift car is small and reads silver-grey from the race line (metallic paint reflects); bay interiors brighter but still not concept-bright.

## Session 2026-12-07 (evening): Dolapdere houses in the track (branch claude/district-dolapdere-75ea05)
- 4d1eb601: new Dolapdere-only kit assets_src/world/kit_dd_houses: 5 Balat-style row houses bld_ddh_a1..c1. They have a 0.8-1.0 m cumba on corbels, shutters, a 0.7 m shop recess with roll shutters, laundry, cables, AC and a dish. LOD0 2468-3727 tris, LOD1/LOD0 <= 0.30. Existing material names only.
- 68392e0b, 34e1cff3: shipped into yildirim/kit. place_houses.py swaps all 75 first-row bld_apt_* for 105 houses, drops 113 old box signs and 19 ACs, and adds 52 signs on the house shops. ASSET_MANIFEST validate passes: 1541 records, 0 failing.
- Tests pass: test_dolapdere_identity, test_dolapdere_kit, test_district_dolapdere, test_istanbul_dolapdere, test_istanbul_district_identity, test_world_materials.
- Capture (desktop RTX 5060 Ti, lighting_valid true, phone profile NOT RUN): night and sunset, High and Low, main frame + 3 spots.
  - Peaks: High 315,678 prims / 331 draws; Low 169,363 / 206. Both inside the plan budgets (High <= 450k / 500, Low <= 230k / 250).
  - Sheet: evidence/district_dolapdere/houses/houses_vs_concept.jpg. Matrix rows: capture_matrix/dolapdere.csv.
- After merging day/premium-push (f8b3243e, includes PR #18 f949240d): ship_dd_houses.py now keeps the kit catalog's own format. validate: 1590 records, 0 failing; the 6 Dolapdere test files pass.
  - Recapture: evidence/district_dolapdere/houses_merged/ (sheet houses_vs_concept_merged.jpg, before = evidence/day/districts/before/).
  - Peaks: High 336,071 prims / 332 draws; Low 162,804 / 206.
  - The race-start main frame barely changes, because the first houses stand at s=709. The houses show in the spot frames (s=1630/1880/2230).
- Review: the houses clearly change the street. Still far from the concept: no lit open workshops, and the laundry reads flat and bright at night. The UV trim sheet still needs a MaterialLibrary hookup.
## Session 2026-12-07 (evening): Taksim dressing round (crowd near band, garlands, flags, floodlit vistas)
- Base: day/premium-push b5fb1c93 (fast-forward).
- Crowd: High/Medium add a near-band layer (drawn to 60 m) with 40 % shop-front groups of 2-3; High 7860 people in 52 chunks, Low unchanged 1820 / 26.
- taksim_dressing.gd (+ taksim_card.gdshader, taksim_vista.gdshader): 31 lit ornament garland cards High / 19 Low (rosettes, scrolls, tulip; drawn by make_dressing_cards.py) facade to facade, half way between the bulb festoons on the avenue, every 25 m elsewhere (Low every second); 38 flags of Turkey on wall poles every 40 m above the blade signs; both vista landmarks moved out of the layout (vista_sites.json) into the node with a warm night floodlight wash and lit lamps.
- Evidence: evidence/district_quality_20261207/before_after/taksim_dressing/ (concept | before b5fb1c93 | after; day/sunset/night x High desktop + Low --phone-profile, chase + 4 cameras), all sidecars lighting_valid true, RTX 5060 Ti. Chase single frame worst case: High night 291 draws / 285k prims, Low day 160 / 200k (budget 450k/500, 230k/250).
- Tests: taksim_crowd 2/0 (min road gap 0.62 m, flags never over the road).

## Session 2026-12-07 (device-perf, plan Track F1-F3), branch claude/device-perf-92f7ad, not pushed
- `094fab1b` F1 perf card (TestFlight builds): mean/p95/p99, share of frames over 20 ms, fps of each full minute (min20),
  longest frame after GO, app and video memory with peaks, iOS memory warnings, preset, device and iOS version, pass-line
  verdict; the final card stays up as "LAST RACE" for the photo. Thermal: Godot 4.7.2 has no API, card says "thermal n/a"
  plus the first-to-last minute fps drift. build-ios.yml now gives the iOS export the "testflight" feature: before this,
  no CI build had it, so the card was off by default in every TestFlight build.
- `34ef20b2` F2 memory diet: reflection_count 64 -> 48 (largest track 43 probes), reflection_size.mobile 128 pinned
  (project.godot, lead-owned, two lines); Low halves the root positional shadow atlas; 230 of 239 lossless 3D textures VRAM
  compressed (tools/texture_diet.py), the nine owner near-camera textures of 5110e4ec stay lossless (the commit message's
  "345 files" is wrong: 239). New gate test_memory_diet.
- `643e40a6` F3: the race mirror was already High only; new test that the lite studio (garage/menu on Low) has no mirror.
- `87d8d8e2` TestFlight checklist text for the card. `0dc55265` evidence, `evidence/device_perf/F2_F3_2026-12-07.md`
  (RTX 5060 Ti desktop, not iPhone): RenderDoc hero studio atlas 392.5 -> 294.4 MB, positional shadow 32 -> 8 MB (Low);
  harness video memory Bogaz High 828.7 -> 725.1 MB (night). Bogaz Low launch: draws <= 226 / 230 in all runs; primitives
  over 230,000 in 1 of 5 runs (230,376); base code shows the same spread (229,789), so the budget is not held in every run.
- Golden compare: Bogaz day/sunset/night RANGE_BROKEN from content merged since the goldens (HUD, camera, lighting), not
  from this branch; re-baseline is a lead/owner step.
- Local headless (Windows): perf_card 14, memory_diet 6, perf_presets 6, settings_features 6, ui_settings 5, race_scene 17,
  detail_profile 8, mobile_readiness 15, car_materials 16: 93 tests, 0 failed. Full suite: CI after push.
## Session 2026-12-07: audio ear check (Track E)
- **Owner ear approval (2026-12-07): all 36 ear-check items and the in-game mix marked keep.** No E2 fixes needed.
- `37b2d652` `tools/audio_synth/ear_kit.py` builds `evidence/audio/ear_check/` (36 MP3s, ~7.5 min, `ear_check.m3u`,
  README); keep/fix table in BLOCKERS.md "Audio ear check". MusicPlayer mutes Master on mobile interruption
  (APPLICATION_PAUSED / FOCUS_OUT, unmutes on RESUMED / FOCUS_IN); iOS session category stays Godot's default Ambient
  (obeys the silent switch). Music/SFX/engine/UI sliders and the -2 dB master limiter already existed.
- Tests (headless, desktop, --only audio, mobile_readiness, settings sets): 84 tests, 0 failed.
- Open: no dedicated street ambience bed (wind, rain, road noise only); owner kept it as is.

## Session 2026-12-07 (later): hero car 2, Kestrel Strike = Aerovane Raze (Firestorm redesign)
- `4eb46091` Kestrel Strike rebuilt from "Modern Sport Car 3D Concept - Firestorm Inferno" (jojoclaim, CC BY 4.0,
  owner-approved download) and redesigned into an original car in Blender
  (`assets_src/vehicles/redesign_firestorm/redesign.py`, wheels in `wheels.py`): front light blade, ducktail, rear light
  bar and claw lamps, side and front intakes, splitter, bonnet vents, slatted engine cover, new wheels and brakes,
  AEROVANE wordmark and chevron badges, simple interior; the author's wing, lamps, exhausts and logo are gone. Every
  step edits the sub-D cage, so the surfaces still come out of Catmull-Clark. Licence rows, credits and evidence updated.
- Paint surface, second commit (this entry): official gates on the shipped LOD0, noise p99 26.0 -> 5.0 deg (gate 9),
  disagreement 14.3 -> 0.0 (gate 12), LOD0 66,186 tris (gate 90k). Moved to CARS_FIXED. Root cause by per-vertex
  probing: all of the worst 1% sat on the paint boundary (interior p99 2.6). Three fixes, each measured:
  1. Geometry (`panel_edges` in redesign.py): the inward flange strip of every panel becomes the gasket (the dark gap
     seen between panels), the fold edge trades its 3 cm weighted bevel for a full crease, and one support loop runs
     beside each fold, so the paint runs flat into a crisp edge. 15.3 -> 12.0. (Swinging tucked fold vertices out was
     tried and dropped: 12.9 -> 12.7 for moves up to 43 mm.)
  2. Pipeline weld (`prepare_vehicle.py`): with `merge_vertices` the bucket now keys vertices by position inside each
     source object, because the importer left UV-seam copies apart (93 of the worst 134). 12.0 -> 9.8.
  3. `paint_unify_deg` (new config key, off by default, 30 on kestrel_strike): at each welded point, corner normals
     within 30 deg of a group seed share one mean; the 40 deg smoothing test is per face, so three faces round one
     point could end 5-30 deg apart on one panel and split the point. 9.8 -> 5.0.
  Other `merge_vertices` cars (bosfor_vali, kestrel_lynx, kestrel_revenant, noctra_azure, noctra_regent) pick up fix 2
  on their next rebuild only; their shipped files are unchanged.
- Evidence (frames untracked, sidecars tracked): `evidence/screens/hero_car/kestrel_strike/` before/after, studio
  `car_studio_paint5`, same cameras, 1920x1080, preset high, RTX 5060 Ti desktop, lighting_valid true. Local: 114 car
  tests 0 failed; asset manifest 1526 records, 0 failing. Full suite: CI.
- PR #16 and #17 are merged (main = 08bc2379), so this work needs its own branch and PR against main.
- Studio split the same day: city-quality (lead: shared kits, Arden Bay, Galata, Bogaz, Maslak, Ortakoy pilot),
  district-taksim, district-nisantasi, district-dolapdere, district-yildirim, gameplay-race; each on its own branch,
  capture lock `C:\Users\berk\car race\.capture.lock`, nothing pushed without the owner. The owner's district reference
  photos (Galata, Taksim, Maslak, Nisantasi, Dolapdere, Yildirim) were passed on as the quality bar, mood only.
## Session 2026-12-07 (later): city quality, city lead (city_01, Galata, Bogaz/Ortakoy, Maslak)
Branch claude/city-quality-09fa64. Round 1 is commit a13fad45: damp road reflects only lights, dressed party walls, olive street trees. Rounds 3-5 are commit e77dea83.
- Ortakoy night (owner reference, mood only): the far mosque is now floodlit gold (it was pale cream). The bridge has a white lamp row on the deck fascia (the parapet hid the old row) and red cable lights (they were violet). The Bogaz night sky is deep blue (it was near black). The near landmark mosque gets a gold night albedo, a flood up to 30 m and a lit dome.
- Galata: the cobbles (M_Cobble) now use the wet road shader at 0.45 of the asphalt mirror and puddles (SETT_REFLECTION). A full mirror blew the lane white.
- Maslak and city_01 towers: the curtain wall reflects the sky above 7-10 m (glass_reflect 0.85), with no photo relief there. On the shop floor it read as warped chrome.
- Evidence: evidence/district_quality_20261207 (scorecard with the 6 reference points, capture_matrix.csv, before/after JPGs, golden reports, blockers). Frames: evidence/screens/city_quality/{before,final,low_before,final_low} (PNG local only, sidecars committed).
- Render block: High = RTX 5060 Ti discrete, mobile, msaa 2, scale 1.0, 1920x1061, lighting_valid true. Low = phone_profile true, msaa 0, aniso 4, lighting_valid true.
- Budget, one frame, desktop: Bogaz night High 260 draws / 358k prims, Low 206 / 202k (limit 230 / 230k). Galata Low 157 / 147k. Maslak Low 117 / 136k. City Low 148 / 128k.
- Golden compare: Bogaz and Galata tod frames are RANGE_BROKEN before and after (the car region since the 12-04 framing; the Bogaz sky was lifted on purpose). The goldens are unchanged.
- Tests: 125/0 (world, landmark, far scenery, district and race scene tests; evidence/district_quality_20261207/tests_final.log).
- Still weak: the water streaks do not run toward the camera; no people or boats on the quay; Maslak blue hour and light trails; no full-lap or iPhone numbers.
## Session 2026-12-07 (later): Dolapdere district pass (branch claude/district-dolapdere-75ea05)
- `f16cddfe` Low preset (LOD1, 35-110 m) of the nine bld_dd_* blocks: real reveals (windows 15 cm, doors 22, shops 32)
  with jambs, heads, sills, lintels; shutters 14 cm in with rails, bottom bar and ribs (were 2 cm). LOD0 identical,
  every lod1_ok true. Dolapdere material_looks: soot-darkened, desaturated brick (incl. M_Plaster_Apt_Faded), grime and
  run-off streaks up on brick, concrete and plaster.
- `ca29df07` Same LOD1 relief in the shared build_apt (bld_apt_*; city lead approved, single writer); Dolapdere overcast
  day in time_of_day TRACK_HOURS (city lead approved); night fill 1.5 -> 2.2, moon 0.3 -> 0.5. test_dolapdere_kit's
  bld_apt_a1 LOD1 pin 984 -> 1420 (intended; LOD0 and width still pinned).
- Evidence: evidence/district_dolapdere/before_after (before 4eb46091 vs after3, same cameras: race shot at 10 s, facade,
  three spots; High and Low, day and night), evidence/district_quality_20261207/kit_lod1 (Yildirim, Nisantasi day
  before/after), capture_matrix/dolapdere.csv. RTX 5060 Ti desktop profile; every sidecar lighting_valid true.
  Low day 10 s: 178,720 -> 176,298 prims, 174 -> 171 draws; Low night 163,960 -> 166,998 / 167 -> 167 (cap 230k/230).
  High day 310,832 -> 255,517 / 243 -> 237. Golden tripwire against the before frames (no Dolapdere project golden):
  10 of 16 range broken, mostly sky (blue -> overcast, intended); pictures reviewed.
- Owner reference (2026-12-07), checked on the after3 frames: overcast daylight yes; roll-down shutters yes (LOD0 close,
  now with depth on Low LOD1); narrow street and rough cracked asphalt yes (unchanged); workshops partly (first row is
  248 of 323 Dolapdere blocks, but the yellow stone/apartman blocks still dominate the race shot); weathered walls
  partly (darker brick and streaks, flaking patches only on g3/peel blocks).
- NOT RUN: phone-profile Low, lap-wide benchmark, sunset, iPhone. The 14 package GLBs (1.5k tris) were not shipped:
  weaker than the bld_* LOD0; only the method (window/shutter depth) was reused.
## Session 2026-12-07 (later): Taksim pilot P3 crowd + P4 vista (concept parity plan)
- Merged day/premium-push (747c1962); Taksim kit conflicts resolved to the premium-push builds of bld_tk_a1..c2, Taksim bld_tk_a4..a6 kept.
- P3 crowd: game/world/istanbul_taksim/taksim_crowd.gd + taksim_crowd.gdshader. The eight rigged vinish.dev people already in the project (CC BY 4.0, credited) rendered in Blender 5.3 to a 2048 x 2048 atlas, 8 angles x (6 walk + 2 idle) frames (build_crowd_cards.py, pack_crowd_atlas.py). Cylindrical billboard cards, walkers slide along the sidewalk with stride-synced frames and dither out at the loop ends. 2775 people High / 1820 Low in 26 MultiMesh chunks (range 150 m High, 75 m Low), no shadows. Every person and both walk ends stay >= 0.6 m outside the road (test_taksim_crowd: min gap 0.62 m).
- P4 vista: build_vista.py (original round stone tower 66 m, square clock tower 53 m, about 1.9k tris each), apply_vista.py places them as skyline props where a footprint ray-march shows they clear the roofs: clock tower closes the outbound run (s 240-780), the round tower closes the return run (s 1440-1800).
- Evidence: evidence/district_quality_20261207/before_after/taksim_p3p4/ (concept | before 747c1962 | after, day/night x High desktop + Low --phone-profile, chase + 4 cameras), sidecars all lighting_valid true, RTX 5060 Ti. Chase single frame: Low night 182/185373 -> 186/186289 draws/prims, High night 290/292836 -> 286/303042. Lap peak, GPU ms and iPhone: NOT RUN.
- Tests: taksim_crowd 2/0, taksim_square 4/0, district_taksim 2/0, istanbul_kit_families 5/0, city_catalog 6/0, mobile_readiness 15/0.
- Open: at night the landmarks read only as dim silhouettes (needs floodlighting, P2 lane); crowd uses one clothing set per model (8 looks).

## Session 2026-12-07: Taksim district pilot (branch claude/district-taksim-7963cb)
- 160f6ef4: Taksim LOD1 window depth (heads/sills), stocked shop rooms, three own blocks bld_tk_a4/a5/a6 replace the Yildirim apartman (73 instances). LOD0 4718..9437 tris, LOD1/LOD0 <= 0.30.
- 4433cbd0 + 61b5f187: 24 festoon light strings across Cumhuriyet Caddesi (Low-visible), Taksim-only facade palette (sage, rose, ochre, white stone, graphite), red heritage tram on the square.
- caddcd83: impostor atlases a4-a6 VRAM-compressed; ship_modular.py writes .import for new atlases.
- Evidence: evidence/district_quality_20261207/before_after/taksim/ (4eb46091 vs caddcd83, same cameras, day/sunset/night x High desktop + Low --phone-profile, 5 cameras each), capture_matrix/taksim.csv. All sidecars lighting_valid true, RTX 5060 Ti.
- Chase frame counts (single frame, not lap peak): Low phone day 169/186919 -> 172/188647, night 168/184299 -> 170/185907; High day 279/302235 -> 283/314271. Lap-wide peak, GPU/CPU ms and iPhone: NOT RUN. No Taksim golden in manifest.
- Tests: taksim, taksim_square, kit_families, district_taksim, district_identity, city_catalog 28/0; memory_diet, mobile_readiness 20/0.
- Open: tram sits on the square, not in the race lane; no avenue rails; a red box prop at the kerb is not Taksim-owned (city-quality).
## Session 2026-12-07 (later): gameplay, race start / gear readout / AI (branch claude/gameplay-race-19e548)
Scorecard items: player 4th-5th at 10 s; gear 1 at 89 km/h in yildirim_night_low; CI behind head.
- `64756621` Gear readout: the HUD and the shift logic were right. noctra_sable's 1st gear (3.3 x 3.2457) really ran to
  91 km/h, and the autopilot came out of a slow corner in it. 1st 3.3 -> 4.0, 2nd 2.3 -> 2.65 (shift at 75 / 113 km/h,
  was 91 / 130); 3rd-6th unchanged (spec change: `game/vehicles/specs/noctra_sable.tres` gear_ratios only).
  0-100 3.83 s (band 3.6-4.4), top speed 286 km/h. test_vehicle: first upshift < 80 km/h; test_race_start_districts:
  no tick above 80 km/h reads gear 1 on six tracks.
- `5cd055ff` Root cause of the bad start: AIDriver held the grid lane only if `_go_s < 0`, but on Bogaz, Dolapdere,
  Taksim and Nisantasi the painted line is off progress 0. Nobody held a lane at GO, both grid columns steered for the
  racing line and merged. Rivals touched at 2-3 s; the autopilot braked 44 -> 25 km/h for the car in the other column.
  Now `_go_s - Track.get_finish_s()`. test_grid_hold (Dolapdere): it fails on the old line, and the worst lane drift is now 0.04 m.
- `c3cca541` Perfect start, same rule for every car: throttle pressed no earlier than 1.25 s before GO (the red lamp) gives
  1.3x drive for 1.6 s; held from earlier is a plain launch. HUD: "THROTTLE NOW" on the red lamp, "PERFECT START" flash.
  Rivals keep their reaction/wheelspin variance and press nothing on the grid; the autopilot presses on the red lamp.
  Gain: +13.3 km/h at 2 s (67.4 vs 54.1, test_launch_start).
- `13a466c6` AI nitro: it was held back behind any car in follow range, also one pulling away (the stand-in sat on a full
  charge for 10 s on Nisantasi). test_race_start_districts: real RaceScene, autopilot 0.97 from 4th, top 3 at 10 s.
- `2112cb01` race_start_probe: all 8 tracks, player gear, grid lateral, AI quality (stuck, resets, wall hits, edge riding).

Measured (headless race_start_probe, night, 5 mixed rivals, start 4th; `evidence/race_start/gameplay_before|after*`):

| place at 10 s | bogaz | city | dolapdere | galata | maslak | nisantasi | taksim | yildirim |
|---|---|---|---|---|---|---|---|---|
| before (4eb46091), autopilot 0.97 | 5 | 3 | 4 | 2 | 3 | 4 | 4 | 2 (gear 1 at 91 km/h) |
| after (13a466c6), autopilot 0.97 | 1 | 1 | 3 | 2 | 2 | 4 (0.05 s behind 3rd) | 2 | 2 (gear 2 at 94 km/h) |
| after, autopilot 0.85 | 2 | 3 | 3 | 2 | 3 | 4 | 3 | 2 |

AI quality, 90 s per track, all 48 cars (`evidence/race_start/gameplay_ai90`): 0 stuck recoveries and 0 resets on all
8 tracks. Wall hits: bogaz 3, dolapdere 3, nisantasi 6, others 0-1. Seconds with the car centre within 1.2 m of the road
edge above 30 km/h (all cars together): nisantasi 39, dolapdere 27, taksim 24, bogaz 23. Not fixed: the metric also counts
apex lines that use the full width, and it needs a replay look before anything is tuned.

Tests: full suite 1164 / 0 failed locally on 13a466c6 (Windows, headless). Not pushed (owner decision), so there is no
GitHub CI run for this branch; main 08bc2379 was green (run 47805599686).
Open: Nisantasi is 4th at 10 s (wheel to wheel with 3rd); edge-riding look; no GPU capture of the new start (headless only).
Incident: at about 15:25 a `taskkill /IM Godot...` from this session also stopped two Godot processes of other sessions.
## Session 2026-12-07 (later): Yildirim district look pass (branch claude/district-yildirim-87f3d5)
- Scope: Yildirim only. `istanbul_yildirim.tscn` material_looks, fog and Low LOD0, plus a new
  `world/istanbul_yildirim/yildirim_street_life.gd`. Shared kits, materials, the TOD code, cars and gameplay are not touched.
- Walls: each apartment plaster gets its own CC0 set from the repo instead of one white plaster under six tints, with
  normal 1.6 and grime. Windows: lit rooms warmer and dimmer, glass darker, 42% lit (was 58%). Shop windows draw full
  rooms. Far impostors darker. Night fog 90-440 m. Low LOD0 35 -> 50 m.
- Street life: 45 people from the licensed crowd kit (CC BY, already credited) by shop signs, 27 laundry lines 7-12 m
  over the street, 7 planters. Test `test_yildirim_street_life`.
- Budget, phone profile, Low, 22 harness frames, desktop RTX 5060 Ti (not an iPhone): worst 197,471 prims / 205 draws,
  cap 230k / 230. `test_detail_profile` PHONE_LOW_YILDIRIM lod0 50 m.
- Frames (sidecars lighting_valid true): `evidence/district_yildirim/before` (4eb46091, night and day, High and Low) and
  `after/` at the same cameras. The manifest has no Yildirim golden frame, so golden_compare was not run.
- Solo `tod_tracks --tracks=yildirim`: exit 0. The exit-139 crash after galata did not reproduce on its own.
- Tests: test_detail_profile 8/0, test_yildirim_street_life 1/0, test_district_yildirim 5/0, test_istanbul_yildirim 6/0.
- Still open (against the owner's reference): shop windows still read as rows of squares on Low at 20-40 m, roofs
  unchanged (kit: district-dolapdere owns the bld_apt rebuild), no plants on balconies, LOD1 windows flat past 50 m.
- Commits: 834791bd, 8c860638.
## Session 2026-12-07 (later): Nisantasi district pass (branch claude/district-nisantasi-04179e, not pushed)
- `84d98058` Nisantasi-only LOD1 relief variants `bld_ns_<v>r` (a1-a4, b1, b2, s1; Galata keeps the shared `bld_ns_*`):
  street faces get jambs, lintels, sills and head soffits on LOD1, which Low sees from 35 m (LOD1 <= 30% of LOD0,
  0.08-0.29). Built by `assets_src/world/istanbul_nisantasi/build_ns_relief.py`, shipped by `ship_ns_relief.py`
  (layout remap of 316 blocks, catalog + manifest records). New capture scenario `nisantasi_gate` (7 cameras, day/night).
- `8e121a6b` `shop_light.gd`: warm light pools on the pavement and a facade wash above each shopfront at night
  (two MultiMeshes, glow_pool shader, off by day). Impostor .import files now VRAM-compressed (tk_a1 settings).
- `f004e254` LOD1 shop rooms read as lit stocked rooms (warm dim walls, brighter interior card) instead of flat
  peach glass. Before (4eb46091) / after frames at the same cameras: `evidence/screens/nisantasi_before|after/`, Low and High.
- Render (sidecar): RTX 5060 Ti desktop, mobile renderer, lighting_valid true; Low scale 0.67 MSAA 0, High scale 1.0 MSAA 2.
  Low draw calls after: 80-220 (before 79-218, budget 250); primitives +5-7k. Desktop numbers, not iPhone.
- Tests: test_memory_diet, test_mobile_readiness, test_istanbul_nisantasi, test_district_nisantasi,
  test_istanbul_kit_families, test_galata_identity, test_world_materials pass; asset_factory validate 0 failing.
- Golden compare (galata tod_tracks, the only district sharing bld_ns): 3 RANGE_BROKEN (car/road/city luma). Side-by-side
  shows the cause is drift since the 2026-12-02 golden (different car spot in the race, new HUD, brighter street
  light), not this branch: Galata still loads the shared bld_ns_*, the catalog only gained the *r entries.
  Report in evidence/tmp/golden_compare_nisantasi/ (untracked).
- Open: no Nisantasi golden frame in the manifest yet; day shop rooms read a little dark; far blocks are still impostors.

## Session 2026-12-07 (night): Belle Epoque kit shipped into Nisantasi, Beyoglu set for Taksim (same branch, not pushed)
- `5114af72` `2801d64e` `8f2fc8e0` kit in `assets_src/world/istanbul_nisantasi/belle_epoque/` (Blender 5.3): 2K baked trim
  sheet, modular facade family, vertex colour = tint x AO x grime (A = baked uplight wash), LOD1 20-29 %, baked impostors.
- `83a95df1` `ship_kit.py`: 6 Nisantasi variants replace bld_ns_a1r..b2r (LOD0 5-8.8k tris). `ns_kit.gd` swaps the
  builder's first-row and second-row blocks after the build (colliders, occluders untouched); `ns_facade.gdshader` reads
  COLOR (RGB bake, A = night wash). `ship_beyoglu.py`: 5 Beyoglu variants (5-6 upper floors, arches, corbels, scroll
  railing and flower alpha cards, rose tint), LOD0 5.9-8.6k, LOD1 26-29 %, in `game/assets/.../kit/beyoglu/` (not placed).
- `fbe756e1` merged origin/day/premium-push 0cd37dd5 (PR #18, Dolapdere, Yildirim), no conflicts.
- `056c2aac` far impostors use the builder's far-LOD MultiMeshes (12 batches) instead of a node per building: Low
  bronz_run 261 -> 189 draws. Stone darker at night (0.62) and sunset (0.82). 33 GLBs + textures in ASSET_MANIFEST.
- Frames `evidence/screens/nisantasi_kit/` (nisantasi_gate, night + sunset, High + Low, after the merge). Render sidecar:
  RTX 5060 Ti desktop, mobile renderer, lighting_valid true. High max 429 draws / 413k primitives (grid overview), street
  runs <= 395 / 294k (budget 500 / 450k). Low max 193 / 185k (budget 250 / 230k). Desktop numbers, not iPhone.
- Tests (after merge): test_district_nisantasi, test_istanbul_nisantasi, test_nisantasi_landmark, test_istanbul_kit_families,
  test_world_materials pass; 2 fail from merged files, not this kit: test_memory_diet (41 lossless interiors/*.png),
  test_mobile_readiness impostor atlases (bld_ddh_*, bld_yd_* size_limit 0). asset_factory validate 1658 records, 0 failing.
- Open: Low night run frames show the pause menu (the off-screen window loses focus and the merged background-pause
  fires); old projecting blade signs (street_fronts) poke through the new balconies; no trees/bollards/people as in the
  concept; mannequins still read as cones; Beyoglu set not yet placed on Taksim (lead).

## Session 2026-12-07 (later): first RenderDoc GPU capture (hero car studio)
- RenderDoc 1.47 portable (MIT, owner-approved) in `C:\Users\berk\tools\renderdoc`, outside the repo. Vulkan layer not
  registered system-wide (needs admin): the game is launched with `VK_LAYER_PATH` + `VK_INSTANCE_LAYERS` instead.
  Two gotchas: the Python API has no `GetDefaultCaptureOptions` (use `rd.CaptureOptions()`), and
  `Godot_..._console.exe` is only a launcher, so inject into `Godot_v4.7.2-stable_win64.exe` itself.
- Frame: `car_studio_paint5 --car=kestrel_revenant`, captured right after the `red_rear` shot (rear view), Vulkan,
  Mobile renderer, preset high, 1920x1061, MSAA 2. Desktop RTX 5060 Ti numbers, not iPhone numbers.
  Summary: `evidence/renderdoc/hero_studio_kestrel_revenant_summary.json`; backbuffer PNG (untracked) in
  `evidence/screens/renderdoc/`, looked at: correct studio frame. The .rdc (245 MB) stays in `C:\Users\berk\tools\renderdoc_captures`.
- Numbers: 111 draws, 7 dispatches, 30 copies/resolves, 57 pipelines, 199k triangles submitted over all passes,
  GPU time (sum of per-event durations) 1.34 ms. Texture memory 697 MB, buffers 45 MB.
- Findings:
  - Biggest GPU item: one 2-triangle full-screen draw into the main HDR target, 0.31 ms (23% of the frame), likely the
    sky/background pass. The car body (30k-tri draw) costs 0.12 ms.
  - Each car mesh is drawn about 4 times: two depth-only passes (shadow + depth), the planar floor mirror
    (1172x648 RGBA16F target) and the main pass. The mirror is the biggest repeat cost to watch on the phone.
  - Memory: a 768x768 x 64-layer x 8-mip RGBA16F array is 392 MB, over half of all texture memory. Likely the
    reflection-probe atlas (not set in project.godot, so engine defaults). Next step: confirm its source and size it
    down for mobile. Also a 4096x4096 D16 directional shadow map (32 MB) and a 640x640 x 8-layer radiance array (36 MB).
  - Godot emits no debug markers in this build, so pass groups are inferred from render targets, not labels.

## Session 2026-12-07 (later): hero car, Kestrel Revenant
- `6d2be2d9` Kestrel Revenant rebuilt from "Fictional supercar - V12 Goblin" (ollitei, CC BY 4.0; owner-approved download).
  Official paint gates on the shipped LOD0: noise p99 18.2 -> 8.1 deg (gate 9), disagreement 12.4 -> 0.6 (gate 12);
  LOD0 86,873 tris (gate 90k). Moved to CARS_FIXED. Root cause found by per-vertex probing: one-triangle chamfer strips
  along the source's creases (normal tuning stalled at 13.6; a bevel pass made it worse, 17.5). Fix is geometry:
  `assets_src/pipeline/split_atlas.py` joins the shell into quads, one Catmull-Clark level (creases over 40 deg kept),
  collapse to 60k tris; plus face-weighted normals at crease slivers (`paint_minor_share`, off for other cars).
- Spec: rear wheel kept at 0.382 m (scale 4.85 m), wheelbase 2.88 -> 2.776, front radius 0.365, body box 4.8 m.
  Tail-pipe flames at the Goblin's high hex pipes (per-car 0.72 m in the test table; the global 0.6 m limit stays).
- Evidence (frames untracked, sidecars tracked): `evidence/screens/hero_car/kestrel_revenant/` studio before/after,
  same camera, 1920x1080, high preset, RTX 5060 Ti desktop, lighting_valid true; Cycles zebra old vs new
  (tools/zebra_check.py). Local: 108 car tests 0 failed. Full suite: CI.
- Not done yet: RenderDoc GPU capture (not installed, needs owner approval), Ortakoy night before/after, the other
  cars, the author's fictional badge relief on the nose and tail is still on the model.

## Session 2026-12-07: PR #16 finishing pass (review of waves 10-12)
- Waves 8-12 (2026-12-06, heads `005c3c75` .. `d193eb98`) were not recorded here; the PR #16 description holds
  their numbers and HANDOVER.md section 1 now lists them per wave.
- `05696e2b` CI import errors fixed at the cause: eight roughness/ARM JPEGs inside six GLBs (Garraf hills and five
  Poly Haven props) carried an lcms ICC profile that Godot 4.7.2's libjpeg-turbo loader rejects, so those maps were
  never loaded. `tools/glb_strip_icc.py` renames the APP2 segment to COM in place (pixels identical); the props
  pipeline calls it after export. All 808 game GLBs scanned: only these six had it. Local import: 0 image errors.
- `58e0f22b` independent review (three reviewers: AI/driving, camera/audio, UI/world/vehicles), fixed after checking:
  camera G lean read velocity with the forward part doubled (now yaw rate x forward speed); brake pitch tilted the
  view up (now dives; no throttle squat, it broke the 12 deg framing test); AI defence cover flickered between
  curvature 0.006 and 0.008; `_p_mistake` clamped; HUD retry kept the last race's readout cache and place flash.
  New tests: G lean, brake dive; the wave 11 feel test now checks 120 km/h was reached.
- Local (Windows desktop, CPU headless): camera 27/0, AI + HUD suites 57/0, wave 11 feel 4/0. Full suite: CI.
- Review findings not fixed (need a GPU capture or a design call): Galata window glass quad may face into the wall
  (`galata_trim.gd:192`, depends on cull mode); roof-kit cells fade by the 120 m cell centre, not the nearest piece
  (`street_detail.gd:171`); the V6 "lost its turbo" claim in `849c4c6d` is wrong (only the overrun rate used
  `engine_index`); audio blip and V6 wiring tests are weak; UI countdown layout test uses a fixed numeral size.
- Evidence frames moved out of git (owner decision): 3,821 PNG/JPG, 3.2 GB, into release `evidence-frames-2026-12-07`
  (4 zips, SHA256SUMS.txt); `evidence/screens/FRAMES_INDEX.json` maps path to zip; `.gitignore` keeps new frames out.
  History still holds them (repo ~11 GB on GitHub until a history rewrite). Open: no iPhone numbers (B2).

## Session 2026-12-06: integration \subq/premium-final-production\
- Integrated wave7/qa (asset manifest hashes), wave7/gameplay (guard-rail scrub, far-shore crown dome), wave7/env (Bogaz storefront LOD, facade depth, per-house variety), wave7/vehicle-fix (LOD0 body normal seams repaired in Blender: >60 deg 471 -> 298, 30-60 deg 1325 -> 510; 86,714 tris, 9 draws, 12 materials, bbox unchanged) and wave7/audio (V8 loops from the real CC0 recording: half-order +14.9 dB vs -8.25, centroid 109 vs 458 Hz, firing cv 0.56 vs 0.16, sweep click 0.17 -> 0.043; AudioLib.REAL_OVERRIDES falls back to the synth loops).
- Perf test contract: Low far-shore crown 7 -> 5 triangles (one 5-sided dome on every preset, High stays 15).
- Full suite on the integrated tree: **1110 tests, 0 failed** (before the audio loader change); audio suites after it: 56 tests, 0 failed.
- Bogaz car_launch budget, phone profile, 12 s: Low **228,306** / 230,000, High **381,491** / 450,000.
- Not human-approved: driving feel and engine realism still need the owner's play-test; iPhone numbers are unmeasured.

## 2026-12-04 night: art, garage and regression fixes merged
- `1b81ae3d` wave4/art: one-pass race paint (mirror on Low too), per-house Bogaz facade variants, Codex lamp pools,
  glossy garage plate. Bogaz car_launch after the merge (director, phone profile): Low 229,550 / 230,000, High
  386,525 / 450,000 (was 428,733).
- `864d69d8` wave5/garage: concrete-and-glass showroom per the owner's reference (wall sign, red light column,
  mezzanine, skyline window, softboxes, satin stage with red ring), larger car; merged frame
  `evidence/screens/garage_wave5/merged_overview_high_1920x1080.jpg`. Garage Low 114k / 203 draws, High 145k / 247.
- `9ff24cee` wave5/regfix: the yaw cap and centred damper stay off 0.4 s after a body contact (a 286 km/h head-on hit
  tunnelled the city wall), drift exit push 0.7 to 1.1 s (Vela exit gap 5.1 to 3.5 %), AI passes slow traffic in
  hairpins (worst crawl 5.5 to 2.2 s).
- Full suite on `9ff24cee`: **1101 tests, 0 failed**.
- Windows test build from `9ff24cee`: `build/windows_9ff24cee/` (local, not committed, not uploaded): start with
  `Oyna.bat` (pack + Godot binary); the unsigned exe is blocked by Smart App Control. Headless smoke test exit 0.
- Running: wave6/night (historical night shopfronts and signs, refs 01/06/10), wave6/hud (compact phone HUD, touch
  buttons off the car, ₺ wallet, Sahip, settings icon).

## Session 2026-12-04 (evening): waves 3-5 on `prod/premium-slice`
- Wave 3: `7f2a9cd2` garage/UI phone fit and quiet touch pads; `424fed3d` Bogaz facade window grid, crisper billboards,
  wetter Low road; camera/roster `2da1e91b` (medium chase lens 42-52 deg, car 0.37-0.40 of the frame width, whole car in
  view; the agent's 31 deg lens was rejected because it cropped the tail) and rival grids skip vintage cars.
- QA on `21825889`: 54.0/100 (`evidence/qa/prod-premium-slice_2026-12-04.md`).
- Wave 4: `ed3383d7` physics (lane change at 240 km/h 17.8 to 25.8 m, overshoot 1.24 kept, Codex gear/reset/resistance
  fixes); `e44ca75d` audio v3 (loops shaped toward CC0/CC BY recordings used as spectral references only, turbo model on
  the V6, shift clunks, overrun pops, road/tyre layers, street reverb; not listened to by a person);
  `ef18a5dc` race start (player mid-grid, per-rival launch variance, rubber band cut to 2-3 %, mosque hall sliced for
  culling). Bogaz launch, phone profile, measured by the director: Low 229,550 (budget 230,000), High 428,733 (450,000).
- Wave 5: `c6673dc0` per-class telemetry (hatch, muscle, hypercar), bosfor_serce steering, hit position fix.
- Rejected for production: `wip/lod-cap` (forced near rivals to lower LODs; met the budget but lowered visible quality).
- Owner reference pack stored unchanged in `docs/art/reference_pack_2026-12-04/` (`f6341e58`).
- Worktree cleanup: 56 worktrees saved to branches and release `worktree-archive-2026-12-04`, 294 GB freed
  (`docs/ops/WORKTREE_CLEANUP_2026-12-04.md`).
- Full suite on `c6673dc0`: 1098 tests, 3 failed. Bisected: `test_exit_push` (Vela drift exit 5.1 % slower) and
  `test_wall_head_on_tracks` city (1 of 24 head-on hits passes the wall) from merge `31b0e903` (yaw cap and centred
  damping); `test_barcelona_eixample` traffic sprint from `ef18a5dc` (a rival follows a slow traffic car at 13-18 km/h
  for 6 s instead of passing). Fix in progress on `wave5/regfix`. Lesson: run the full suite before merging physics.
- Running: `wave4/art` (car paint, facades, Codex Bogaz lighting), `wave5/garage` (premium showroom per the reference).
## Session 2026-12-04 (evening): wave 4 art. Branch wave4/art (from `ed3383d7`)
Evidence: `evidence/screens/art_wave4/README.md` (before/after High and Low, race and garage, render blocks, budgets).
- Car paint is one ShaderMaterial in the race (`shaders/car_paint.gdshader`, `CarMaterials.layer_paint`): candy depth, clear
  coat, rim sheen, rain beads and the street mirror in the paint's own pass. Low has the mirror now; High launch peak
  546,725 -> 480,149 primitives (second body pass gone). Metallic flake is built and off (sandpaper at garage distance).
- Bogaz facades: per-house id in UV2 (`photo_fronts.gd` ID_BUCKETS), `photo_facade.gdshader` dress_wall rewritten:
  render / brick / timber walls, window module, round arches, shutters, cumba, cornice, shops, per-house lit level.
- Codex lamp-pool lift (`lamp_pool_lift_m` 0.18 Bogaz) and the `--diag-*` tod_tracks switches recovered from
  `origin/rescue/codex-street-player-experience` (that diff was only these four files). Pools exist on Low/Medium only.
- Garage: the turntable plate is a polished graphite stage with the planar floor mirror on Medium/High (plate lifted
  plane, tyres meet their reflection), a dark lit-pad stage on Low.
- Tests: car materials/asset/licensed/lod/vela/bruiser, detail profile, garage*, lamp pools, photo fronts/rows, street fronts,
  world materials, city_01, race scene, mobile readiness: 0 failed. Not run: a full suite, any phone.
- Open: golden garage ranges are RANGE_BROKEN (before and after; the plate is darker than the 11-29 grey disc, owner to
  decide re-baseline); night red is browner than the 11-28 golden; paint shader ALU on a phone is unmeasured.

## Session 2026-12-04 (afternoon): premium slice, wave 1. Branch `prod/premium-slice`
Starts from `84684586` (the five fx/r4 merges on fx/pr14-gpu; that commit was local only and is now pushed as
`integration/r4-merged`). The owner's verdict drives this branch: driving not fun, graphics weak, audio weak.

- `80918943` six specialist agents in `.claude/agents/` (director, physics, audio, art, gameplay, QA).
- `a9954562` engine loops v2: built from the firings (per-cylinder pulses, combustion variance, two-bank exhaust
  pipes, overrun crackle, idle hunt), 2 s seamless loops. Before/after sweeps and a listening guide in
  `evidence/audio/engine_v2/`. **Not listened to by anyone yet.**
- `769442c3` rivals play their own engine family's band loops (two positional voices) instead of the generic loop.
- `a15373f3` handling: the player's steer decides the drift (counter-steer recovers, drift angle servo on the
  player car), sprung visual body sway, telemetry harness. `evidence/handling/TELEMETRY.md`: angle authority -0.3
  to 33.2 deg.
- `76f2f3d3` vertical slice video, Bogaz night, desktop High, real game audio (autopilot driver):
  `evidence/vertical_slice/`.
- Tests: audio and handling sets 0 failed. Full suite: 2 failures (save tests) during a full-disk moment, both pass
  on rerun.
- Disk: `game/.godot` caches in old worktrees removed (regenerated by Godot). A new worktree costs about 7 GB, so
  `%LOCALAPPDATA%\Temp\claude` (14 GB, holds the `pages` worktree) and old `*_appdata` scratch dirs need an
  owner decision.
- Wave 2 running: `wave/physics-turnin` (turn-in overshoot) and `wave/art-hero-car` (hero car look, GPU).

## Session 1 — 2026-11-24
Branch `feature/vertical-slice` (local only; no remote yet).

### Done, with evidence
- Environment: Godot 4.7.2 (official, SHA512 verified, outside the repo), Blender 5.3, Git, gh,
  RTX 5060 Ti. No macOS (iOS build blocked, see BLOCKERS.md).
- Research (public sources, verified): docs/research/01-07, REA_ANALYSIS.md,
  COMPETITOR_ANALYSIS.md, replica/recon.md + features.csv. REA binary tooling deliberately not run
  on competitor games (clean-room).
- Architecture + contracts + headless test runner. 110 tests pass (TEST_RESULTS.md).
- Hero car "Noctra Sable R" (original): body built from lead-authored surface data
  (docs/art/CAR_01_BODY_SURFACE_SPEC.md), LOD0 86k / LOD1 27k / LOD2 6.8k tris, 15 materials,
  generated textures, Cycles renders `assets_src/vehicles/noctra_sable/final/renders/`, in engine
  with clearcoat paint and LOD switching (`evidence/screens/car_studio/`).
  Lead score: geometry 6, materials 6, wheels 7, details 5. Two independent reviews: 4.5 then 6.
- City "Neon Wharf Loop": road (2.2 km), 20 building GLBs with LODs, 43 props, layout (1127
  instances, 178 lights, 37 probes); in engine with material library, MultiMesh props, budgeted
  lights, probes, occluders, track data (`evidence/screens/city_districts/`).
  Neon Strip in engine reads close to the target; downtown towers fixed; underpass, waterfront,
  downtown street level still weak (second look pass running).
- Gameplay: raycast arcade car, drift, nitro, chase camera, touch/keyboard/controller input, AI,
  race manager, HUD, menus (TR/EN), pause, results, save/load, settings presets with dynamic
  resolution, garage with paint/rims/upgrades (`evidence/screens/garage/`).
- FX: wet asphalt + planar reflection, rain, nitro flame, tyre smoke, sparks, speed lines,
  headlights.

### Commits
401e9dc, b1bf219, f48a621, 6b73228, bb6bb04, 80b60f7, 88c5be7, 081f20c, ce807a8, 542671f,
c0c065d (see `git log`).

### Not done / open
- Visual quality gate not passed yet (needs the second look pass and real race captures).
- 6-8 car races on the city track get stuck (root-cause work running).
- No performance numbers for the city yet; none at all for a phone.
- Police pursuit, traffic, career, audio: later milestones (ROADMAP.md).
- No GitHub remote, CI never executed, no export templates, no Windows .exe, no iOS build.

### Later the same session (rounds 2-4 of the quality gate)
- Test runner hardening: crashed tests fail, leaked nodes are freed (root cause of the
  order-dependent failures). 124 tests pass.
- Public repo https://github.com/berkdemirokk/midnight-syndicate (owner decision); cloud CI green
  (logic tests + asset validation on Linux); tools/ci_local.ps1 runs the same locally.
- Engine city look fixed by the lead (glass windows, impostors, paint, ambient, reflections, sign
  overlaps); wet reflections and a car-only fill light in the real race.
- Real 2-lap race with the real car and track, earned nitro shot (flames + speed lines), rewards.
- Per-preset draw-call budgets met on the dev PC (Low 253 / Medium 255 / High 458 vs 250/350/500).
- Quality gate recorded with two review stages in GRAPHICS_BENCHMARK.md: lead 6.25 average,
  not passed for commercial quality.
- Commits up to 53a5fad.

### Session 2 — 2026-11-25 (gate rounds 5-6)
- Pack AI: track-frame car avoidance; lead fix of a recovery deadlock (one car stuck 110 times,
  race never finished). Canonical race tests strict; nitro/grid sweep checks for stuck loops
  (pack contacts are chaotic in Jolt; see docs/design/AI_AND_RACE.md).
- Camera polish (corner look-in, roll, nitro kick, ceiling pull-in, finish orbit).
- Lead rebuilt the car canopy (narrow greenhouse, raked one-piece side window, A-pillar), glass,
  nitro flame, HUD scrim, speed lines.
- Gate round 6: lead average 6.5, independent 5.75 / 5.9. Not passed. 138 tests pass.
- Commits up to ddce0ba.

### Session 2, later — 2026-11-25 (gate rounds 7-9)
- Round 7: race replay with trackside cameras, grid intro, rooftops. Round 8: Arden Civic traffic
  sedan (7 materials, 7000/2500/800 tris) parked along the lap, 115 street dressing props.
- Textures: mipmaps and VRAM compression on every 3D texture, anisotropic road.
- Captures run off-screen without focus (owner complaint about Godot windows popping up).
- Round 9: wet facades, skyline tower silhouettes, gradient night sky, downtown sidewalks and
  shelters, harbour stacks/crane in view, evidence races in candy red.
- PerfProbe fixed to report peak counters: it exposed High over budget on the grid (483k
  primitives), results (646 draws) and finish orbit (577k), and Low races at 280-303 draws (250).
- Gate round 9: lead 6.4, art 6.0, tech 5.7. Not passed. 146 tests pass.
- Round 10 (lighting and rain): per-mesh light budget fixed by splitting over-budget meshes
  (lights dropped 64 -> 4, tunnel lit), downtown/overpass street lamps, car rim light, rain rewrite
  (shelter, road-height ripples, depth falloff, speed slant). Gate: lead 6.4, art 5.75, tech 5.6.
  149 tests pass. High race views at 501 draws (budget 500), Low 276 (250): budgets next.

## Session 3 — 2026-11-25/26 (product pass)
Parallel agents in isolated worktrees, each reviewed independently, merged by the lead.
- Budgets: per-category draw breakdown, HUD/results batching, mirror diet, LOD tuning. All
  race and preset views on City 01 within budget (High race 377-430 draws / <=435k primitives,
  Medium 260, Low 249); replay orbit 469k primitives is the one view over (fix in progress).
- Audio: 25 original procedurally synthesised sounds (engine layers, tyres, nitro, impacts, UI,
  race and menu music) wired into cars, countdown, finish, menus and pause; volume buses.
- Career: 10 events (6 Arden Bay + 4 World Tour Istanbul), stars, unlocks, next-event button.
- Istanbul: generic track pipeline; Maslak-Levent (towers, viaduct, underpass) and Bosphorus
  coast road (yali, cumba rows, cobbled tram street, piers, bridge/dome skyline cards); 5-AI
  races finish on both; original Turkish sign names, no real brands.
- Visuals: cars seated on their suspension (bodies floated 0.49 m above the wheels before),
  showroom garage (glossy mirror floor, three-point light), drift smoke + skid marks, car glass
  edges and arch liners, app icon and boot splash.
- Build: Windows export (243 MB exe + pck). The exe is blocked by Smart App Control on the dev PC
  (unsigned template, BLOCKERS B9); the exported pck runs (menu and race, no errors).
- Captures and tests are silent and off-screen. 199+ tests pass.
- Commits up to 6037fd2 (see git log).

## Session 4 — 2026-11-26 (Ortakoy graphics rescue)
Short status lives in `evidence/PROGRESS.md` (rescue package format); this is the session record.
- Scope narrowed by the owner to ONE scene: the Ortakoy coast on `istanbul_bogaz`. Benchmark scenario
  `ortakoy_benchmark` (day, dusk, night; hero, car34, street, mosque, gameplay). All shots are harness captures.
- Cars: six CC BY 4.0 models by vinish.dev (original designs, no makes) through `assets_src/pipeline/prepare_vehicle.py`
  (material merge to the engine names, three LODs, source corner normals kept, Turkish-layout plates).
  Starter is Noctra Tayfun; rivals are drawn from the licensed cars. Credits in settings; licence evidence in `licenses/`.
- Landmark and far scenery: mosque (two detail passes, sandstone and marble from Poly Haven CC0, floodlit at night),
  3D bridge, far shore with lights, ferry, moon sky. Event dressing: barriers with banners, flags, cafe terraces.
- Houses: Istanbul kit detail pass (casings, shutters, bays, balconies), baked per-vertex AO (`assets_src/pipeline/bake_vertex_ao.py`).
- Look: day sun and sky fill, blue-hour preset, window rooms and greyed glass reflection, asphalt rubber and oil,
  tyre spray, underglow, lens drops, HUD restyle with live data, closer chase camera.
- Budgets: mirror pass skips building LOD0; Low preset trims props, signs, traffic. Peaks on the benchmark: see evidence/evidence.json.
- Tests: 309, 0 failed at b4cbbf3 (evidence/test.log). Asset manifest 534 records, 0 failing.
- Rescue package (MIDNIGHT_RESCUE/) adopted: gates, tools, `third_party_assets.json`, `evidence/evidence.json` (checker passes).
- Not done: gate 90 (lead score about 76), house fronts still simple, trees, spectators, rain beads; iOS build (secrets missing),
  iPhone test, signed Windows exe. No push since c191d50 (rescue package rule); main untouched.
- Commits: 305e457 .. f284ce7 on feature/vertical-slice (see git log).

## Session 5 — night of 2026-11-26 (licensed environment, playable by morning)
- Overnight workflow, four Haiku builders in isolated worktrees, each followed by an independent Haiku review and one fix
  pass. None of the four reviews approved its part as final; the lead merged them, looked at the day, dusk and night
  captures and fixed what was visibly broken.
- Street fronts (`game/world/street_fronts/`): the land-side kit houses in the first 900 m are replaced by licensed
  CC BY 4.0 shop houses and a few mansions (vinish.dev) with Turkish signs, lit glass and pavement light pools at night.
  Lead fix: LOD1 and the mirror copy now drop loose parts by size (`cull_islands` in `assets_src/pipeline/prepare_static.py`)
  instead of a collapse, which had left stretched triangles across the facades (an independent Haiku review of the lead's change
  found the mansions still collapsing and the night spectators black: both fixed, spectators get a small warm fill); florist pots and brackets removed; full
  models to 30 m. Triangle caps in `test_street_fronts.gd` set by the lead to the shipped meshes (shop 6000 / 1300 / 460,
  mansion 19000 / 3300 / 1400); the frame budget decides.
- Trees: licensed plane, cypress, magnolia (as the judas tree) and a street tree with matching impostors.
- Spectators: eight licensed figures as MultiMesh behind the barriers (LOD0 to 45 m, LOD1 to 160 m); licensed ferry.
- Mosque pass 3: traceried windows, cornice, buttressed drum, minaret balconies, portico, quay balustrade; original budgets kept.
- Lead, same night: rain beads on wet paint, save version 2 (old saves move to the Noctra Tayfun), always-open
  "Ortakoy Night" event first in the career list, `Oyunu_Baslat.bat` start script.
- Evidence: 320 tests, 0 failed (evidence/test.log). Benchmark peak 422 draws / 421256 primitives (budget 500 / 450000),
  night gameplay 368 fps on the dev PC (RTX 5060 Ti; not an iPhone number). Manifest 609 records, 0 failing; 30 third-party
  sources recorded; credits file has 28 lines. Pack rebuilt (`build/windows/midnight_syndicate.pck`, 250 MB) and smoke-run.
- Known deviations from the builders' briefs, accepted by the lead for now: shop LOD0 range 30 m (brief 55 m), mansion
  chance 8 %, florist and corner-shop LOD1 without glass textures, crowd figures in an idle pose with no faces, plane trees rare.
- Not done: gate 90 (lead score about 81), Istanbul-style upper floors, sea wall and kerb, posed spectators; iOS build
  (secrets missing), iPhone test, signed Windows exe. No push since c191d50; main untouched.
- Commits: e76c935, 4a77537, 64a14bb, 2159371, 60cab60, bdf3c11, 9630600, 4e20f33, 286467f, 8041f78 and the evidence commit after it.

## Session 6 — night of 2026-11-26 to 27 (photo-texture pipeline)
- Method change that finally moved the look: straight-on pictures made with ChatGPT image generation (owner's Plus
  account, text prompts only, no reference image, no text or logos) are mapped on very simple geometry, and the night
  picture of the same thing is the glow map. Notes for sessions: `docs/art/PHOTO_TEXTURE_PIPELINE.md`. Records:
  `ASSET_MANIFEST.json` source `generated:ai`, sources kept in `assets_src/ai_generated/chatgpt/`.
- Lead: `game/world/street_fronts/photo_fronts.gd` + `photo_facade.gdshader`. Photo rows replace the first-row kit
  buildings on all three tracks: Bosphorus (two Istanbul row-house sets, 157 rows / 557 houses, both sides, whole lap),
  Maslak and Neon Wharf (modern, neon-street, market and tower sets). One merged mesh a row, about 20 triangles a house.
  Mosque hall walls as photo quads with a floodlit night glow map (`landmarks.gd`).
- Four parallel Haiku sessions in their own worktrees, merged by the lead: garage as a photo-textured workshop, far shore
  as a photo band, street trees as photo cards with lit night crowns, printed sponsor boards and photo spectator cards.
- Disk: 28 old worktrees removed with the owner's yes (45 GB), pip and stale temp caches purged.
- Evidence and numbers: see `evidence/evidence.json` and `evidence/PROGRESS.md` (final check of this session).
- Not done: cars are still the licensed stylised models (no real makes allowed), day lighting has no GI, no iPhone test,
  no iOS build (secrets missing), no push since c191d50, main untouched. The owner's target pictures are AI concepts with
  real-brand cars; the game is closer to them but is not that image.

## Session 6b — 2026-11-27 morning (reflections, relief, cars, first TestFlight upload)
- Paint: second pass on the car paint mirrors a street panorama (`car_reflection.gdshader`, night 0.55 / sunset 0.3 /
  day 0.16). Facades and mosque walls: normal maps derived from the pictures (`build_relief.py`).
- Cars (Haiku sessions, merged): area-weighted paint normals on LOD0 with panel gaps kept sharp, textured tail lights.
  Day: ground bounce fill (`day_bounce.gd`). Far shore band fades out at its ends.
- iOS: secrets set by the owner. Workflow fixed over four check runs (archive unsigned, export step signs).
  `ios-check-4` green (run 45949516766). `ios-release-1` (commit 0428c35, run 45963571142): "Upload succeeded",
  the build is in App Store Connect for TestFlight. Warning only: built with the iOS 26.5 SDK, iOS 27 SDK needed from April 2027.
- Evidence: 333 tests, 0 failed. Bosphorus peak 400 draws / 443146 primitives, Neon Wharf night 499 / 378534
  (budget 500 / 450000: both at the limit). Night 188 fps on the dev PC, measured while other GPU jobs ran (not an iPhone number).
- Not done: never run on an iPhone (no fps, heat or touch numbers), so not "App Store ready". Cars are still stylised
  licensed low-poly models, no baked GI; the owner's target pictures are not matched one to one. Lead gate about 88 (target 90).
  main untouched. Six merged session worktrees still on disk.
- Commits: bf70f98, 110c71e, 2acf183, b72fb63, 055bd6b, 78a2f75, 6571a6d, 673526c, 8c8d888, c6562f2, 0b4a523, 0428c35.

## Session 7 — 2026-11-27 afternoon (why the cars looked cheap, and the fix)
- Owner: "çok dandik hala arabalar", "sadece fable 5.2 kullan", "kalite acil artsın". Work done by the lead (Fable) alone;
  two review workflows with Fable agents. No Haiku sessions.
- Root cause found: a licensed source model has about 60 materials; `prepare_vehicle.py` merged them into the 14 engine
  materials as flat colours (white lamp discs, grey grille boxes, one-grey cabins, flat rims). The triangle count was never
  the problem (LOD0 about 89000).
- Fix, all six licensed cars: the source part colours and a baked ambient-occlusion shade travel as vertex colours
  (COLOR_0), used as albedo by M_Trim, M_Chrome, M_Interior, M_BrakeDisc, M_Caliper and as a shade under the rim colour.
  Projector and mirror glass are chrome parts at LOD0, the lens cover is clear (alpha 0.1). Same surfaces and draw calls.
  Details: `docs/design/CAR_INTEGRATION.md`, last section. New test `test_part_colours_reach_the_right_materials`.
- Garage: the paint mirrors a workshop panorama (generated picture, floor half dimmed), not on the Low preset; the key
  light uses one shadow map instead of four cascades. Garage screen (impeccable critique, lead in-thread): stats on a
  backing panel, RACE as the one filled button, touch wording.
- Earlier the same day: tyre picture on every tyre (wheel-local projection), quilted interior for the project-made cars,
  night street panoramas for Maslak and Neon Wharf in the paint, rain beads 0.4 -> 0.2, rim metallic 0.8 -> 0.5,
  car names (Noctra Cyclon, Velmar Strix / Strix S, Velmar Fulmen; ids and paths unchanged).
- Independent review (workflow, three Fable reviewers, each finding checked by a second agent): six findings confirmed and
  fixed: far-LOD metals drawn as light plastic (rivals switch to LOD1 at 6 m), the Meridian mesh grille, rim shade
  inverted on black-spoke wheels, the garage pass cost and its missing preset gate, the lens change reaching the
  project-made cars. A second workflow (two Fable checkers) measured the fixes in the built files: all six hold. It
  reported five smaller defects, also fixed: far-LOD rim shade smeared by the decimation (now one mean shade a wheel),
  the garage shadow reach (40 m -> 18 m), the panorama reloaded on every car switch, no test for the garage pass
  (added: `test_paint_mirrors_the_workshop_except_on_low`), doc sentences without a file behind them.
- Found by that new test: the garage showed a raw key for three car classes (sport, super, hyper had no label). Fixed.
- Evidence (dev PC, RTX 5060 Ti, High preset; not iPhone numbers): 335 tests, 0 failed. Bosphorus peak 399 draw calls /
  443219 primitives, Maslak night 396 / 307289, Neon Wharf night 481 / 373547 (budget 500 / 450000). Garage up to 304 /
  390886. Night gameplay 340 fps. Manifest 653 records, 0 failing. Studio shots of all ten cars re-captured.
- Not done: the five project-made player cars (Noctra Sable R, Velmar Strix S, Noctra Vela, Arden Bruiser, Kestrel GT)
  and the traffic cars are still the crude procedural models; licensed replacements of the same quality exist at the
  same source (CC BY 4.0, about 3.7 MB each) and wait for the owner's yes to download. Rear reflectors and the Havoc
  mirror indicators are colourless glass (older than this session). Found, not fixed: every licensed car GLB embeds the
  tail-light atlas, so Godot extracts it 18 times (55 MB of PNG beside the GLBs, untracked, and as many textures in
  the pack); one shared texture set by `car_materials.gd` would do. No baked GI. The TestFlight build (ios-release-1,
  commit 0428c35) has none of today's work. Never run on an iPhone by the lead: the owner said "Denedim" and has not
  reported what they saw. The owner's target (their concept pictures, "Need for Speed'i geçebilmemiz lazım") is not reached.
- Commits: 83b14f3, f83a96f, b57967c, 1b260e8, 3e25639 and the commit that carries this entry.

## Session 8 — 2026-11-27 evening (the last five project-made cars replaced)
- Owner's yes ("tamam yap") to download five models: "Track Day Coupe", "Drift Sedan", "Rally Hatchback",
  "Supercharged Street Machine", "Electric Super GT" (vinish.dev, CC BY 4.0, 18.6 MB in all, no login). They replace
  the project-made models of Noctra Sable R, Velmar Strix S, Noctra Vela, Arden Bruiser and Kestrel GT in place: same
  ids, scenes, saves and prices. All eleven shop cars are licensed models now and all eleven race as rivals.
- Pipeline: `assets_src/pipeline/rebuild_vehicles.py` (one command rebuilds every car and refreshes the manifest),
  five new `vehicle_configs`, per-car decimation to the 90000 / 28000 / 7000 caps.
- One shared tail-light atlas: the GLBs no longer embed it and `car_materials.gd` sets it. 236 extracted texture files
  left the repo (the atlas alone was extracted 18 times, 55 MB). Rear reflectors and amber indicators are coloured
  parts now (they were colourless glass).
- Specs follow the new models (wheelbase, tracks, radii, body size); performance values unchanged. The Sable keeps
  its gearing through a final drive of 3.2457 for the larger rear wheel (the gear test caught the drift).
- Tests: per-car tests point at the new models; the five joined `test_car_licensed.gd`. 335 tests, 0 failed.
- Evidence (dev PC, RTX 5060 Ti, High; not iPhone numbers): Bosphorus peak 408 draw calls / 443576 primitives, Maslak
  night 349 / 373584, Neon Wharf night 423 / 410342, garage and shop up to 304 / 390966 (budget 500 / 450000).
  Studio shots of all eleven cars, garage, shop, the Ortakoy benchmark and four of the 43 tod_tracks shots (Maslak
  and Neon Wharf, day and night, High) re-taken. Not re-taken in that session: the other 39 tod_tracks shots (every
  Bosphorus one, every Low and Medium one) and race_bogaz / race_maslak / race_city / race_replay / race_kestrel,
  which still showed the replaced models. Manifest 655 records, 0 failing. (Sentence corrected after the review.)
- Owner's new bar the same evening: "Asphalt 4.7 almış App Store'da, hedef onu geçmek" and the Asphalt Ferrari key
  art as the quality reference. Said plainly to the owner: out-producing those studios is not possible here; the
  plan in ROADMAP.md goes for the rating instead. The ChatGPT work chat was deleted at the owner's request.
- Not done: traffic cars (two sedans, the Arden Civic) are still project-made. The Kestrel GT model is an electric car
  and keeps the engine sound. No iPhone measurement in the lead's hands. The TestFlight build is older than today.
- Commits: ad0f4de (part colours) and the commit that carries this entry.

### Next (superseded list below kept for history)
0. Environment density (waterfront, rooftops), camera replay, car read in the race, phone build.
1. Gate items below 7: car canopy/side glass, pack-race traffic avoidance, speed-line HUD mask,
   waterfront light. 2. M2 game loop: career, audio (needs CC0 download approval), onboarding.
3. Owner decisions: export templates (Windows .exe), macOS/Xcode access for iOS.

## Session 9 — night of 2026-11-27 to 28 (overnight release candidate)
- Owner briefs: graphics first, then the overnight studio brief (docs/status/OVERNIGHT_MASTER.md) and the full-game override.
  Lead Opus 5.5; workers Haiku 5.5 in their own worktrees; every package reviewed by a Haiku reviewer and an Opus lead
  reviewer before the lead merged it. Branch `release/rc-2026-11-28`, draft PR https://github.com/berkdemirokk/midnight-syndicate/pull/9.
- PR #8 (ChatGPT gameplay integration) verified (CI green, 355 tests locally) and merged once into the RC.
- Lead: day/sunset look (ACES white 6, afternoon sun, 2-split shadow, depth fog, clear sky, dark lower sky, warm car
  fill), dry/wet road per hour, patchy wet mirror, mirror 5 taps, rims/tyres, sea, plaster tone, before/after tooling.
- Merged packages: drive telemetry, GPU pass, photo-row architecture, LAN online (+ in-game fixes by the lead), AI churn,
  start-hitch attempts (findings only), net polish (Bosphorus, standings, TR/EN), UX, camera, pursuit, night diet +
  Asphalt-style framing, roadblock barriers, soak, smooth dome, drift + elimination modes, private lobby code, escape
  event, persistence check, onboarding + records, economy x4, touch survival, stone plinth, polish, release-review fixes
  (7 verified defects), car validation.
- Evidence: final full suite and checks in docs/status/RELEASE_CANDIDATE_2026-11-28.md; iOS compile check ios-check-5
  green (no upload). Dev PC numbers only; no iPhone test.
- Not done: 30 cars (owner approval for downloads), car LOD0 draw calls 59 vs budget 20 per car (needs a mesh/material
  merge pass), real-device test, App Store submission, internet multiplayer, the ~40 s frame spike, human playtest of
  modes/economy, sound by ear. Full list: docs/status/MASTER_CHECKLIST.md.

## Fleet C (wp/fleetC), 2026-11-28
- Budget blocker fixed: test_car_licensed test_budgets now passes (14/14). Only decimation ratios changed in
  assets_src/pipeline/vehicle_configs/{noctra_volta,noctra_regent,noctra_sovereign,noctra_monarch,noctra_titan}.json,
  then rebuilt with rebuild_vehicles.py (one Blender run under gpu_run). Godot LOD tris after: volta 88095/25196/6855,
  regent 79001/25628/6692, sovereign 77738/25089/6420, monarch 86228/24323/6092, titan 66999/19141/6797 (budgets 90000/28000/7000).
  LOD0 materials 12-13 and surfaces 22-23 (ratchet unchanged). Known floor: body/trim LOD2 ratios stopped reducing faces, wheel ratio did.
- Full suite 555 tests, 0 failed (before and after this fix only the budget test changed).
- Economy: NOT applied. Five cars are not in car_catalog.gd. tools/economy_sim.py currently gives 1.56 (10 buyable cars); the
  +five-car estimate was 2.04 against a 1.5-2.0 band. Owner decision needed (see BLOCKERS B13).
- Quality: titan proportions fail (B14), volta front red glow open (B15). Studio renders refreshed: evidence/screens/car_studio_{volta,regent,sovereign,monarch,titan}/.
- Lead review (Opus), 2026-11-28: dropped noctra_regent (same vinish.dev body as noctra_sovereign, only the wing differs)
  and noctra_monarch (same body as the catalogued noctra_meridian) with all their files and records. Front plates of
  volta, sovereign and titan were mirrored or clipped, so they are blanked like the other cars (front_plate_material
  M_Trim) and the three cars were rebuilt. Godot tris volta 88094/25196/6855, sovereign 77737/25089/6420,
  titan 66997/19141/6797. Studio renders of the three re-captured (16 shots each, errors=0) and looked at; a titan
  race capture on the city track was looked at (rear plate legible, reads as an SUV). B14 and B15 closed. Full suite
  555 tests, 0 failed. asset_factory validate: 682 records, 0 failing. Economy and catalog entries still wait on B13.
## WP-B6 Shader Baker (wp/b6baker)
- Changed: `game/export_presets.cfg` iOS preset `shader_baker/enabled=true` (3c3720d4); new test `game/tests/test_export_shader_baker.gd` (a4008e03) checks the key is on for iOS and nowhere else.
- Key confirmed as a string in the Godot 4.7.2 binary. Effect on first launch: not measured (headless export may skip the bake).
- CI iOS compile check: OPEN, no run id (build-ios.yml runs on `ios-check-*` tags only; the worker did not push).
- Lead review (Opus): key `shader_baker/enabled` found 4x in Godot_v4.7.2-stable_win64.exe. Local headless `--export-release "iOS"` with a dummy team id (as CI's sed does) finished with warnings only (`.ipa` needs macOS; pre-existing boot_splash warning), no Shader Baker error, so the CI headless export is not broken by the key; the bake itself is likely skipped headless. Full suite 572 tests, 0 failed, exit 0. Preset edit approved by the lead.

## Session 11 — 2026-11-29 (overnight gap closing)

What really changed (branch release/rc-2026-11-28):
- Noctra Tayfun / Cyclon left the catalog (silhouette too close to a famous rear-engine sports car). Noctra Sable R is the
  free starter; save version 3 migrates an owned/selected Tayfun to the Sable (test_migration_retires_tayfun_to_starter).
  Arden Ramjet (262 km/h) moved to the street class so the 7 street events keep two rival models. Economy band 1.53.
  The Tayfun files still ship (credit kept); deleting them is an owner call. Player fleet: 23 cars.
- Erguvan crowns no longer glow pink at night (tree_photo.gdshader night_deep, judas only; day/sunset maths unchanged).
  Night crown luminance 79.5 -> 25.8 on the Bogaz capture.
- The "blank Kartal LOD2 frame" was a capture-harness false alarm (32x32 luma grid missed a 25 px car); capture.gd now
  checks every pixel before failing a flat-looking frame.
- New end-to-end test test_flow_e2e.gd: menu -> career -> race to finish -> results -> rewards saved -> garage buy and
  upgrade -> settings -> reload save. 0 engine/script errors in the loop.
- Audio level check (tools/audio_levels.py, docs/research/AUDIO_LEVELS_2026-11-29.md): 73 WAVs, none clip, loop seams
  clean; DC offset removed from engine_mid_loop (4.7 %) and engine_high_loop (1.6 %). Nobody has listened yet.
- App Store iPhone 6.9-inch screenshots: docs/release/screenshots/iphone_6_9 (6 frames, 2556x1179 RGB, harness only).

Evidence: full suite `== 603 tests, 0 failed ==`; `734 record(s), 0 failing`. Reviews: erguvan and Kartal accepted by
independent reviewers; Tayfun branch rejected by its reviewer for the empty street pool, fixed by the lead (Ramjet) and
re-tested; flow test and audio/screenshots checked by the lead.
Still open (owner): 30-car target (needs Sketchfab CC BY downloads), internet multiplayer account, iPhone session,
listening test, bundle id / team id, OGG decoder for the siren level check, known exit-time leak of the menu music.

## Session 10 — 2026-11-28 (quality rescue, research sprint, production sprint)

Owner rejected the RC quality. Director Opus 5.5, Haiku 5.5 workers in sparse worktrees, Haiku review + Opus gate per package.
Branch release/rc-2026-11-28, head after this session in git log (pushed). Dev PC numbers only (RTX 5060 Ti).

What really changed (all merged after review, full suite green at each checkpoint):
- Environment (lead): 3D storefronts replace the photo shop band on all three tracks (7bfe241, per-shop night light
  eb6abcd); brick/concrete side walls on Wharf/Maslak (f433e35); CC0 Poly Haven street furniture in front of the rows
  (2528ba8, 035fe81); erguvan (Judas tree) rows on the Ortakoy pavements and the MultiMesh-at-origin cull bug fixed
  (8537f42f); erguvan petals (759e5f0a); night interior parallax on photo facades (162e6af3); capture runs never
  auto-pause (6ec3ce4).
- Cars: 11 -> 24 licensed vinish.dev CC BY 4.0 cars (fleetD 4, fleetC 3, fleetF 6 classics); 9 candidates rejected as
  re-skins of shipped bodies (geometry screen docs/design/FLEET_SCREEN_ROUND2.md); 3 police cars; brake disc+caliper
  merged (LOD0 21-23 surfaces); day paint deeper red (1395367d); panorama slides over the clear coat (ea254937).
- Gameplay: speed feel (182 km/h at 8 s, was 159), AI racing line/overtake/defence on, 10 reverse events + chapters,
  pursuit menu/aggression/hiding spots, touch steer 4 ticks to lock (was 11), steer-assist mode, drift exit push,
  reduced-motion setting, denser drift smoke.
- UI/audio: main menu with 3D car + loading screen, HUD, results, settings (5 tabs), layered engine wired, per-wheel
  tyre audio, CC0 siren, music ducking (0e182fc3).
- Perf/release: perf card for iPhone sessions, pipeline warm-up, iOS Shader Baker, App Store metadata draft;
  ios-check-7 and ios-check-8 green (build only).
- Research: docs/research/lookdev/ (10 sourced notes + PRODUCTION_PLAN.md, Opus-audited).
- Economy: reward table x1.96 overall (7840/4704/2352/784) for the 24-car roster; economy_sim 1.58 (band 1.5-2.0).

Evidence: full suite 601 tests, 0 failed (after fleetF); asset manifest 734 records, 0 failing; final pass
(tod_tracks 3x3, ortakoy_benchmark, 6 car studios, 3 reels, draw_breakdown 3 presets x 2 tracks, garage/HUD/menu)
0 errors except one blank LOD2 frame in car_studio_kartal. Bogaz High peak 411 draws / 427k primitives (budget 500/450k).

Not done / blockers: 30 cars (24; vinish.dev has no more distinct realistic bodies; the rest needs owner Sketchfab
downloads or modelling); internet multiplayer (needs an owner account: EOS, Game Center or Cloudflare); no iPhone
measurement; nobody listened to the audio; no human playtest; Noctra Tayfun/Cyclon silhouette resembles a famous
rear-engine sports car (owner to judge brand risk); quality is clearly better but not proven equal to NFS/Asphalt.


## Session 10-UI — 2026-11-28 (STREET EMPIRE brand and UI overhaul, parallel UI studio session)
- Owner brief: rename the product to **STREET EMPIRE — RULE THE CITY** and redesign every player-facing screen.
  Branch `feature/street-empire-ui-overhaul` (own worktree), draft PR https://github.com/berkdemirokk/midnight-syndicate/pull/10.
  Lead Opus 5.5; Haiku workers (HUD, garage, career, remaining screens) with lead review rounds and one independent
  Haiku code review (findings fixed). UI only: no physics, AI, race, network, world or save changes.
- Brand: `docs/brand/BRAND_GUIDELINES.md` (graphite/racing red/titanium/pearl), Anton + Manrope (SIL OFL 1.1, local
  copies, no download; asset_factory accepts OFL fonts), wordmark, SE icon, splash, Router loading card. All screens
  restyle through `MSTheme` (old token names aliased).
- Main menu: real 3D showroom with the selected car (`game/ui/showroom/showroom_stage.gd`), lite tier for phones/Low,
  PLAY starts the next unfinished career event, real REP/cash/stars/district progress, profile card.
- Career district tabs, garage configurator with purchase confirmation and rebranded room sign, broadcast-style race
  and pursuit HUD, pause/results/settings/records/onboarding/lobby/pursuit select in the brand.
- Merged release/rc-2026-11-28 (career2 chapters, pursuit2, uiresults) into the branch; conflicts resolved, see the
  merge commit.
- Evidence (dev PC RTX 5060 Ti; not iPhone numbers): full suite 561 tests, 0 failed (merged tree); asset manifest 677
  records, 0 failing; captures of every UI scenario and 63 before/after sheets in
  `evidence/screens/street_empire_before_after/`.
- Not done / blockers: lead-owned name changes (project.godot, export presets) listed in `docs/brand/INTEGRATION.md`;
  App Store name "Street Empire" may be taken (a "Street Empire Life Simulator" exists, `docs/brand/NAME_CHECK.md`);
  no rival crews/district control/player level in the game (UI shows only real data; requirements in INTEGRATION.md);
  world signage still says "MIDNIGHT ISTANBUL" on event barriers (world assets, other session); touch pads sit in the
  middle band in the 2532x1170 captures (pre-existing, same before the overhaul); pursuit_demo capture fails at the
  release's new hiding-spot step (gameplay, not UI); never run on an iPhone.
- Commits: f231cb2, 3c5d95d, 1cab86f, 206d45e, bc0c684 and the commit that carries this entry.

## Session 12 — 2026-11-29 (STREET EMPIRE integrated into the RC)
- Merged `feature/street-empire-ui-overhaul` (draft PR #10) into `release/rc-2026-11-28` without conflicts; the branch
  already carried session 11.
- Lead-owned rename: `config/name="Street Empire"`, graphite boot splash, Windows/iOS export file names and Windows
  product fields. Desktop saves pinned to the old folder (`config/custom_user_dir_name="Godot/app_userdata/Midnight
  Syndicate"`, `OS.get_user_data_dir()` checked before and after). iOS bundle id unchanged. OFL.txt now ships in both
  export presets.
- Old name gone from what players see: the event-barrier sponsor board (atlas cell 0 redrawn with the OFL fonts,
  seen in `evidence/screens/dressing_demo/bogaz_day_barrier.png`), the banner atlas, the city blade sign (now NEON /
  CLUB, seen in `evidence/screens/tod_tracks/city_night.png`), CI export names, store/privacy/release docs, CLAUDE.md,
  ARCHITECTURE.md, GDD, RELEASE_CHECKLIST. App Store name: "Street Empire Racing" is only a candidate; the owner
  decides after a real trademark/name check.
- Tayfun files retired (owner decision): model, scene, spec, studio scenario, manifest records, licence rows and the
  in-game credit line.
- Reduced motion now reaches the UI: showroom camera and menu intro honour it, and Settings > Controls has a MOTION
  EFFECTS selector (OFF / REDUCED / FULL). The showroom test was run once with a GPU (headless it skips).
- Menu-music exit leak fixed for the Quit button (control run reproduces the leak, fixed run is clean). Closing the
  desktop window with X is not covered. Police siren OGG measured with Godot's own decoder: passes.
- Integration audit (workflow, 28 agents, each finding adversarially verified) and fix workflow (4 Haiku workers, each
  reviewed). NEW BEST was already wired end to end.
- Evidence (dev PC RTX 5060 Ti, not iPhone): full suite 623 tests, 0 failed; asset manifest 737 records, 0 failing.
- Open: `game/assets/world/garage/garage_room.glb` is unused and still has a "SYNDICATE GARAGE" sign (deletion needs
  the owner); district control, player level not in the game; never run on an iPhone.

## Session 13 — 2026-11-29 (gap audit and fixes)
- Gap audit workflow: 6 lenses (player walkthrough, promised features, content, release, bugs, visual quality), each
  finding adversarially verified, plus a completeness critic: 83 verified gaps (3 blockers, about 30 major).
- Fix wave 1 (8 disjoint Haiku packages, each independently reviewed; first attempt lost to a brief that ended a
  `git checkout` with a sentence period, redone from a clean tree):
  - Touch: pads bottom-anchored clear of standings/clock/gauges, tilt hides pads, camera button, auto throttle forced
    on touch devices, onboarding text matches.
  - Results over the live race world, NEW BEST beside the caption, one money format "$12 345", phone font floor.
  - Settings: difficulty (one table in Settings, applied in race_scene), haptics (`Settings.buzz` on hits, nitro, GO,
    finish, bust), show-performance toggle, About (version, copyright, Godot MIT licence), mobile first-run Low preset,
    window-close releases music, MOTION EFFECTS labels in the house upper case.
  - Career: progression needs a podium (old saves keep the 1-star rule), class-matched rival pools without the player's
    model, classic and hatch cups (open), repriced cheap cars, boss rival names, player auto-recovery (touch brake
    counted), driver name, quick race picks a random unlocked event, weather override wired into race and city.
  - Career UI: Ortakoy folded into Arden Bay, one brief per ladder event, chapter intros, OWNED badge on won chapter
    bosses, pursuit REWARD caption, track thumbnails (re-made from `tod_tracks --nohud`, no HUD baked in).
  - Visual: night facade lift keeps brick grain, nitro flame toned down, velocity sparks, rain-bead mipmaps, sign
    housings painted (no black day slabs), bridge deck girders and lit edge (towers kept at full width; tyre smoke
    reverted after the streak version read as curtains).
  - Audio: race music is a CC0 OGG rotation (Pure Raceway, Pure Raceway climax 175 BPM, Next to You, Cyberpunk
    Moonlight Sonata) plus a pursuit track (Battle Theme A); 7.7 MB race WAV removed; wind loop; UI sounds on
    purchase, back and bust/escape. Nobody has listened to the new tracks.
  - Store: metadata rewritten from the real data (45 events, 23 cars), privacy/support docs, PrivacyInfo patch step in
    build-ios.yml, CI test minimum 600, App Store screenshots re-taken at 2868x1320 (7 frames; 3 UI frames scaled).
  - Lead: version 1.0, exports drop devtools and the unused garage_room.glb, OFL licence shipped.
- Regression found and handled: with chapter-1 pools widened to street+muscle, test_event_race failed in suite order
  (baseline c09587f1 passes the same order). Cause: rivals do not sense ambient traffic and muscle rivals wedged on it.
  wharf_sprint is back to the street pool; the AI also gets a displacement-based stuck check (crawl_m 6 m in 3 s).
  Open: make AIDriver sense ambient traffic, then widen traffic events again.
- Evidence (dev PC RTX 5060 Ti, not iPhone): full suite `== 657 tests, 0 failed ==`;
  asset manifest 744 records, 0 failing.
- Open: tyre smoke look, night bridge tower, drift-exit parity (WP-A3 not accepted), kit vertex AO, sign merge,
  camera A/B/C pick (owner), App Store name (owner), iPhone session, listening test, English screenshot set.

## Session 14 — 2026-11-29 (final code wave, quality push, App Store Connect)
- Traffic-aware AI: rivals, the autopilot and pursuit police sense ambient traffic (follow, pass, reset spots);
  wharf_sprint back to street+muscle; a car held behind a car that never moves recovers after 6 s.
- Replay: FREE RACE (track/time/direction/rivals, 25 % payout, no stars or career record) and 15 one-time GOALS with
  cash rewards (results toast, GOALS tab in records; old saves load). Loading card names the free-race track.
- Visual: tyre smoke as noisy rotating billows with depth fade; Bosphorus towers as an H-frame with beams and red
  tower lights (night still reads mostly dark red); camera preset B (car about 25-30 % of frame width at speed,
  FOV budget 14.5 deg) with accel lag, corner swing, kerb rumble and landing dip (not yet seen in motion); day haze
  and a warmer sunset sky with per-track sunset grades; brighter tail lamps, darker glass. Reverted after image
  review: paint streak shader, rim/tyre values, wet-road smear and stone flecks (no gain or worse).
- Audio: upshift pop, blow-off on lift (peak memory), deeper idle, load tilt, impulse-scaled impacts (a heavier hit
  passes the cooldown), wind from 75 km/h, nitro cut-off hiss. Nobody has listened.
- Drift exit parity (WP-A3): not reachable with the exit push alone; needs drift grip recovery work. Unchanged.
- App Store Connect (owner approved fill and save, no submission): name Street Empire Racing, subtitles EN/TR,
  Games > Racing/Action, age rating 13+, content rights, Turkish localization, EN/TR description/promo/keywords,
  7 screenshots (2556x1179, earlier TR frames), review notes, manual release, privacy "Data Not Collected" (not
  published: no policy URL yet). A Chinese (Simplified) localization appeared during the language switch; left for
  the owner to remove. Not filled: support/privacy URLs, copyright, review contact, price, build.
- Store screenshots: TR and EN sets at 2868x1320 and 2556x1179 in docs/release/screenshots/ (capture harness gained
  --lang=en and tod_tracks --nohud). Guide: docs/store/APP_STORE_CONNECT_ADIM_ADIM.md.
- Evidence (dev PC RTX 5060 Ti, not iPhone): full suite `== 676 tests, 0 failed ==`; asset manifest 744 records,
  0 failing.
- Open: night bridge tower look, camera feel in motion, owner listening test, iPhone session, Team ID and build
  upload, privacy/support pages, App Store name trademark check, Chinese localization removal.

## Session 15 — 2026-11-29 (parallel session, final completion order: factory front end, first premium car, studio light, city domination)
Branch `claude/street-empire-final-completion-2cf624` from release/rc-2026-11-28 (c305ec7d). Fable 5.2 only (lead and two
worktree workers), owner instruction. Dev PC numbers only (RTX 5060 Ti); nothing here is an iPhone number.
- Asset search: the owner's reference "TYPE 4 - Concept Car" is CC0 but BlendSwap needs a signed-in account (BLOCKERS
  B16); Sketchfab CC0 concept cars need the owner's login (B17). Two local candidates rendered and rejected
  (innerscene "generic mid-engine supercar": crude and close to a known 80s wedge; an unlabelled `noctra_razor.glb`:
  faceted, no provenance). Taken: Khronos "Car Concept" (CC BY 4.0, GitHub, no login).
- Factory: `assets_src/pipeline/ingest_vehicle.py` turns a download (glb/gltf/blend/fbx/obj, scripts off) into the
  prepare_vehicle source layout (joined wheels, straightened axles, tyres on the ground, part decimation);
  `prepare_vehicle.py` gained `add_tail_bar`; `rebuild_vehicles.py` runs the ingest when the normalised file is missing.
- Kestrel Apex: catalog car 24 (super, 60000, rival), LOD 86k/27k/6.7k tris, 22 surfaces, licence records, credit line.
- Showroom (main menu, garage): Poly Haven Studio Small 08 HDRI (CC0) as image-based light and paint mirror, lit
  cyclorama, camera 7.2 m. Before/after: `evidence/screens/ui_main_menu/desktop_1920x1080.png` (before, session 13)
  against `evidence/screens/quality_gate/menu_kestrel_apex.png`.
- Night bridge towers: floodlit warm-to-cool white instead of flat red.
- City domination (worker, reviewed and merged): `DistrictCatalog` (4 districts, crews, leaders, boss rep gate, conquest
  rewards), player level from XP, milestones, city map screen (TR/EN), save version 5 with migration from every older
  version. Not built: losing a district, milestone rewards. Boss difficulty was never played by a human.
- Quality gate frames (real Godot captures): `evidence/screens/quality_gate/`, `ortakoy_benchmark/*_kestrel_apex.png`,
  `car_studio_apex/`. Lead judgement: menu and garage clearly better; the race frame is clean but the rest of the
  fleet is still the vinish.dev set; not proven equal to the commercial references.
- Gameplay worker (reviewed and merged, 4958366c): rivals sense ambient traffic (`AIDriver.set_obstacles`; 9 diagnostic
  races: traffic hits 249 -> 160, stuck recoveries 86 -> 46, teleports 50 -> 27; hits are down, not gone), wharf_sprint
  back to the street+muscle pool; drift exit fields are now `CarSpec` defaults (on 26 specs a slide never ended on
  throttle) and a handbrake entry no longer ends its own drift (new `test_drift_exit`, `test_exit_push` enforces the
  5 % exit-speed rule; the stricter gain parity is still false, WP-A3 acceptance stays with the owner); tyre smoke as
  rotated noise puffs; engine loop type also by mass; pursuit_demo order fixed (10 shots, 0 errors). Not changed:
  overtake/defence lines, collision feedback (already there), audio layers (already there). No human drove the new
  drift defaults; nobody listened.
- `devtools/soak_boot.tscn` had a UTF-8 BOM and did not parse: fixed (the iPhone test procedure uses it).
- Evidence (dev PC RTX 5060 Ti, not iPhone): full suite `== 674 tests, 0 failed ==` on fffadc14 (everything merged;
  671/0 on 49164b8a before the gameplay branch); asset manifest 749 records, 0 failing.
- Packages from fffadc14: Windows release export `game/export/windows/StreetEmpire.exe` (554 MB, embedded pack; run as
  `--main-pack` with the Godot binary for 900 frames, exit 0; the unsigned exe itself is still subject to B9) and
  `game/export/StreetEmpire_RC_2026-11-29_win64.zip` (sha256 f8b7096dee22...; not in git). iOS dry export on Windows
  with a temporary Team ID (reverted): writes StreetEmpire.xcodeproj, StreetEmpire.pck and PrivacyInfo.xcprivacy, exit 0;
  no .ipa, no signing, no device run. A new TestFlight build needs the owner's `ios-release-N` tag.
- Open: fleet 24 of 30 (B16, B17); Besiktas/Galata/Levent not built; no mobile optimisation pass; no internet
  multiplayer work; store screenshots and preview video not re-made with the new menu and car; district loss and
  milestone rewards not built; never run on an iPhone; nobody listened to the audio; no human playtest of the boss
  races or the new drift defaults.
- Parallel work found at push time: origin/release/rc-2026-11-28 had moved to 8b6dca37 (another session: free race and
  goals, its own traffic-aware AI, smoke, bridge, sky, store screenshots, App Store Connect guide; its entry is
  "Session 14" above). Not force-pushed. Merged into this branch (c55a5bba, 9 code conflicts). Duplicates resolved by
  test evidence: this branch's `AIDriver` is kept (`set_ambient` is an alias of `set_obstacles`): with the release
  line's AIDriver three traffic tests fail, with this one both sides' AI/traffic/race/pursuit tests pass (60/0). The
  release line's tyre smoke, `fx_util` and bridge are kept (this branch's bridge colour change and smoke are dropped).
  `GameState.record_result` carries both the conquest/XP block and the goals update; save version is 5.
  `test_goals` now expects 2 of 5 cars after the overpass_duel win (the conquest reward is a car).
- Final state of this entry: release line merged twice (8b6dca37, c868ed48: wharf_sprint is the street pool again for
  Linux CI). Full suite `== 693 tests, 0 failed ==` on b6f1e8ba (dev PC); manifest 749 records, 0 failing. Packages
  re-made from b6f1e8ba: Windows export 554 MB (run as `--main-pack`, 900 frames, exit 0),
  `game/export/StreetEmpire_RC_2026-11-29_win64.zip` (sha256 5a3f6449d97d..., not in git), iOS dry export (Xcode
  project, pack, PrivacyInfo; no .ipa). The 674/0 and fffadc14 package lines above are the pre-merge state.
  Gate frames re-captured on the merged tree: `evidence/screens/quality_gate/`, `ortakoy_benchmark/*_kestrel_apex.png`.

## Session 16 — 2026-11-29 (Sketchfab concept cars, spec sheet, launch balance)
Same branch. Owner: Sketchfab is signed in in Chrome; "no nonsense models, improve the current ones too (names, specs)".
- Sketchfab (owner's Chrome session): seven Unity Fan concept cars downloaded as GLB. The author's page text says
  "public domain (CC0) ... No attribution required"; Sketchfab's label is "Free Standard". Evidence:
  `assets_src/third_party/sketchfab_unityfan/LICENSE_EVIDENCE.md`. BLOCKERS B17 is cleared for this author.
- Kept after Godot studio review: Kestrel Strike (025, super, 52000), Noctra Azure (049, gt, 30000), Kestrel Revenant
  (050, hyper, 120000). Dropped as odd-looking: 039 (open speedster), 038 (pod coupe), 040 (stubby coupe); 011 unused.
  Fleet 27. 049 and 050 are titled "Ai based" by the author (modelled after AI concept pictures): owner to judge.
- Factory: `ingest_vehicle.py` splits wheels by material and position (sources merged by material), removes sub-D
  levels from dense bodies (a collapse at ratio 0.1 left holes all over the body: seen in the first Godot frames),
  fixes a stale-bounding-box scale bug; `prepare_vehicle.py` gains add_floor, add_exhaust, ray-placed add_plate,
  brake discs behind the spokes, merge_vertices, decimate_retry; `autoconfig_vehicle.py` + `unityfan_cars.json`
  write both configs from the author's material names and set the collapse ratios from a first undecimated build.
- Spec sheet: `SpecSheet` (peak power from the spec's own force curve, measured 0-100 from
  `vehicles/spec_sheet.json`, weight, the engine type the audio plays) as one line in the garage header, plus a
  TR/EN tagline per car. `test_spec_sheet` launches every catalog car and fails if the file drifts from the physics.
- Launch balance from that measurement: Velmar Fulmen (hyper) 3.47 s -> 2.93 s (grip +0.17/+0.2, force 20500);
  Kestrel Marten 2.77 -> 3.10 s (force 12800); Noctra Sovereign 3.07 -> 3.30 s (force 14600). Arden Bruiser stays
  4.78 s with 715 HP (not touched). Car names were not changed.
- Economy: reward table 7840/4704/2352/784 -> 8800/5280/2640/880 for 27 cars (ratio about 1.80, band 1.5-2.0); the
  tests that pin reward amounts were updated to the new table.
- Later the same session ("close all the gaps"): fleet 30. Three realistic unbranded CC BY 4.0 cars from Sketchfab:
  Bosfor Vali ("Generic Sedan Car", MMC Works), Kestrel Lynx ("Generic Sport Coupé Car", MMC Works), Noctra Regent
  ("Gourami - Luxury Saloon", Fishboe; its showroom set, logo meshes and plates removed). Evidence:
  `assets_src/third_party/sketchfab_ccby/LICENSE_EVIDENCE.md`; credits in the game. Kestrel Revenant 100000; economy
  ratio 1.95 with 30 cars (band 1.5-2.0, near the top). Added floor pan is black and shorter; exhaust tips sit under
  the bumper edge when the ray passes below it. Bosfor Vali 0-100 4.23 s.
- Career gaps worker (reviewed, merged 71ed32d2): 8 milestones pay 43000 in all, once (old saves at the first claim,
  not on load); district defence (challenge after 12 career races, the boss event is the defence race, a loss removes
  ownership until the boss is beaten again; save version 6); garage framing fits the car to the free band
  (`GarageOrbit.fit_dist`, checked with the 5.4 m Noctra Regent); Arden Bruiser 0-100 4.78 -> 4.25 s (rear grip 1.24).
  Not captured: the under-attack map state and the defended/lost results line (tests only). Nobody played a defence.
- Mobile worker (reviewed, merged 2fa648a4): garage and menu cars cast their shadow from a LOD1 proxy (garage
  overview 369878 -> 267434 primitives, 234 -> 232 draws; dev PC). In-race cars were already 10-21 draws. Not fixed:
  23 draw-time pipeline compiles in the 30 s after GO (not car LODs, not the mirror pass; probably track meshes),
  115 lossless textures of 1024 px and more (about 825 MB as RGBA8), garage floor mirror still draws LOD0. Numbers
  are in GRAPHICS_BENCHMARK.md; none is an iPhone number.
- New district worker (reviewed with its frames, merged 1eb66783): Karakoy - Galata track `istanbul_galata` (1.49 km,
  quay, tram street with catenary, tower square, cobbled S-bends), an original stone tower built with the kit
  pipeline (3 LODs), three open events (galata_sprint, galata_circuit, galata_night; 48 events in all), in quick and
  free race. Not in the career ladder or the city map. Weaker than Ortakoy: the start grid looks at barriers and
  water, about half the rows reuse two Ortakoy facade pictures, the square is a plain paving disc, far buildings are
  flat blocks, no slope (the road pipeline has no gradient). Peak 432 draws / 414340 primitives (budget 500/450000).
  Nobody drove it by hand. Frames: `evidence/screens/galata_gate/`.
- Full suite `== 705 tests, 0 failed ==` on 2fa648a4 (30 cars, career and mobile merges, before the Galata merge).
- CI on PR #11 failed once (Linux, a6dfec4c): `test_race_scene::test_finished_race_pays_table_rewards` paid 9800, not
  8800. On a fresh profile the first win also pays the first-win milestone on the results screen; a test profile left
  by earlier local runs hid it. The test now sets one-time milestone cash apart, as it did for goals (24d91b9b).
- Store screenshots re-made: `docs/release/screenshots/iphone_6_9`, `iphone_6_9_en`, `iphone_6_1`, `iphone_6_1_en`,
  8 frames each (four race frames, garage, Galata, career, city map), TR and EN. The mock results frame is no longer
  in the set (mock driver names). The city map frame is from a test profile.
- Final evidence of this entry (dev PC RTX 5060 Ti, not iPhone): full suite `== 710 tests, 0 failed ==` on 5f6f7892
  and again on 857ab133 with an empty user data folder (as CI runs it); asset manifest 783 records, 0 failing.
  Packages from 857ab133: Windows release export 577 MB (run as `--main-pack`, 900 frames, exit 0; the unsigned exe is
  still subject to B9), `game/export/StreetEmpire_RC_2026-11-29_win64.zip` (sha256 196075f13112..., not in git), iOS
  dry export (Xcode project, pack, PrivacyInfo; no .ipa, no signing).
- Open: TYPE 4 still needs a BlendSwap sign-in (B16); Besiktas and Levent are not built and Galata is not in the
  career or on the city map; hitches after GO and lossless photo textures (see GRAPHICS_BENCHMARK.md); garage floor
  mirror draws LOD0; internet multiplayer needs an owner account; no preview video; no human playtest of the boss,
  defence and Galata races or of the new cars' handling; nobody listened to the audio; never run on an iPhone;
  the release tag, TestFlight and App Store steps are the owner's.

## Session 17 — 2026-11-30 (owner: "close everything"; lead Opus 5.5, Haiku workers from today)
- Internet play without accounts (merged e6a11486): UPnP hosting with an 18-character invite code, manual port path
  when UPnP fails, snapshot buffering (150 ms / 40 ms jitter / 5 % loss: 29 jumps -> 0), two online-start fixes.
  The real UPnP attempt on the dev PC's network failed (`no_gateway`); no cross-network race was run. Experimental flag kept.
- Galata second pass and district 5 (merged e5d549e3): start at the tower square, facade mix, square furniture,
  slim catenary, tree belt; Galata is a side district (crew, leader, boss `galata_duel`, now at sunset), save v7.
- Audio measured from the recorded mix (merged ca37887d): master true peak +0.8 -> -1.9 dBTP, music 10.4 dB under the
  engine at speed (was level), quieter tyres and nitro; left: music duck pumps (20 dB worst half second), engine pitch
  tracking worse in the race recording. docs/design/AUDIO_MEASURED.md has the listening checklist.
- Texture compression (merged 769bfcea): 182 world/photo textures VRAM-compressed; Ortakoy video memory 924 -> 711 MB
  (dev PC). Normal maps are not imported as normal maps (open). The hitch warm-up and garage-mirror LOD were not finished.
- Career playthrough bot (merged 8c965545): 80 career races from a new save, 0 script errors, 0 blocked events,
  bosses of districts 1-4 won (docs/design/CAREER_PLAYTHROUGH.md); rivals drive a floored copy of their spec (the
  Bruiser spun 10-21 times a race as a rival); phone results layout; real results store frames; 1080p preview MP4.
  Left: stuck/teleport clusters on istanbul_championship, bogaz_rush, maslak_master (cause not traced).
- CI fix 94e4e5c2: test_career2 knows the Galata side chapter.
- Full suite on a fresh profile: `== 739 tests, 0 failed ==` on 94e4e5c2 and `== 744 tests, 0 failed ==` on 8c965545 (after the playthrough merge).

## Stuck and teleport resets on Bogaz (2026-11-30)
- Cause measured with the new `career_bot.gd --telemetry` (per-frame steer, brake, yaw, body slip, lane target, traffic;
  hit and spin log with what is within 5 m): the resets were the end of crashes at 120-220 km/h. The pursuit steer assumed a
  bicycle model (the cars make 0.3-0.55 of its yaw rate at speed), the slide rule braked in lane changes, corners were planned
  at the grip limit, and the pack followed and passed at gaps that are 0.03 s at 200 km/h. Details and the table in
  docs/design/CAREER_PLAYTHROUGH.md "Defects fixed".
- Fixes in shared code: `ai_driver.gd` (learned yaw gain, front-slip steer limit, slip-angle slide rule, lane target rate limit,
  lane-error speed governor, brake cut at cornering load, speed-scaled follow gap and side clearance, earlier pass with queue
  braking until the gap exists, reverse that steers toward the line) and `Track.lateral_accel_limit` 9.5 -> 8.5. Player car
  physics (`arcade_car.gd`) not touched.
- Result, `noctra_sable`, bot skills 0.97 and 1.0, headless: stuck + teleports on bogaz_rush, bogaz_final,
  istanbul_championship 67 -> 4 over 6 races (94 % fewer). Not fixed: maslak_master (7/7 -> 8/4, five cars leave the road at
  s 530 at 135-148 km/h against a 121 km/h corner target).

- Follow-up (brake points + boss pace): brake points planned from the real braking distance (`_planned_speed`), cornering brake cut off when over speed; maslak_master 8/4 -> 0/0 and 2/1. Championship-tier rival skills lowered below the 0.97 bot, boss-event rubber band 8 %% -> 3 %% (the boss pace followed the rubber band, not its skill): bot with the top car wins istanbul_championship at skill 0.97. Full suite `== 744 tests, 0 failed ==`.

## Session 18 — 2026-11-30 (vehicle brand identity + AAA quality overhaul; lead Opus 5.5, Haiku workers)
Quality gate: 72/100, first gate (80) FAIL. Per-row evidence in QUALITY_GATE_REPORT.md; status per item in MASTER_CHECKLIST.md.

### Done, with evidence
- Seven fictional makers (`game/vehicles/car_brands.gd`, `CarBrands`): Ardore (IT, hyper), Ashcombe (GB, GT), Gallatin (US,
  muscle), Shinryu (JP), Marigny (FR, hatch), Vossberg (DE, sport), Lodos (TR, heritage). All 30 cars renamed in the specs;
  car ids, saves, owned cars, upgrades and career unchanged (`test_car_brands`). Catalog with old/new names and the trademark
  check status: `docs/design/VEHICLE_BRANDS.md`. Two web trademark rounds replaced 14 conflicting names; legal search is the
  owner's (BLOCKERS B18). (715b3e0e, ead539e4, 700e1c0a)
- Vector emblems and wordmarks for all seven makers (`game/assets/branding/brands/`, generator
  `assets_src/branding/brands/build_brands.py`, review sheet `docs/design/brands/all_brands.png`). (809513c3)
- Brand integration: BrandBadge in the garage header, cards, buy dialog, main menu and loading card; 3D emblem decals on
  every car (`CarBadge`); maker paint and calipers for unpainted cars and rivals; TR/EN taglines. Evidence
  `evidence/screens/brand_ui/`. (7707f84e)
- Car audit: 30 cars x 4 engine angles, 30/30 visual PASS after the Revenant roof fix (`docs/design/CAR_AUDIT.md`,
  `evidence/screens/car_audit/`). (d61f377d, 4d8ddb80)
- Draw batching: wheels and brakes in one skinned mesh, tyres in MultiMeshes, underbody merged into trim. Main-pass draws per
  car 17 -> 10-11 (5 cars measured, desktop). (3edc1089)
- Premium garage pass: mezzanine, ceiling panels, concrete wall, card layout, maker-paint thumbnails, phone layout
  (`evidence/screens/garage_premium/after/`). Car fills about 52 % of the width (target 55-60 %, open). (0e118760)
- UI pass screen by screen with before/after captures (`docs/design/UI_PASS_S18.md`); App Store sets regenerated with the
  maker names. (a859bca8)
- Audio: pumping sidechain replaced by a scripted -5 dB music bed (deepest dip 12.1 -> 5.1 dB), rpm follow 24/s
  (`docs/design/AUDIO_MEASURED.md`). Human listening test NOT RUN. (74e46410)
- Perf: garage/showroom mirror draws the LOD1 copy; 81 normal maps imported as normal maps. Post-GO hitches open. (f90c3a69)
- AI: three rounds (learned yaw gain, slip-angle slide rule, lane rate limit, speed-scaled gaps, braking look-ahead, yaw-rate
  loop, look-ahead time, traction caps for weak cars, reverse guard, direct reset count). 80-race protocol, `--skill=0.97`,
  fresh profile, same rules as the baseline (`evidence/playthrough/career_bot_s18c.json`, 83 races): stuck 4.26 -> 0.59 per
  race (-86.2 %, target -95 % FAIL), 6 m teleports 1.76 -> 0.084 per race (-95.2 %). 30 of the 49 stuck are drift races.
  `wharf_endurance` and `drift_bogaz` stay blocked for the bot. An independent review before the merge found the first
  report's "-95.3 %" compared totals of 80 vs 69 races, undercounted teleports and cut drift tries; all fixed before merge.
  (5ac1a49e, 53abb411, 92249ba7, a5e18fab, 0cccc655)
- First race rivals 0.64/0.62/0.60 so a 0.72 newcomer finishes 2nd (test_first_race). (a5e18fab)
- Full suite on a fresh profile after the last merge (0cccc655): `== 754 tests, 0 failed ==`; asset manifest 797 records, 0 failing.

### Not done / not verified
- iPhone FPS, thermal, memory, input latency: NOT RUN (no device). Desktop numbers only (Windows 11, RTX 5060 Ti).
- Trademark legal search (B18), garage reference images (B19), boss skill balance (B20): owner.
- Post-GO hitches (about 600 specialisation compiles), LOD3, garage framing 55-60 %, upgrade pips, results REP-to-stars gap,
  city map panel space, city day/sunset/night re-check per district, Windows package rebuild after the brand pass.

### Session 18, second half (2026-11-30)
- Five more work streams ran (Haiku workflow, then Sonnet agents). Merged:
  - UI open items (d0e326aa): garage car 55.8 % desktop (phone 48.8 %, target 55-60 % FAIL), larger upgrade pips, results
    REP-to-stars gap, city map label and panel, phone event detail. CI on the branch caught one test (`test_garage_fit`) and
    the branch fixed it.
  - Car draws + LOD3 (42d19b44): shared front/rear tyre MultiMesh, 28 of 30 cars at 20 draws or fewer (titan, regent 21);
    LOD3 ~2.3k tris for all 30 cars from 140 m (+4.3 MB), `test_car_lod3`; local full suite on the branch 756/0.
  - City TOD audit (159455ea) and lead fixes (3e4b4045): honest per-track table (most frames FAIL), facade capture flag;
    sign plates no longer black, sunset road wetness lowered (partly fixed).
- Not merged: AI round 4 (no gain: 0.627 stuck per race) and round 5 (stopped on the owner's call, unfinished); hitches
  (measured 851 compiles after GO, warm-up unmeasured, stopped). Owner: no more heavy work after this.
- Quality gate 75/100, first gate FAIL.

## Session 19 - final delivery sprint (2026-11-30)
Directive: "STREET EMPIRE - FINAL AAA DELIVERY SPRINT" (replaces the earlier stop). Four Sonnet lanes in their own worktrees
(workflow wf_a2e97e71-58d), each with an independent review and a fix pass, all merged into the PR branch:
- Garage and cars (9a1ca13a): phone garage car 48.8 -> 55.4 % of the width (slimmer right panel, wider camera band); titan
  and regent plate quad folded into the trim, 21 -> 19 draws; red platform glow. Lead check on the final build: audit metric
  (worst of 4 angles minus empty stage) 30/30 at 20 draws or fewer.
- City (da40ceaa): sunset road normal scaled per hour, night sky lifted, Galata cobbles (warm albedo, low normal, anisotropic),
  facade bay and window variety, far impostor towers no longer pure black, sign slab not black. `CITY_TOD_AUDIT.md`: Bogaz
  4/4 and Maslak 3/3 PASS, City 1/4, Galata 0/4 (blank back of the blade signs floats as a slab).
- Hitches (f8c47d0d): `RaceWarmup` flies the route behind a black card before GO with a ghost rig of car lamps. Post-GO
  compiles Bogaz 861-868 -> 337-354, City 770 -> 289 (-60 to -62 %, target -95 % FAIL); countdown +1.4 to +1.6 s. Review
  found vsync/fps cap not restored on an early free or restart; fixed with `_exit_tree` and test_race_warmup.
- Career AI (22f19dc6): bot-only player autopilot lane-slack lag (`career_bot.gd` PLAYER_AI; rivals unchanged), drift
  technique rework. The lane first raised the boss skills; the review flagged it and the fix pass put them back to the owner
  values (0.92/0.93/0.94).
- 80-race protocol on the final build (`evidence/playthrough/career_bot_s19.json`, fresh profile, --skill=0.97, 84 races):
  0 script errors; stuck 0.56 per race (-86.9 %, FAIL); 6 m teleports 0.131 per race (-92.6 %, FAIL; -95.2 % in S18);
  `wharf_endurance`, `drift_harbour`, `maslak_duel` pass; `drift_bogaz` (best 699) and `maslak_elite` (new) blocked (B20).
- Release: Windows ZIP `game/export/StreetEmpire_RC_2026-11-30c_win64.zip` (401 MB, sha256 F20A336A803D..., not in git,
  not launched: B9). iOS dry export with a temporary Team ID (reverted): Xcode project, pack and PrivacyInfo in `build/ios/`.
  60 s gameplay: `docs/release/gameplay_60s_city_night.mp4` (58 s, 1080p30, harness, not in git; contact sheet in git).
  Store screenshots: 28 of 32 regenerated from the final build; EN `02_ortakoy_night` and `07_career` are older (B21).
  30-car `car_audit` re-run, all four angles looked at, no broken car seen.
- Lead housekeeping: killed 4 orphan captures (172 min past their timeout) and one hung retry.
- CI full suite green on 22f19dc6 (runs 46468084475, 46468069220). Quality gate 81/100, first gate PASS by one point
  (desktop evidence only).

### Not done / not verified
- iPhone: NOT RUN (no device). Desktop numbers only.
- Owner: trademark search (B18), garage reference images (B19), boss balance (B20), iOS tag and signing, listening test.
- Blade-sign back faces (City/Galata FAILs), drift_bogaz and maslak_elite, -95 % stuck/teleport/compile targets, two EN
  store frames.
- Lead fix after the report (owner pick "Blank sign backs"): `CityBuilder._print_blade_back` puts the neon lettering of every
  blade sign on its back face too (turned 180 degrees, reads correctly). test_city_01 12/0 including the new
  test_blade_sign_lettering_on_both_faces. City and Galata day/sunset/night captures looked at: no blank slab left; City
  draws +6 to +8. City audit now Bogaz 4/4, Maslak 3/3, City 3/4, Galata 3/3 (High). Quality gate 83/100.

### Galata start review (lane galata-start, fix stage)
- Windowed trace (`tod_tracks --only=galata:day --trace`, one line per wall second: sim clock, every car's lap progress, lateral, heading error, speed, gear, stuck count): sim clock = wall clock (no dropped physics steps), nobody stopped (slowest car 75 km/h at 10 s), worst heading error 11 deg, stuck count 0 for all six cars, player at 12.3-12.5 % of the LAP at 10 s, same as headless (12.4 %).
- The HUD "6 %" is race percent: (lap-1 + lap progress) / 2 laps on a 1.49 km lap, so 12 % of a lap reads 6 %. Gear 1 at 84 km/h is the Sable's gear 1 (shifts at about 125 km/h) at the left bend where the track target speed is 102 km/h; the red rival is an inside-line car moving at 77 km/h (lateral -4 m, heading 6 deg), not a stopped one. No gameplay change made.
- Not fixed / open: the left-column rivals take the bend 3.5-5 m inside (bend bias plus grid lane), which looks like a kerb hug in the frame. finish_offset_m is still hard-coded in istanbul_galata.tscn (City 01, Maslak, Bogaz still finish 144-258 m behind their painted line). The net_race_authority finish_offset_m path is untested.

## R5 Bogaz hillside fix (2026-12-01)
- Far Ortakoy shore: houses sit on a visible hill at every hour (flat box normals, own haze at sunset, roofs on bodies). Photo tree cards edge-on to the camera are cut at card_face < 0.15 (hard cut, no dither), so the magenta vertical streak in the erguvan tree is gone.
- Store frame 01 re-shot for TR and EN (HUD 50.04, kestrel_vanta, High): streak gone in the re-shot frame, not reproduced frame-exact before the fix. Open: dark crown blobs on the upper hill read flat at sunset; cypress spikes thin.
- Tests: full suite 828 tests, 0 failed. Evidence: evidence/screens/r5_hillside/ (before/after sheets predate the dither-to-hard-cut change; the store frame is after it).

## Session 20 - overnight final sprint, closing summary (2026-12-01)
Lead Opus 5.5, Sonnet lane workers, every lane built, reviewed by an independent agent, then fixed. Desktop numbers only (RTX 5060 Ti); iPhone NOT RUN.
- Round 3 (merged 3230e15e): native 1080p reel with the player leading, EN `51%`, city map and garage layout, Galata skyline tower and tram, Bogaz bridge lights, far mosque, day grade without clipped walls, softer night mirror, perf diagnosis (user:// error only with APPDATA unset; same-commit cold compiles 225 to 100, -56 %).
- Owner report "o kırık hep var oynanışta": the rain-on-lens drops bent kerbs and cobbles; removed from races (750ff88f). Kerb geometry sweep of 4 tracks found no folds (63237aa4, `test_kerb_geometry`).
- Round 4 (merged 3dfbed50): Maslak/City sunset golden hour, City night Low patch gone, night sky less violet, garage sill sawtooth (probe box projection off), 132 px garage camera tabs, Galata start traced (no crash).
- R5 (merged d4020e71): Ortakoy hillside houses grounded, magenta tree-card streak removed, store frame 01 re-shot.
- Career bot, fresh profile: a7076e96 52 races 0 blocked 0 stuck 0 teleports; 3dfbed50 65 races, 4 districts, 0 blocked, 2 stuck, 0 teleports, 0 errors (`evidence/playthrough/career_bot_head.json`).
- Independent quality gate: 53/100 on 3230e15e, 55/100 on 3dfbed50 (reviewers plus skeptics); target 90 not met. Not re-scored after d4020e71.
- Tests on d4020e71: 828, 0 failed; manifest 942 records, 0 failing.
- Builds from d4020e71 (not in git): `final_build/STREET_EMPIRE_FINAL_WIN64.zip` 438 650 761 bytes SHA256 f35e92f43e03f7e647e369039a213a4a77055aec0d031b54320f7941427ec3c0; iOS dry export 47 files, preset restored. Video `docs/release/STREET_EMPIRE_gameplay_60s.mp4` SHA256 d05b34a2de4c5e6623dd94d46499e5765e10b3a5b9589536fc25fb622fddd41b (recorded on 3dfbed50).
- Reports: FINAL_RELEASE_REPORT.md, QUALITY_GATE_REPORT.md, MASTER_CHECKLIST.md, BLOCKERS.md (B21 closed, B23 added), docs/release/APP_STORE_READINESS.md.
- Open for the owner: iPhone test (B2), Team ID and iOS tag (B7), trademark search (B18), garage reference images (B19), boss balance (B20), budget counter (B23), store screenshot approval, App Store Connect answers.

## Lane D (agent/ship-finish-perf, 2026-12-01): finish line, Neon Strip, Low night road, warm-up round 4
- Finish line: laps now start and end at the painted start line on every track. `CityBuilder` derives `Track.finish_offset_m` from the layout `start_line` (projection onto the racing line) when the scene does not set one; Galata's hard-coded 987.083 was 4.2 m off the line and is gone. `Track.get_finish_s()` gives the line for the current direction; the reversed grid is mirrored about the line, not about progress 0 (before, reversed Maslak/Bogaz/City races started their grid far from the painted line). `race_manager.gd` and `net_race_authority.gd` read `get_finish_s()`. New `test_finish_line` (4 tracks x forward and reverse: line within 3 m, grid slots behind it, a one-lap teleport race finishes 0.46 to 1.98 m past the line). `test_routes` mirror expectations and `test_galata_start` tolerance updated for the new definition.
- Neon Strip Circuit: rivals 0.84 to 0.76 (was 0.88 to 0.82), see docs/design/CAREER_PLAYTHROUGH.md (Lane D).
- Bogaz Low night road: dark wet asphalt (tint x0.6, sheen x2, Low + night + Bogaz only), `evidence/screens/tod_tracks/bogaz_night_low.png`.
- Warm-up round 4: far ghost sets and mirror copies measured, -7.5 % compiles for +0.4 s at best, not shipped (docs/design/HITCHES.md). Devtools only: `--far=`, `--mirror`.
- Career bot `--resume`; fresh run `evidence/playthrough/career_bot_ship.json`: 51 races, 0 blocked, 0 stuck, 0 teleports.
- Tests: 832 run, 0 failed (156 files, in four chunks of the runner). iPhone NOT RUN; desktop numbers only.

- Lane D fix stage (dd2a4fdc + next): CP0-vs-finish assert in test_finish_line, Low night road tint test, time-trial star_times retuned for the full-lap distance (midnight 76/86/104, wharf 72/82/99; bot times rose 2-7 s), career_bot --resume carries errors. Clean career bot rerun: 51 races, blocked [], script_errors 0, stuck 0, teleports 0 (evidence/playthrough/career_bot_ship.json). Neon Strip: 2 stars on the bot run (position 3); traffic hits still unfixed, 11 replays is thin evidence.

## Lane A (agent/ship-cars-garage, head 2fb5e3d8, 2026-12-01): cars and garage
- 7097efe2: Gallatin cars get four silhouettes (fastback, widebody with wing, notchback saloon, pickup with bed) from `deform_vehicle.py` on the vinish source; Arden configs updated, manifest and licences rewritten for the rebuilt glbs.
- 9b089b9c: livery stripes follow the repaint (Tenko R, Voile R), the Bruiser bonnet corner no longer tears, garage paint softened.
- 7f650de4, d5d34403: city map gets its own vector Istanbul backdrop (Bosphorus north to south, Golden Horn as an inlet off its west bank, Marmara at the foot, two bridges, parks, street grids) instead of a grid and two polygons; 08_city_map re-shot in all four store sets.
- 02abd5af, 2fb5e3d8: car catalog sheet in 30 paints (30/30 cars at 20 draws or fewer), `car_audit --paint`, audit evidence as JPG.
- 4d4561c2: garage dark paint patches fixed at the cause: LOD0 paint normals welded by position and relaxed in `prepare_vehicle.py` (Tenko R rebuilt), garage clearcoat back to the race values (`garage_normals.gd` devtool).
- c82b96ec: modelled detail on the six vintage Lodos cars (lamp and tail bezels, chrome radiator slats, hub caps, rim bead, lug nuts, windscreen frame) via `detail_vehicle.py`, 20 draws kept.
- d1bc8ba8: Gallatin review nits (Ironclad notchback greenhouse and boot, pickup bed rails, tailgate seams, Anvil flare falloff).
- Merged into the RC branch by 4e1013e9.

## Lane B (agent/ship-city-architecture, head 61508d58, 2026-12-01): city architecture
- c3f689fc: container terminal yard on the Neon Wharf (`world/city_01/wharf_port.gd`, kit from `assets_src/world/kit_harbour_wharf/build_port.py`), steel tram rails, Maslak business signs, natural golden-hour sky.
- be230134: chamfer and twist Maslak towers swapped into the layout, tower LOD2 crowns, far mosque from LOD1, bridge deck truss, Galata cumba bays and window reveals, Bogaz house density trimmed for the frame budget.
- e57d99ca, 35ead684: frame budgets held (yard shown only near, whole-asset tower swaps, cumba share, tower LOD tuning, Bogaz house step for Low); manifest records for the port kit and tower swaps.
- d582bc27, 673f979a: before and after High and Low sheets and port frames; fix stage: port yard textured steel and corrugated sheds, floating crane parts removed, floodlight wash at night, `test_wharf_port`.
- 61508d58: frame budget trims (bridge truss panels, cumba share), after sheets with all 24 frames, COUNTS log.
- Merged into the RC branch by 3af84ad7. Lane D (agent/ship-finish-perf) merged by 79819fd8 (see its section above). 424442c9 validated the 19 port-kit manifest records.

## RC evidence on the merged head 424442c9 (2026-12-01)
- Import cache: the worktree's `game/.godot` lacked the lane B kit imports (16 glbs failed to load in the first capture, Maslak drew 135 instead of 177); re-imported (`--headless --import`, 0 errors) before every pass below.
- tod_tracks High and Low re-shot: evidence/screens/final_r3/COUNTS.md (new table, cells above the 3dfbed50 reference marked; largest rise city/night Low +7 draws), tod_high_sheet.jpg, tod_low_sheet.jpg. All 24 frames looked at: no floating objects or black patches; notes on a low-detail back building (Bogaz night), a frame-edge sign (Maslak) and the flat tram rails (Galata).
- Store frames 01-06 re-shot in all four sets on 424442c9 (raw logs and meta in evidence/screens/rc_424442c9/store_raw/); 07-09 kept. 05_garage shows the 4d4561c2 paint fix: door blotches gone, one soft dark reflection patch remains at the door's leading edge (README).
- Night Neon Wharf hitch check (docs/design/HITCHES.md, RC check): the port costs 2 to 4 compiles after GO; `WharfPort` now checks the camera every frame so the warm-up sees the yard on time (new test `test_yard_shows_on_the_first_frame_the_camera_is_near`), but the measured count did not change (195 before and 194 to 196 after, 60 s, cold cache, desktop).
- Career bot (headless, fresh APPDATA, skill 0.97, max 80): evidence/playthrough/career_bot_rc.json: 51 races (every event tried once; the bot stops when its ladder is done, which happened before the 80 cap), blocked [], stuck 0, teleports 0, resets 0, script errors 0, all 51 passed (39 wins, 10 second, 2 third), level 14, 4 districts, 5 defences.
## Session note: lane E fix (agent/monetization)
Pack cars keep the rep gate (owned but locked, `IAPService.locked_cars()`); store, privacy and age rating notes updated (owner re-answers, BLOCKERS B24); plugin build check workflow `build-iap-plugin.yml` green on macOS (run 46627460215): plugin compiles against 4.7.2 headers and lands in the exported Xcode project. Targeted test: test_iap 13/0 locally; full suite on CI. Not tested: any StoreKit call on a device.

## Garage store frame fix (head c80f4566 + this commit, 2026-12-01)
- 05_garage door patch: cause was the studio panorama pass (the photo's dark back wall mirrored on the front door), isolated by toggle captures; fixed with a garage panorama yaw (PANO_TURN 0.75). Tenko R bonnet stripes restored on all paints as a 0.3 M_Paint vertex shade (no extra surface; lost in 9b089b9c when the stripes became plain M_Paint). Details: docs/design/CAR_AUDIT.md last section.
- Store frames 05_garage, 07_career and 09_results re-shot in all four sets on this head; 09 now shows a win with three stars (README updated). A first TR results run was an unexplained outlier (01:00.29, camera in foliage), re-run; kept as evidence/screens/evidence_career/results_first_win_tr_run1_outlier.jpg.
- Local tests: test_garage, test_car_materials, test_car_asset, test_car_licensed (part-colour check now allows the paint shade), test_car_validation, test_car_lod3, test_garage_look, test_garage_photo, test_car_vela, test_car_bruiser, test_car_kestrel, test_car_atmaca, test_car_shop pass. Full suite: CI on push.

## Session 20 - stop and handover to Claude Cloud (2026-12-01, owner request)
- Stopped the Low car LOD workflow mid-work; its changes are on `wip/low-car-lod` (941daf2d), unreviewed and not merged. No Godot or Blender process left running, GPU lock cleared.
- RC head before handover: 631bc124 (CI green). Merged today: lanes A (4e1013e9), B (3af84ad7), D (79819fd8), E StoreKit (c80f4566), garage fix 5af57c8a, licence notice 631bc124. StoreKit UI evidence (reserved-car states) copied into evidence/screens/ui_store/.
- Yildirim (agent/expansion-yildirim 75adbf0a) not merged: Low gate fails because of car cost after GO (game-wide), not the district. Dolapdere, Taksim, Nisantasi: design only (agent/expansion-design 4c5ba2c4).
- 63 local-only branches pushed under archive/local/* (457 MB, no file over 20 MB, secret scan clean). No branch deleted, no force push.
- Full state, open items and commands: HANDOVER.md.
## Cloud session 2026-12-01: world platform + Barcelona + cloud CI (branch claude/barcelona-cloud-expansion-xg5bi3, PR #12 -> RC)
Base: RC `claude/street-empire-final-completion-2cf624` @ 631bc124. Linux cloud container, Godot 4.7.2 and Blender 5.3.0 CPU only, no GPU.
- City contract: `game/cities/city_catalog.gd` + `cities/<id>/city.json` (docs/design/CITY_CONTRACT.md). Istanbul default free (legacy ladder
  untouched, EventCatalog.find falls back to city events), Barcelona `in_development` (debug-build play, never sold), Tokyo/Dubai/Paris/
  Monaco/Milano `coming_soon`. City selection in the save (old saves open on Istanbul, no version bump). City sku `city_barcelona` offered
  only once the city is `available`; restore always recognised; grant refused without a transaction id.
- City screen `ui/menus/city_select` (STREET EMPIRE — RULE THE WORLD), CITIES on the main menu (phone: Records row moves to the profile panel).
- Barcelona: four playable tracks built in the cloud with the shared pipeline (configs from `assets_src/world/tracks/barcelona_common.py`):
  Eixample 1.41 km, Montjuic 1.35 km, Garraf 1.64 km (sea outside), Sitges 1.49 km (seafront); Barcelona architecture kit
  (`assets_src/world/kit_barcelona`, 9 buildings, 6 props, deterministic 13 s CPU build); 12 city events in en/tr/es/ca. docs/design/BARCELONA.md.
- Spanish and Catalan UI (668 keys, placeholder-checked).
- Cloud CI: city-matrix job, career-bot.yml, blender-assets.yml (pinned Blender, determinism report), build-windows.yml (windows-latest
  export + headless smoke + zip/sha256). Windows export job green on GitHub (run 46692347183). Local GPU render pass: tools/render_barcelona.ps1.
- Tests (Linux container, headless): full suite 872 run, 2 failed (phone menu fit, fixed in 9a333d6c, those files re-run 0 failed);
  new: test_city_catalog 6, test_city_entitlement 3, test_barcelona_eixample 6, test_barcelona_tracks 5 (5-AI laps 0 stuck on all four tracks).
- NOT done / not evidence: no GPU frame of any Barcelona track (lavapipe software render gave a black frame and was discarded); no
  performance number; Montjuic is flat (B25); real iPhone purchase/restore NOT RUN (B26); Barcelona not for sale (B27).
- Commits: a522f9b4, a5d619bb, 0e95e57e, a7bcf7da, 4bf759b9, 0df27b83, 9db98d0b, 443ed388, ffaa7cac, f8c34a14, 2a7ff85d, 9a333d6c.


## Yildirim fix stage 2 — 2026-12-01 (branch agent/expansion-yildirim, not merged)
- Signs: LOD1 text is the flat glyphs (no lit bar across the letters), board drawn in one band (`_keep`, no dithered hole that showed the front text mirrored), blade arms moved off the back-face text. Checked in new gate shots `sign_blade_front/back`, `sign_box_14m`.
- Impostors: painted facade atlases from the kit parameters (`assets_src/world/kit_istanbul_modular/impostor_facade.py`), 1024 px, mipmapped.
- Budget (Yildirim-only CityBuilder exports, other tracks unchanged): ground mesh in 150 m cells; Low LOD0 10 m, LOD1 35 m, flat sign letters, back-row impostors per 300 m.
- Desktop RTX 5060 Ti numbers (not iPhone): tod_tracks Low 5 rivals 212k / 208k / 208k (was 244k / 243k / 266k); gate High worst 349k (was 438k); gate Low worst 230.5k at night street (a 15-frame transient after the camera cut, the other Low frames are 163k and less). Evidence `evidence/screens/ship_yildirim/` and `perf_summary.json`; details in docs/design/ISTANBUL_YILDIRIM.md.
- Tests: test_istanbul_yildirim locally 6/6 pass; full suite on CI for the pushed SHA.

## Session 21 - Istanbul cloud lane (2026-12-01, Claude Cloud, branch `claude/istanbul-cloud-production-ht425z`, PR #13)
Environment: Linux cloud container, 4 CPU, no GPU. Godot 4.7.2 and Blender 5.3 installed from the official URLs (the same ones the CI and the PR #12 Blender workflow use). Every number below is a headless CPU test; no GPU or iPhone number was produced (software Vulkan through lavapipe renders the Mobile renderer but did not reach a race frame in 15 min).
- Car LOD (P0, `wip/low-car-lod` merged and finished, 1d0e8e90): on Low `CarLod.script_switch` draws exactly one LOD root per car, picked from the camera distance to the car origin with 1 m hysteresis. Engine visibility ranges measured each mesh on its own AABB centre, so one car drew two LODs over a few metres and parts could vanish. Rivals skip LOD0 on Low (6/12 m switches), mesh LOD bias 0.3. `test_car_lod_single` 4/4 (30 cars, player and rival, both sweep directions). GPU primitives and draws: NOT RUN.
- Yildirim (P0, `agent/expansion-yildirim` merged 408b6eca; f6ea1f57): five more events (warm-up time trial, Cumba sprint, dolmus traffic race, school-run drift, boss duel), side district 6 (rep 300, Ramjet level 1, 3 000), map node, save v8 migration (owning all five older districts keeps "rule the city"), TR/EN. Neighbourhood detail (worker lane, b7978d06, reviewed from renders): dolmus x3, bus shelters x2, school gate, small mosque, four market stalls, delivery vans x3 appended to the layout; the first 1384 instances and the SHATO sign unchanged (test pins them). `test_district_yildirim` 5/5, `test_yildirim_details` 4/4, `test_istanbul_yildirim` 6/6 (worker run: AI 3-lap races 174.0 / 176.7 s, 0 stuck).
- Dolapdere (08876ad3): 2.56 km closed hill loop, 47 m of height, 8.3 % over 40 m, R 9.4 m hairpin; the design climb plus an authored descent. Terrain-following road and collision, baked AO. `road.grade_max` config in build_road.py (default 6 % unchanged) and opt-in `Track.grade_profile` (g * slope in the AI braking and acceleration passes). Six events opened by racing the Yildirim duel, district 7. `test_istanbul_dolapdere` 6/6: road collider within 0.098 m of the centreline height, 0 wall gaps in 2 560 rays, two 5-AI 2-lap races 153.8 / 156.1 s, 0 stuck, 0 teleports.
- Taksim and Nisantasi (b21f38a5): Taksim Ridge Loop 2.05 km (design outbound kept, return rebuilt 130 m away because the design's 14 m carriageway offset cannot be built), district 8; Nisantasi Prestige Loop 1.22 km (four apexes eased, 11.8 m min radius), district 9, elite classes. AI races 0 stuck 0 teleports on both (59 s and 48 s laps). Both still use the Yildirim apartman kit: their building-variety check fails until the Taksim/Nisantasi families exist.
- Economy: the four side districts share about 30 reward multiplier points so `test_economy` stays in its 1.5-2.0 band (see BLOCKERS B28).
- Tooling: `tools/gpu_verify.py`, one command on the owner's PC (LOD gate, tod_tracks every track x day/sunset/night x High/Low, car_launch peaks x 3 runs, PASS/FAIL table against Low 230k/230 and High 450k/500).
- CI: first push 46e9711a ran 878 tests with 1 failure (Dolapdere gate test, fixed in the next push). Later heads: see the PR checks.

### Session 21, quality sprint (same day, owner directive "85/100")
- Expansion frozen (Besiktas/Levent drafts not committed). Garage: neutral graphite turntable (c62c9245), before/after from real cloud captures. Career screen: Neighbourhoods tab, the Istanbul side districts no longer fill Arden Bay (2fc8673d). Taksim/Nisantasi pools widened (1539f8f0). Two tests used district ids 9 as "unknown" and were updated (9 is Nisantasi).
- Cloud rendering: lavapipe renders the garage and UI screens in about 5 min per frame; race scenes exceed the 16 GB container. City frames therefore NOT RUN.
- Windows release export from 569964e0 built in the cloud (652 MB exe, SHA256 aefe32e34d81d540838aa551063aafc5862faa73c3f8f75f23b3a32546ae538d), its pack boots 600 frames headless with no script error; kept in the container, not published. The workflow_dispatch path is refused for this session's token (HTTP 403). iOS build: NOT RUN.
- CI: 569964e0 green (898 tests). Career bot: 51 races, 0 blocked, 0 errors. Independent review: 55/100 (QUALITY_GATE_REPORT.md), target 85 not met.

## Session 21, final integration (2026-12-01 evening, owner directive "final integration and 85/100 recovery")
- PR #12 (Barcelona, city platform, cloud workflows, 5b35dd28) merged into the Istanbul lane (18f9357d). Conflicts resolved by content: four-language i18n kept with the 76 Istanbul keys translated to ES/CA, building search order YILDIRIM -> ISTANBUL -> BARCELONA kits, greenery keys of both teams, manifest union (1165 records, 0 failing), blockers renumbered (Istanbul B28-B30).
- GitHub Actions on 18f9357d: build-windows success (StreetEmpire.exe 671 283 256 bytes, headless 600-frame startup smoke test on windows-latest, StreetEmpire-windows-x64.zip SHA256 3e0be9537353b4a18b2d38be769b45b21cb39974a6903e4f31291a4b96608fa5, artifact until 2026-12-06), career-bot and blender-assets success, seven city-matrix/asset jobs success; logic-tests hit its 20 min job limit (cancelled, not failed) and the limit is now 45 min (570b68c1).
- Tenko R reflections: root cause measured, see docs/design/TENKO_R_REFLECTIONS.md (per-face paint normals plus sliver triangles of the CC BY source body). The panel-normal fix was not a clear win in the garage capture, so the shipped car is unchanged; next step is a retopologised body.
- Montjuic climbs an estimated 28 m (3cf3c4d0) through the terrain-following pipeline and Track.grade_profile; test_barcelona_montjuic_hill and test_barcelona_tracks pass (5-AI lap 0 stuck).
- tools/gpu_verify.py: one cross-city tool, --mode quick|full, Barcelona pass folded in (render_barcelona.ps1 superseded), commit SHA and a prioritised defect list in the report; tools/gpu_verify.bat. No GPU run happened.
- Workers (in progress at the time of writing): city families for Dolapdere/Taksim/Nisantasi (work/q-city, recovering the stopped work/dolapdere-kit), drift_harbour stuck fix and full-coverage career bot (work/q-ai).
- Merged after review: city families (work/q-city: 13 Taksim/Nisantasi ids, Dolapdere workshop/stone/1970s families recovered from the stopped worker, 23 neon signs, three layouts rebuilt with roads untouched; Blender renders reviewed by the lead) and racing/AI (work/q-ai: drift_harbour 0 stuck/0 resets after the bot's drift assist stopped holding the AI brake, test_drift_harbour_autopilot; career bot now plays side-district qualifiers, every open event and in-development city packs through the contract's dev path: 227 races, 79 of 85 events, 9 of 9 districts, 0 stuck and 0 teleports in every district, evidence/playthrough/career_bot_full_coverage.json).
- MeshSplitter fix (found by that bot run): split road pieces with custom vertex channels were rejected, leaving 50 (Taksim) and 43 (Nisantasi) empty meshes and 220-285 engine errors per load; test_mesh_splitter_custom fails on the old code and passes now.
- CI on c2e6333d: 931 tests, 0 failed, all eight jobs green; build-windows success, StreetEmpire-windows-x64.zip SHA256 d8c95131c33ccd33ff57edac7c2ce7bba7a8e4857e66d28ccd313f45d5e5caa9.
- Open for the owner: B31 (Montjuic circuit balance), GPU verification (tools/gpu_verify.bat), iPhone, iOS build tag.

## Lane q85, career coverage (2026-12-02, branch q85/career-coverage, base f2bfbd97)
- drift_harbour stuck/reset traced with the bot's per-race telemetry (`--telemetry`): a spin into the GuardRails starts a reverse recovery; it ended "free" while the car still rolled back at about 7 m/s, the race AI read that as a 37 deg slide (throttle lifted, brake taken by the reverse guard) and anchored the stuck clock while rolling back, so 2 to 4 s later the freed car was declared stuck again and teleported (the "2 stuck, 1 reset" of career_bot_cloud_s21.json). Fix in `ai/ai_driver.gd`: backward rolling is not a slide, the stuck clock waits until the car stops rolling back, the crawl clock restarts with each recovery. 12 drift_harbour runs (Vampa stock and fully upgraded, six techniques): resets 7 to 0, stuck events 18 to 12 (the remaining ones are real spins, recovered by reversing). Recoveries are still counted and logged; AI tunables unchanged.
- Career bot (`devtools/career_bot.gd`) covers all 85 events: side-district qualifiers for their bosses, Barcelona through `CityCatalog.is_playable` (debug builds only; the json's `cities` block records release_playable false), then a coverage pass for anything not raced. Per-event `coverage` (plays, best place, stars, stuck, teleports, resets, script errors, unlocked when first raced), `missing` (fails the run). A failed try past the second tries the next of the four fastest owned cars.
- Local runs (Windows 11, CPU, headless, fixed 60 fps): run 1 `evidence/playthrough/career_bot_q85_run1.json` (65 min, 225 races, 85/85, 0 stuck, 0 teleports, 0 resets, 8365 engine errors from MeshSplitter); run 2 `evidence/playthrough/career_bot_q85.json` (53 min, 215 races, 85/85, 0 stuck, 0 teleports, 0 resets, 0 errors, blocked nisantasi_reverse and bcn_montjuic_circuit: BLOCKERS B33).
- Bugs fixed: Yildirim laps ended 9.2 m past the painted line (tscn pinned centre-line metres; test_finish_line now checks all 12 tracks both ways); MeshSplitter dropped the float custom channel format so split Taksim/Nisantasi pieces were empty (220/285 engine errors a race); v8 saves lost "rule the city" and "every star" when districts 7-9 were appended (save v9 keeps them, `tests/test_progression_gates.gd`).
- Found, not changed (owner decisions): district defences take 93 of 215 races late in the career (B31); Barcelona adds 28 % career cash, ratio 1.17 with it (B32).
- CI: career-bot workflow runs full coverage (default 400 ladder races, 240 min, fails on missing events). Commits c42f9d73, c85abae2, c8c2014e and the docs commit after them.

## Session 22 - q85 local GPU quality sprint (2026-12-02, overnight, lead Opus 5.5)

Branch `q85/integration`, base `f2bfbd97`. Lanes were merged after an independent review each:

| Lane | Branch | SHA |
|---|---|---|
| Garage | q85/garage-premium | 662b4b16 |
| Tenko R retopology | q85/tenko-retopo | 71cfb73f |
| Istanbul architecture | q85/istanbul-architecture | 69ce0864 |
| Career coverage | q85/career-coverage | 7ab49a8b |
| Barcelona (Montjuic walls removed after the review) | q85/barcelona-architecture | 4bd12414 |
| Performance | q85/perf | ae02d98d |
| Fix: garage FinGlow strip | q85/fix-garage | 00618dfa |
| Fix: district signs | q85/fix-districts | 5212e979 |

The career lane was merged although its review said no: the career-bot workflow stays red on B33. That is a reported finding, not a hidden one.

- GPU runs on the RTX 5060 Ti (desktop only):
  - baseline `20261202_001304`: 22 cells over budget;
  - integrated build `20261202_043737`: 8 cells over budget;
  - fix check `20261202_051201`.
- CI on `87549b92`: 937 tests, 0 failed. Windows build: success.
- Independent score: 52/100 after the skeptic (reviewers 57). See QUALITY_GATE_REPORT.md.
- iPhone and StoreKit: NOT RUN.


## Lane fq/city-defects (2026-12-02, base origin/fq/integration d06989dd, lead Opus 5.5)
City defects from the real GPU captures of PR #13 (gpu_verify 20261202_075736). Desktop RTX 5060 Ti numbers only, not iPhone.
Before: gpu_verify `20261202_083917` on the branch base (Bogaz, Taksim, Nisantasi, Dolapdere, Yildirim, day and night, High and Low, plus the Barcelona pass). After: `20261202_090324` (same scope) and `20261202_095647` (Bogaz after the last tree and impostor tweak).
- Road checkerboard (Taksim, Nisantasi, Dolapdere, Barcelona Eixample/Garraf/Sitges): root cause is the baked road AO, not the asphalt texture. A Taksim day capture with the AO atlas switched off showed a clean road; with it, hard squares. The bake script also exported a re-baked UV2 as TEXCOORD_2+ while Godot reads TEXCOORD_1 (fixed in `assets_src/pipeline/bake_road_ao.py`: old UV layers dropped, `BAKE_CPU` for the shared PC), but a fresh CPU re-bake of Taksim still gave a per-triangle pattern, so the six terrain-following roads now run without the atlas (`CityBuilder.road_ao = false`). Roads untouched. Open: BLOCKERS B35.
- Yildirim stippled facades: six CC0 sets (white_stucco_02, grey_plaster_02/03, red_plaster_weathered, marble_01 normal, sandstone_blocks_08 normal) were imported without mipmaps and uncompressed; now mipmapped and VRAM-compressed like the other sets. Also Barcelona panot/trencadis mipmapped. The speckle is gone in yildirim_day (before/after crop looked at); Taksim and Nisantasi use the same sets.
- Bogaz day: per-track hour overrides (`TimeOfDay.TRACK_HOURS`, `for_track`): exposure 0.94, half the aerial fog, deeper sky, saturation 1.0. Frame mean luma 97 -> 83, clipped pixels 1.17 % -> 0.9 %. Erguvan photo cards get a day-only tint (`tree_photo.gdshader`, off at night): magenta V 117 -> 62. Night unchanged; landmarks unchanged.
- Taksim / Nisantasi separation without new kits: `CityBuilder.material_looks` (per-track copies of library materials). Taksim: warm historic stone (Stone_White takes the CC0 large_sandstone_blocks_01 set at 3 m, warmer Greige, Travertine, Limestone), warm night ambient, day sun 52 deg with more sky fill and a 1.3 road lift. Nisantasi: pale cool limestone and plaster at 1.4-1.5 m texture scale, less bay warmth, cool night ambient. Both: more lit windows (lit_fraction 0.62 / 0.58, energy x1.3 / x1.25), shop interiors x1.6, interior lamps x1.3. Nisantasi: 73 planter_shrub boxes flank the promenade lamps (`assets_src/world/tracks/istanbul_nisantasi/add_boutique_props.py`, appended to the shipped layout, idempotent). No props added to Taksim: its Low draws are already over budget.
- White rectangles at night: Bogaz = second-row impostor windows (probe `tod_tracks --red`), impostor glow x0.3 and saturation 0.9 on Bogaz; they now read dim and warm but stay blocky (impostor atlases have no mipmaps, not changed here). Dolapdere = a light-grey AC box lit by the sign fill (M_Apt_AC x0.55 on Dolapdere) and lit window panes (kept: they are lit rooms).
- Barcelona item 5 (Garraf limestone cliff, Montjuic hillside): NOT DONE; only the AO checkerboard fix reached Barcelona.
- Budgets (chase view, 10 s after GO): no cell got worse. Still over, as on the base: Bogaz Low 230.9k / 242 draws day, 243.1k / 244 night (base 230.9k / 246, 231.3k / 250); Taksim Low 153.6k / 234 and 150.9k / 233 draws (base 154.8k / 240, 152.1k / 236). Every High cell and every Barcelona gameplay/street cell PASS. Another lane ran a windowed draw_breakdown capture during the before run, so its ms columns are not comparable; primitives and draws are.
- Tests (headless, local): test_time_of_day 10/10, test_grade 6/6, test_greenery 7/7, test_road_ao 3/3, test_istanbul_taksim 6/6, test_istanbul_nisantasi 6/6, test_istanbul_dolapdere 6/6, test_mesh_splitter_custom 2/2, test_yildirim_details 4/4, test_street_props 1/1. Full suite: GitHub CI on push.

## Session 23 - cloud final-quality sprint (2026-12-02, owner PC off, lead Opus 5.5, branch `cloud/final-quality`, PR #14)
No GPU, no device, no human play test in this session: every hardware-dependent item below is GPU VALIDATION PENDING.
Cloud container: Linux, 4 cores, 15 GB; Godot 4.7.2 headless and Blender 5.3 (CPU) downloaded with official checksums.
- Integration: `fq/integration` 1c9080d7 + `fq/garage` 33ca39c0, `fq/registry` 3b06e900, `fq/vehicles` 6cd698ae,
  `fq/career` a1243247, `fq/city-defects` 92e8b810 (merges cb397df7, 4df22d5b, e8efb248, e62ef137, 60e8e6e1). One
  conflict (BLOCKERS B35 row). Merge bug fixed: `career_bot.gd` declared `all_event_ids` twice (28130f71).
- B35 road AO solved (6481d837, 0a50b4c6): the UV2 atlas islands covered 0.1-0.3 % of the texture on every road
  (unshared vertices: one island per triangle), the building occluder boxes stood half in the street (kit origin = facade),
  collision-only walls and 5 mm paint quads occluded the asphalt. New `assets_src/pipeline/bake_road_ao_world.py`:
  top-down world-space AO, asphalt targets only, self-checks. Shader samples by world position. AO back on the six tracks
  and replaced on the other six. `test_road_ao_world` (centreline coverage/openness/jumps, 12 tracks). Maps looked at
  (contact sheets of all 12). No race capture yet.
- B34 defence queue (28130f71, owner approval pending): one challenge at a time, 8-race shared cooldown; bound ~11 % (was
  48 % measured). `test_defence_queue`. B32 Barcelona `cash_scale` 0.45 (cash only): combined ratio 1.17 -> 1.33,
  Istanbul 1.50. Proposal: `docs/design/BALANCE_PROPOSAL_2026-12-02.md`.
- Career bot with the B34 patch (GitHub run 46885656775, 8a9c78b3): 98 races, 10 defences (10.2 %, was 79/166 = 48 %),
  85/85 events, 0 blocked, 0 errors, stuck 7 in 5 events (drift events + galata_sprint), 1 teleport (galata_sprint).
- Vehicles (62611140): no LOD0 body decimation on Revenant, Lynx, Azure: zebra p99 55.5->37.4, 49.0->33.2, 46.8->22.5
  (budget kept 40-90k; Strike held back at 117k). CI on 62611140: 983 tests, 0 failed; build-windows success.
- Lane C perf, Low only (b1621440): parked cars LOD1 mesh near + merged surfaces far, far-shore crowns 13.3k -> 4.9k tris.
  Estimates only.
- Feel (77693729): steering reversal 0.65 -> 0.47 s at 150 km/h (steady state unchanged); retry skips the warm-up, 0.5 s
  grid beat.
- Failed approach, recorded so it is not repeated: data-transfer of undecimated normals onto the decimated 38k Kestrel
  bodies (nearest/polynor/lnorproj all flipped corners, zebra p99 133-179 deg). Weakest bodies by zebra p99:
  kestrel_strike 71.8, kestrel_revenant 55.5, kestrel_lynx 49.0, noctra_azure 46.8 (decimated LOD0 body); next hypothesis:
  drop LOD0 body decimation as fq/vehicles did for Havoc/Vali, if the player-car LOD0 budget allows (+~40k tris).
- Tests: GitHub CI on a3e11d79 `== 983 tests, 0 failed ==` (logic) + asset validation + city matrix all green; local
  container run 983/1 (`test_drift_harbour_autopilot` fails here after `test_career2` or `test_city_01` even with every
  script reverted to 1c9080d7: container-specific, passes on the runner). Asset manifest 1450 records, 0 failing.
- Windows: `build-windows` PR run 46886051051 success, artifact `windows-build-d67d9f65...` (525 MB, until 2026-12-07).
- Docs: `docs/release/GPU_VALIDATION_PACKAGE_2026-12-02.md`, `docs/release/IOS_READINESS_2026-12-02.md`.
- Not done: Taksim/Nisantasi/Dolapdere architecture, Barcelona coastal pass, vehicle topology fixes, High launch peaks,
  Taksim/Dolapdere Low draws, human/device verification. The quality score was not re-scored (no GPU captures of the changes).

### Session 23, second phase (cloud, owner directive "work until 90/100")
Cloud review tool `tools/track_preview.py` (race-camera previews in Blender on the CPU; not game evidence) and four
project skills (`.claude/skills/`: road-ao-bake, vehicle-audit, track-preview, cloud-verify). Changes, each with
before/after previews in `evidence/cloud_preview/` and tests, all GPU VALIDATION PENDING:
- Taksim square (a012a130), Dolapdere industrial identity + retaining walls (dbad8b8e), Nisantasi landmark (b72646d6).
- Barcelona: Garraf limestone massif (af2cdab3), Sitges Port marina + Godot vertex-colour materials (42f24871).
- Kestrel Strike: un-subdivided LOD0 body (51e1a637): zebra stripes continuous at the same 78.7k triangles.
- Tried and dropped (no visible race-camera gain): Sitges hill, Montjuic terrain under the climbing road (the visible
  edge there is the road GLB's own flat shelf, B25).
- Process slip, fixed: af2cdab3 committed manifest records of uncommitted lane files (blender-assets validation red on
  42f24871); dbad8b8e and a012a130 committed those files, manifest 1485 records, 0 failing.
- Not re-scored: no GPU captures of any of it.
- Third phase (cloud): downshift rev-match blip (eab7158b, audio suites 42/0, listening test NOT RUN); Catalan street-name
  plaques on the four Barcelona tracks (d5817ace, 103 plaques, test_bcn_street_plaques). Vintage Bosfor bodies checked in
  zebra: clean, no change. Remote Control: no computer folder shared, so no GPU run from this session yet.
- CI note: on d5817ace two city-matrix jobs stalled 20 min inside actions/checkout (never reached import or tests; same
  jobs took ~2 min to check out on e63e7bf2). The cloud token cannot re-run jobs (HTTP 403); the next push re-runs them.

### Session 24 - cloud quality recovery (2026-12-03, owner PC off, baseline e0ec4c7d)
All GPU/iPhone-dependent items GPU VALIDATION PENDING; no score claimed.
- Galata: 33 first-row market shophouses -> stone apartments where they fit (2a9de9ec), Blender before/after looked at.
- Mobile memory (desktop estimates): road AO maps L8 (~21 -> 5.6 MB per 2048^2), 174 impostor atlases VRAM-compressed at
  512 px (~4.2 -> 0.17 MB each), shared car tail/tyre textures (~32 -> 8.4 MB, PSNR 44.9-51.5 dB), three reflection
  panoramas (PSNR >= 40 dB kept; day and City night stay lossless), Barcelona plaques 256 px; settings save atomic;
  test_mobile_readiness; TESTFLIGHT_CANDIDATE_CHECKLIST.md; HARDWARE_VALIDATION_CHECKLIST.md.
- Perf: Sitges marina and Garraf massif out of the planar road mirror (b52d157a).
- Gameplay: traffic lanes clamped to the local road span (99e7d364): Galata bend s ~1392 (-5.13/+4.87 m) put the +5 m
  lane on the kerb, stalled civilians pinned the racers (galata_sprint stuck 2 + teleport). Drift-session stucks: root
  cause found (bot handbrake pulse and sustain throttle stay on while the nose is 30-60 deg off the line), a per-event
  technique table passed alone but failed inside the full suite locally and on CI (chaotic sensitivity): reverted
  (d3ee3112) with its test; open.
- Hero car (noctra_sable) door/hood wobble: source panel shape, earlier fairing attempts rejected; needs a remodel or a
  cleaner source (owner). Race-start peaks and shader hitches: need GPU attribution before cutting anything.
- Quality recovery plan (docs/design/QUALITY_RECOVERY_PLAN_2026-12-03.md), cloud CPU frames only (GALLIVM_PERF=nopt,
  lighting_valid=true):
  - Guard rails (12f58821): render block in every sidecar, unlit-frame warning, golden manifest (11 RTX frames) and
    golden_compare.gd, review rules in CLAUDE.md/AGENTS.md.
  - Far-building pictures back to 1024 px (1f72a583); desktop detail profile for Taksim/Nisantasi/Dolapdere/Yildirim
    (33748ef5; phone profile unchanged).
  - Garage light rig (de537589): key 1.2 over fill 0.4, fill follows the camera, probe sees its own floor and three
    feathered strips; before/after on six paints in evidence/cloud_lavapipe/garage_rig_2026-12-03 (golden compare
    RANGE_BROKEN by design: other layout, darker hood; new GPU baseline is the owner's step).
  - Asphalt (47eddecb): TimeOfDay.ROAD_TONE linear table, markings/kerb by hour, crack line painted out of asphalt_02.
  - Car materials (86bc70e3): anisotropic filter on grazing textures, mipmaps on five shared maps, rival rims c0c0c0,
    LED rows on the ten no-UV modern tail lamps.
  - Menu stage at physical pixels (e6936c14), small screens keep their 3D pixels and phones are held through the 3D
    scale (f6fd9616; review found SE/XR at 0.48-0.59 of the old pixels). Docs e298298b.
  - CI on e6936c14: 1059 tests, 1 failed: test_drift_harbour_autopilot stuck=1 (the known chaotic drift-session stuck
    above; passes alone and with test_drift_fx locally, 3 of 3 runs).
  - Bogaz High cannot be rendered in the cloud any more: llvmpipe went past the 14 GB memory limit twice (13.5 GB RSS);
    road look checked on Low instead.

### Lane fx/perf (2026-12-03, owner PC, RTX 5060 Ti, base PR #14 head ad6a026c)
- Launch peaks after (desktop GPU, phone detail profile; not iPhone numbers): Bogaz High 518k -> 442k, Galata High
  463k -> 403k, Yildirim High 469k -> 427k, Taksim Low 279 -> 224 draws, Bogaz Low 285 -> 224 draws; Galata night High
  chase 471k -> 391k. Every chase and launch cell PASS except Bogaz Low launch primitives (243k / 230k, open; player car
  68.7k and landmarks not cut). Details, attribution and before/after: GRAPHICS_BENCHMARK.md "Perf lane fx/perf",
  evidence/perf_fx/, gpu_verify 20261203_213032, 20261203_220507, 20261203_221347, 20261203_222145.
- Code: MeshSplitter far HLOD past the light fade + neighbour merge; phone-profile rivals hard script LOD switch and
  LOD2/LOD3 mirror copies, mirror far 50 m on the phone profile; Low rivals LOD3 from 28 m with batched LOD3 wheels;
  parked-car LOD ends (phone High, Low); Bogaz far crowns 15 triangles, far house walls without bottom; Taksim back-row
  impostors per asset and 300 m ground cells. Tests added/updated: test_mesh_splitter_custom (merge, HLOD),
  test_car_asset (mirror_lod3), test_detail_profile (phone rivals script switch), test_perf_lane_c, test_race_scene.
- Taksim High night segfaults with the shared user-data cache from ~21:30 (PR #14's own tree too); isolated APPDATA runs fine.

### Lane fx/bogaz-low (2026-12-03, owner PC, RTX 5060 Ti, base fx/pr14-gpu 319114dc)
- Bogaz Low launch closed: car_launch night, 5 rivals, 2 runs each, private APPDATA, same settings before and after:
  243 128 / 243 194 -> 228 736 / 228 736 primitives (budget 230k), draws 223/224 -> 198. Chase 10 s after GO also
  cheaper: day 201.9k -> 191.9k, night 202.3k -> 192.4k (draws 213/217 -> 209/214). Desktop GPU, phone detail profile;
  not iPhone numbers. gpu_verify 20261203_234628 (before) and 20261203_235158 (after, with before/after sheets).
- Code: BogazShore cuts its five heavy layers (hills, houses, roofs, flat roofs, crowns) at z -200 into two nodes with
  their own boxes, so the half behind the start camera is culled (-9.5k at the launch, terrain normals kept across the
  cut); minimap skips track samples closer than 3 px (Bogaz's 4 m samples were 1 px chords: -4k HUD triangles);
  rpm gauge 72 arc chords per sweep instead of 120 (-1.2k). Nothing near the car changed: no LOD, landmark or density cut.
- Looked at: evidence/perf_fx/cmp_bogaz_low_start_night.jpg (start at GO + 3.3 s, before over after),
  cmp_bogaz_low_start_hud.png (minimap and gauge crops at full size) and the gpu_verify before/after sheets (day and
  night chase): the frames match. Attribution: evidence/perf_fx/db_before/after_boglow_low_launch3.27.json.
### Session 25, visual lane fx/visual (2026-12-03, RTX 5060 Ti desktop; desktop numbers are not iPhone numbers)
Defects from the PR #14 GPU run (evidence/gpu_verify/20261203_191912), each checked in real captures; before/after in
`evidence/screens/fx_visual/` (before = the PR #14 run frame, after = this branch, same scenario and preset):
- Garage "clipped STREET EMPIRE header": not in the game. The full 1920x1080 frames show the header whole; the contact
  sheet's black label bar covered the top 72 px of every tile. tools/gpu_verify.py now draws the label along the bottom.
  The lone SELECT slab under the stat bars now has the red chamfer outline (garage_hud.gd); phone layout unchanged
  (before_after_garage_*). 19.5:9 desktop not re-shot (style-only change).
- Yildirim night magenta/pixelated blocks: M_ShopInterior (shared window_atlas shader) let only the brightest painted
  goods glow, as loose coloured blocks. Shops now light the whole bay through the room interior mapping (one room per
  bay, blurred goods via a new emissive_blur mip bias, lower threshold, energy x0.75); lit rooms everywhere get a
  ceiling-lamp falloff; window atlas samplers anisotropic. Also changes the Dolapdere and City shop rows (looked at).
- Plates: Barcelona races put one of eight invented Spanish-style plates (four digits, three consonants, blank band, no
  emblem/stars; build_plates.py --city) on every car via CarMaterials.set_plate_picture (RaceScene.CITY_PLATES); Istanbul
  keeps 34 plates. Seen on the player car at Garraf (bcn_plate_garraf_day.jpg). test_car_materials covers it.
- Garraf massif: the planar profile UVs smeared the limestone into streaks on the slopes; M_Coast_Limestone is now
  object triplanar at the same 14 m tile (before_after_garraf_massif_triplanar.jpg).
- Checked, fine: Taksim Sun Column, tram and catenary sit on the plaza (taksim_square_column_tram.jpg); Sitges marina
  pontoons and boats sit on the water (sitges_marina_day.jpg).
- NOT fixed: Bogaz night pale-blue window rectangles (PhotoFronts Row_087, photo picture; the storefront-glass cool-LED
  tone was softened but did not change that spot); Dolapdere night pale balcony-door panel on bld_dd_f4 (not a hole: a
  ray probe of the GLB found none; material not pinned down); pure-black ground patches beside the Taksim square
  (s~2000, right) and the Nisantasi hairpin (s~470, left) with a black impostor side beyond: the probe hit M_Ground and
  SecondRow M_ImpostorAtlas, cause not found. Beyaz Konak itself was not framed cleanly (camera ended inside geometry).
- Capture note: windowed runs segfaulted at random while other lanes shared the user:// shader cache; with a private
  APPDATA every run passed. Use a per-lane APPDATA for parallel GPU lanes.

### Session 25b, visual lane fx/visual2 (2026-12-04, RTX 5060 Ti desktop; desktop numbers are not iPhone numbers)
Base origin/fx/pr14-gpu (319114dc) + origin/fx/visual (ee08b9f2) merged. Fixes the four blockers of the fx/visual review.
Before/after in `evidence/screens/fx_visual2/` (before = this branch with only fx/visual merged, after = this branch;
same fixed free cameras, same private user settings, 1920x1080, High). Each defect was located with a ray pick
(tod_tracks --red, now an exact ray/triangle pick over meshes and multimesh instances on the camera's layers, with
hit position, face side and visibility range) and fixed at the material:
- M_ShopInterior (window_atlas): emissive_blur 4.0 -> 1.5, interior_strength 1.0 -> 0.55: shelves and goods legible
  again, room depth kept (Yildirim, Dolapdere). By day the room's dim interior_day_light painted over the shop picture
  and every M_ShopInterior row read as dark empty glass: TimeOfDay now sets the room to 1 at night, 0.5 at sunset, 0 by
  day (City, Yildirim, Dolapdere, Eixample day re-shot: goods show behind the glass again).
- Pure-black ground (Taksim s~2000 right, Nisantasi s~470 left): the pick hit M_Ground (ground_0_0 / ground_-2_-3). The
  recipe's flat #2B2F36 multiplied the CC0 concrete scan (mean sRGB 75) to an albedo near 0.0015: black in shade by day,
  black everywhere at night. With the scan applied M_Ground now takes a neutral GROUND_TINT (0.80, 0.82, 0.86): concrete
  by day, dark textured ground at night. Smaller ground cells (light-per-object limit) were tested first and changed
  nothing (and cost 25 to 90 draws), so they were not kept. Applies to every track's ground.
- Bogaz night pale-blue rectangles: not PhotoFronts glass. The layer-aware pick hit SecondRow bld_ahsap_row_a_LOD2
  (M_ImpostorAtlas) lit windows with the cool LED tint (pixel 143,160,190 = glow_tint_cool). Cool windows now glow at
  0.55 of the warm ones in window_atlas (impostors and panes): 101,118,160, a dim cool window instead of a pale slab.
- Dolapdere balcony door (bld_dd_* lit room, M_WindowAtlas interior): room glow gets a soft knee
  (g / (1 + 0.4 g)), so the ceiling-lamp gradient shows instead of one clipped cream panel. The exact surface was not
  pinned by the pick (race frames vary run to run); the change is visible in the same frame before/after.
- Black impostor side: in the Taksim view it was the same black M_Ground lot behind the trees (pick at 1400,560 hit
  ground_0_0 at 45 m), fixed with the ground.
- Draws/primitives (High, chase 10 s after GO, desktop): unchanged within noise (Taksim night 305-312 draws, 346k prims;
  Yildirim day 271-274; all under 450k/500). Low not re-measured: material-only changes, no geometry or draw change.
- Tests: 1064 tests, 0 failed (headless).
- Not done: Bogaz cool window still reads blue (by design, dimmer); 19.5:9 and Low preset frames not re-shot.

### Session 25c, start/gear lane fx/r3-start (2026-12-04, RTX 5060 Ti desktop; desktop numbers are not iPhone numbers)
Base origin/fx/pr14-gpu (9d2040c7). GPU frames 10 s after GO showed gear 1 at 116 km/h (Dolapdere), 84 (Galata), 50 (Yildirim).
- Cause: the readout was right, the gearbox was wrong. The Tenko R (noctra_sable, the only car with a real gearbox) had
  1st = 2.4 x 3.2457, so 1st ran to 125 km/h and 2nd/3rd were only 25 km/h wide (shifts at 125/150/177/215/263). The long
  1st was what held 0-100 at 3.9 s; any realistic 1st made the car 2.8-3.1 s and traction-bound, which killed the nitro
  kick (gain 0.33 s, gate 0.5).
- Fix: progressive ratios 3.3/2.3/1.76/1.4/1.14/0.934 (6th and top speed unchanged; shifts at 91/130/170/214/263) plus a
  traction-control cap on the gearbox drive force (CarSpec.drive_force_limit_n = 10200 N, applied before nitro, scaled by
  the garage engine upgrade like the torque). Measured (headless 60 Hz): 0-100 3.92 -> 3.82 s, 90 % top 12.63 -> 12.78 s,
  top 286 km/h, nitro gain 60-120 0.60 -> 0.78 s, 60 km/h circle radius 26.8 -> 27.6 m. spec_sheet.json t100 3.82.
  test_gear_rpm now checks 1st ends below 105 km/h (91). Legacy cars (no gear_ratios) are untouched.
- Start: not a launch bug. Trace (tod_tracks --trace, windowed, galata/dolapdere/yildirim day+night,
  evidence/screens/fx_r3_start/trace_first10s_after.txt): the player always starts last (slot 6, see the iPhone screenshot
  README) and keeps pace or gains (Galata: passes the slot-5 car, 0.85 s ahead of it at 10 s; launch 24 km/h at 1 s vs
  20-30 for rivals). Galata "sideways" rivals are cars on the left of a left-hand bend, yaw to the tangent <= 10 deg,
  stuck count 0 for every car in all six runs. No grid, launch or AI change made; rivals untouched.
- Before/after: evidence/screens/fx_r3_start/before_after_{galata_day,dolapdere_night,yildirim_day}.jpg (before = run
  20261204_010608): HUD now 2 at 85 and 112 km/h, 1 at 47 km/h.
- Tests: 1064 tests, 0 failed (headless, before the test_gear_rpm check was added; test_vehicle re-run 18/0 after).
- Not done: car_launch perf capture not re-run (no geometry change); Low preset frames not re-shot.
### Lane fx/r3-speed: sense of speed (2026-12-04, RTX 5060 Ti desktop; desktop numbers are not iPhone numbers)
Base origin/fx/pr14-gpu 9d2040c7. Radial blur and always-on speed lines stay off (owner, 2026-11-30). Checked against the
5beffe7b golden speed reel first: chase_camera.gd is unchanged since 5beffe7b, so the golden build had no lower or closer
camera to bring back. Its extra speed cues were the edge blur (banned), nitro particle puffs that read as white smoke
(removed on purpose before) and the rivals' nitro OmniLight (removed for pipeline hitches, HITCHES.md). Tyre smoke on
drift and launch, the exhaust flames, the night underglow and wind pitch with speed were already in the build.
- Camera (chase_camera.gd): fov_top 68 -> 74 (12 deg wider at top speed instead of 6; at 200 km/h in the Tenko R
  about 70.4 instead of 66.2; nitro, punch and fov_cap_deg() unchanged, so wide phones still keep their edges);
  speed_drop_m 0.06 -> 0.14 (lower at speed, so more road moves under the lens); speed_shake_m 0.012 -> 0.018.
- Nitro (nitro_flame.gd): every car now gets a blue road glow pool behind the tips while nitro burns. It uses the
  lamp-pool shader (unshaded, additive, no light, one quad), so rival nitro shows from the chase camera without the
  OmniLight. The player keeps its light. test_fx checks the pool (shader material, hidden off, glowing on, hidden after).
- Capture: gameplay_reel --nitro=<s> (player burns nitro from <s> through RaceScene.force_player_nitro) and a
  player_nitro column in reel_meta.
- Evidence (evidence/screens/fx_r3_speed/): strip_sable_golden_before_after.jpg (rows: golden 5beffe7b, before,
  after, at 150/200/210 km/h, Bogaz night High, same reel setup as the golden pairs), strip_vanta_before_after.jpg,
  strip_player_nitro_before_after.jpg, plus reel_meta. 240 km/h was not reached: the autopilot tops out at 208-211 km/h
  on Bogaz in both builds and in the golden reel, so the third column is the top speed reached.
  Looked at: wider view and lower camera show more road, kerb barriers and facades at the edges at 200 km/h; the
  nitro frames show the blue pool on the wet road under the flames. Still mild in stills; the speed cue is mostly in motion.
- Budgets (gpu_verify 20261204_015555 quick, bogaz/galata/yildirim/city, low+high, compare 20261204_010608): 0 cells
  over budget. Launch Bogaz Low 228 606 -> 228 740 (230k), Yildirim High 398 027 -> 423 398 (peak at 8.6 s, wider
  view), Galata High 421 226 -> 416 314; chase Bogaz High night 332 674 -> 344 707 primitives.
- Tests: 1064 tests, 0 failed (headless, local).
- Not done: lane-dash or bollard rhythm (the Bogaz road already has centre dashes, lamp posts and kerb barriers at
  200 km/h); rival nitro pool not framed close up in a capture (covered by test_fx only).
### Session 26, layout lane fx/r3-layout (2026-12-04, RTX 5060 Ti desktop; desktop frames are not iPhone evidence)
Base origin/fx/pr14-gpu (9d2040c7). Garage and race HUD layout pass. Before/after in `evidence/screens/fx_r3_layout/`
(before = base code, after = this branch; same scenarios, same private user settings; garage_q85 desktop 1920x1080 and
phone 2796x1290 with the safe-area guide, garage, garage_premium, tod_tracks bogaz night at 1920x1080 and at 2796x1290
with --phone):
- Garage wallet (desktop): REP and CASH sit on a dark chamfered plate with a thin divider; the WALLET caption is gone
  (the icon, REP and CASH say it). Before, "100 000 $900 000" read as one number over the Galata tower and minarets and
  the caption ran into the icon over the photo. Phone layout unchanged.
- One STREET EMPIRE logo: the wall lettering (BrandSign, BrandTagline) is no longer built; the HUD logo top left stays.
  test_garage now checks the wall sign is absent.
- closeup_wheel (garage scenario): yaw 1.0, pitch 6, aimed through the garage's own pose (_pose_xform) so the near rear
  wheel sits at 0.53/0.50 of the frame: the whole rim, spokes and caliper over the golden's wheel region, no wing slab.
  golden_match.gd keeps the 5beffe7b pose. (Camera3D.unproject_position read the last drawn transform, so the solve
  projects itself.)
- garage_premium "other car" is arden_bruiser (Sledge, muscle): Tenko R shares the Vampa's mid-engine silhouette.
- Race HUD: the lap plate reads TUR 1/2, clock, "YARIŞ % 6" / "RACE 6%" (drift: "SÜRE"); "EN İYİ TUR 0:52.31" appears
  after the first lap instead of "EN İYİ --:--.--" (rendered as "-:-.-"). Race plates 0.84 alpha (were 0.74), racing-red
  edge on the lap plate. Touch: the camera button sits under pause (beside it, it ran 30 px into the lap plate at
  19.5:9); tod_tracks --phone adds the touch pads (autopilot races build none), so phone race frames show them.
- Not done: the best-lap row is not in a frame (the chase shot is 10 s after GO); Low preset race HUD and 16:9 phone race
  not re-shot; the touch NITRO button and the HUD nitro gauge both say NITRO (unchanged).
- Tests (headless, Windows desktop): full suite 1064 tests, 1 failed (test_ui expected the bare "33%"; updated to the
  captioned "RACE  33%"), then test_ui 7/7 and the garage, HUD and touch tests re-run green. Captures: all exit 0.
## Lane fx/r3-roster: roster variety and main menu (2026-12-04, base origin/fx/pr14-gpu 9d2040c7, lead Opus 5.5)
- Look-alike hulls: Vampa, Rombo and Tenko R are one vinish.dev body family (no other licensed body in the repo fits
  Vampa without a new download, so its id and model stay). Every model of a maker now has its own factory colour
  (`CarBrands.MODEL_PAINT` / `CarBrands.paint`, read by `BrandPaint.maker_paint`): Vampa titanium with gold calipers,
  Rombo giallo, Tenko R white with its stripes; Gallatin coupes blue / brick red / olive / gunmetal; Ashcombe saloons
  green / midnight / claret / glacier; Marigny hatches blue / yellow / teal; Lodos classics cream, hyacinth, bottle green,
  navy, maroon, sea foam. Only the default paint of an unpainted car changes (saved paint wins, car ids and saves
  untouched); rivals wear the same colours. Thumbnails re-rendered (ui_car_thumbs), manifest sha refreshed.
  New test: no two catalog cars of one maker share a factory paint (test_brand_ui).
- Classics: the six 1930s Lodos cars leave the street line-up: the garage strip and the < > stepping use
  `CarCatalog.garage_ids()` (street cars first, then a CLASSICS section card, then the heritage cars); their class line
  reads "1930s CLASSIC" in garage and menu (catalog class unchanged, so events and economy are untouched).
- Main menu: the grey cyclorama and red horizon line are gone; the stage builds the garage room (glass ring with the
  night skyline, sign wall, mezzanine, ceiling panels, polished concrete floor, turned so the sign wall stands behind
  the car, fog 0.012); the contact shadow now reads on the lit floor. Featured event name wraps to two lines instead of
  an ellipsis. Desktop district list hides when it would sit on the nav column (it overlapped SETTINGS and QUIT at
  1920x1080; the career screen and its city map carry the same progress). Nav buttons: leaning Anton, graphite slabs
  with a racing-red edge that thickens on hover/focus.
- Evidence (RTX 5060 Ti desktop, High, private APPDATA): `evidence/screens/roster_menu_before` (9d2040c7) and
  `evidence/screens/roster_menu` (this branch), scenario `devtools/scenarios/roster_menu.gd`, 1920x1080 and 2556x1179:
  menu, garage on six cars, strip end; side by side in `evidence/screens/roster_menu_compare` (plus thumbs_before/after).
- Tests (headless, targeted): test_brand_ui, test_ui_garage_brand, test_ui_main_menu (new featured/districts check),
  test_ui_menu_fixes, test_ui_fit, test_car_shop, test_ui, test_ui_r12, test_onboarding, test_reduced_motion,
  test_garage_look, test_menu_stage_pixels: all pass. Full suite left to CI.
- Not done: no new body or kit for Vampa (needs a licensed download, owner call); menu race budgets unaffected (menu only),
  menu GPU cost on a phone not measured.
### Lane fx/r3-facades (2026-12-04, owner PC, RTX 5060 Ti desktop; desktop numbers are not iPhone numbers)
Base origin/fx/pr14-gpu (9d2040c7). Side-district facades re-skinned without regenerating the kits and without touching
roads. Before/after in `evidence/fx_r3_facades/before_after/` (before = base scenes, after = this branch; same private
APPDATA user settings, phone detail profile, 1920x1080, High and Low, day and night; race frame 10 s after GO plus three
fixed free cameras per district: `--spot=150:0:3:9:35:8,600:0:3:-9:35:8,900:2:2.5:9:15:6`, Bogaz `260:2:4:-30:40:8,500:0:3:-20:30:5`).
- Balconies: the kit's LOD1 draws every railing as one solid iron box, which read as black/grey slabs along the canyon
  (LOD1 starts at 18 m on the phone profile, 10 m on Low). New `RailPanels` (world/city_01/rail_panels.gd) copies each
  LOD1 mesh once per asset, finds the vertical railing faces (0.75-1.15 m tall, >= 0.5 m wide, flat), writes rail UVs
  into them and swaps that surface to `shaders/rail_panel.gdshader`: bottom, mid and top rail plus balusters every
  13 cm are kept, the rest is cut; far away the balusters thicken back to the solid panel (no shimmer). Same surfaces,
  same index buffers, the importer's LOD index lists copied: no new draw call or triangle. `CityBuilder.lod1_rails`,
  on for Taksim, Nisantasi, Dolapdere and Yildirim (138 Taksim / 124 Yildirim LOD1 surfaces). Seen in
  ba_taksim_day_spot_1/_2 (iron railings where the black slabs were).
- Per-district palette and materials (CityBuilder.material_looks, four new CC0 Poly Haven 2k sets, md5-checked,
  recorded in ASSET_MANIFEST.json / THIRD_PARTY_LICENSES.md): Taksim warm coursed sandstone (seaworn_sandstone_brick)
  on the stone fronts and plinths, cream/honey lime render (white_plaster_02); Nisantasi pale limestone blocks
  (sandstone_blocks_05) instead of a blown-out white wall, white render toned down; Dolapdere exposed brick infill
  with plaster patches (red_brick_plaster_patch_02) on the faded apartman and workshop walls, grimier render;
  Yildirim pastel stucco apartman (white_plaster_02 with per-colour tints and high bay variation).
- Bogaz right-hand building's brown side wall (StreetFronts Row_086, ray pick): the row's side/back walls took the
  default clay plaster at 30 % saturation, one flat brown slab; now brick with plaster patches at full grain
  (photo_fronts.gd, Bogaz group). Landmark mosque: M_Stone pale coursed limestone (sandstone_blocks_05), quay square
  stone slabs instead of flat marble (ba_bogaz_day_spot_0). A blue_metal_plate dome texture was tried and dropped
  (navy dome). Yali and far mosque not changed.
- Budgets (chase view 10 s after GO, phone profile, before -> after): High taksim 228.7k/243 -> 228.3k/241,
  nisantasi 230.2k/203 -> same, dolapdere 225.3k/234 -> same, yildirim 259.4k/230 -> 260.1k/231, bogaz 290.8k/229 ->
  286.1k/226; Low taksim 135.9k/166 -> 136.1k/166, nisantasi 110.4k/133 -> 112.2k/131, dolapdere 121.6k/182 ->
  116.8k/172, yildirim 139.5k/161 -> 134.8k/156, bogaz 172.7k/180 -> 175.3k/183. All under 450k/500 and 230k/230.
- Tests: 1066 tests, 0 failed (headless, local); new test_rail_panels.
- Not done: shopfronts unchanged (they already have room interiors); the closed-glass cumba balconies of Yildirim stay
  window-atlas boxes; LOD2 impostor atlases keep the old paint (small tone step at 140 m); far mosque not textured.
## Lane fx/r4-body: Vampa and Rombo body kits (2026-12-04, base origin/fx/pr14-gpu 7879e90e, lead Opus 5.5)
- Problem: Vampa (bosfor_yildirim, "Hypercar"), Rombo (kestrel_vanta, "Mid-Engine Supercar") and Tenko R (noctra_sable,
  "Track Day Coupe") are one vinish.dev shell, so the garage hero read as a recoloured Tenko R. Every vinish/sketchfab
  body in the repo is already used by a car, so no unused licensed body was available; no download made.
- New `assets_src/pipeline/kit_vehicle.py` (same contract as deform_vehicle.py, run by rebuild_vehicles.py through the
  config "deform" block with "script": "kit_vehicle.py"; derived sources in the git-ignored vinish_cars/ardore/):
  - vampa: lower sharper nose, longer tail with ducktail, wider rear haunches, roof 5 % lower, the raised carbon engine
    deck (which carries the Tenko R wing) sloped into a fastback, a roof snorkel with black mouth and carbon lip, a
    paint dorsal fin from the snorkel to the tail, a black bonnet S-duct, carbon splitter with end plates, canards.
  - rombo: widebody (front +7 cm, rear +8 cm per side at the arches), carbon side skirts, black engine-cover louvres,
    bonnet vent slats, a deeper splitter; keeps its wing.
  Parts use the body's own materials (paint, Carbon, Mesh_Hex), so no material slot, material map, LOD rule, car id,
  spec, collision (spec body_size) or handling changes. LOD0 boxes: Vampa 2.145 x 4.573 x 1.160 m (source 2.145 x
  4.456 x 1.112, test tolerance 5 %), Rombo 2.157 x 4.491 x 1.160; LOD1/LOD2 within 0.1 m of LOD0; LOD3 remade.
  Tris LOD0 89.1k -> 89.5k (Vampa), 87.6k -> 88.2k (Rombo). Manifest notes and THIRD_PARTY_LICENSES rows say
  "body kit (kit_vehicle.py ...)"; credits line unchanged (CC BY, "Modified"). validate: 1508 records, 0 failing.
- Evidence: `evidence/fx_r4_body/renders/` (Blender Workbench renders of the shipped LOD0 GLBs, side / front 3/4 /
  rear 3/4, before and after, next to Tenko R; sheet_body_kits.jpg). Shape renders, not in-game look.
- Not done (owner PC disk C: had 0.2-1 GB free all lane, game/.godot is 1.7 GB, so no Godot import was possible):
  no garage captures next to Tenko R, no local test run (left to CI), no GPU budget check (car-only change, +0.4k/+0.6k
  LOD0 tris, LOD1-3 unchanged in size class).

### Lane fx/r4-blobs: road blobs (2026-12-04, base origin/fx/pr14-gpu 7879e90e, RTX 5060 Ti desktop, phone profile)
- Cause (tod_tracks --red ray pick, Taksim day, High and Low): the grey / beige / dark-blue ellipses next to and under
  the player car were `Geometry/Road/decals_*` surfaces with M_Manhole: build_road.py lays 24 manhole discs (0.35 m,
  14-gon, UV 0) and 16 drain grates per road build on every Istanbul track. The library built them as untextured
  slate-blue StandardMaterials (#3A3F47 metallic 0.3, grate metallic 0.6) that mirrored the sun (beige) and the sky in
  the car's shadow (blue), lighter than the asphalt. Not a decal node, shadow proxy, puddle, lamp pool or underglow.
- Fix (MaterialLibrary._standard, one place for every track and the kit street_manhole props): M_Manhole / M_Grate
  are dark worn cast iron (albedo 0.075 / 0.05, metallic 0, roughness 0.7, specular 0.3) with the asphalt_02 normal
  map in world metres, so the covers sit in the road grain instead of floating on it. No new texture, mesh or draw.
- Evidence: `evidence/fx_r4_blobs/` (before = GPU run 20261204_032442, after = this branch, same private APPDATA and
  settings): taksim_day[_low]_before_after.jpg, sheet_before_after_high.jpg / _low.jpg (8 tracks x day/night). No
  other track shows a similar blob before or after; night frames unchanged.
- Budgets (Low, chase view, before -> after prims/draws): taksim day 134.9k/163 -> 133.0k/164, city day 139.1k/167 ->
  145.8k/176 (frame 0.26 s later, different view), all 16 Low cells <= 178.4k/189; High all <= 288.4k/284.
- Tests (headless): test_road_look, test_city_01, test_istanbul_taksim, test_mobile_readiness, test_time_of_day,
  test_road_ao: 48 tests, 0 failed. Full suite left to CI.


## Round 4 lane fx/r4-showroom: garage and menu polish (2026-12-04)
- Window view: the skyline picture itself held two Galata towers and two domed mosques, and the ring tiled it 6 times
  (60 deg each), so one frame showed the tower twice. New garage_skyline_night.jpg (project-owned edit of
  far_city_night.jpg, second tower and dome cloned out, ASSET_MANIFEST record garage_skyline_night) on 4 copies of
  90 deg, band 1.5x taller about the skyline row so the photo keeps 2:1 and the horizon stays put. Rear 3/4 at 19.5:9
  now shows one tower and one mosque.
- Brighter room, same palette: panel spots 3.5 -> 4.5, sign wall wash 5.0 -> 7.5, sign wall concrete 0.42 -> 0.62 with
  normal 0.6 -> 0.3 (it read as dark brick), back rim 4.0 -> 6.0 with specular 0.25 (thin edge line on roof/shoulders).
- Turntable plate satin (roughness 0.6 -> 0.42, metallic_specular 0.25 -> 0.45): the probe's ceiling strips draw a soft
  sheen on the stage on every preset, the car stands on a lit stage instead of flat grey. This is the Low floor
  "reflection"; a real car reflection on Low needs the planar pass (about +100 draws on a 147-draw phone frame), not done.
  An analytic ceiling-panel floor mirror was tried and dropped: from the garage camera height the panels' reflections
  land below the frame.
- Already true, not changed: one STREET EMPIRE logo per screen (HUD only, test_garage checks no wall sign); QUIT hidden
  on iOS/Android (main_menu.gd `_quit_btn.visible`), the desktop phone-layout capture still shows it.
- Draws/primitives unchanged (garage overview Low phone 147 / 111.7k, High desktop 225 / 144.3k, RTX 5060 Ti desktop).
- Evidence: evidence/showroom_r4/ (before/after Low and High, 16:9 and 19.5:9, garage overview/front/rear34 and menu;
  new capture scenario showroom_r4). Tests: test_garage, test_garage_look, test_garage_photo, test_ui_main_menu pass
  locally; full suite on CI.

### Lane fx/r4-paint: Vampa paint on Low/phone (2026-12-04, base origin/fx/pr14-gpu 7879e90e, RTX 5060 Ti desktop; desktop numbers are not iPhone numbers)
- Cause of the white crumpled-foil blotches on the default Vampa (garage on every preset, menu hero): the clear coat.
  Godot keeps the clear-coat lobe near-mirror whatever clearcoat_roughness is, so a full coat (1.0) mirrored the garage
  probe strips and the studio sky through the small ripples of the licensed body. Ruled out by capture (garage_premium,
  Low, private APPDATA): flake normal map off, clearcoat_roughness 0.04 -> 0.15 / 0.30, base roughness 0.38 / 0.55,
  and area-weighted vertex normals recomputed for the paint (LOD0 and LOD1) all left the blotches; clearcoat 0.35 or 0
  removed them (`evidence/fx_r4_paint/compare/probe_*.jpg`). Not mesh_lod_bias or LOD1: the garage forces LOD0.
- Fix: `CarMaterials.PAINT_CLEAR` 1.0 -> 0.35 (paint and pillars, every car). Menu stage: the studio-photo paint pass
  (its softboxes made the same blotches on door, wing and arch) is dropped on the lite tier (Low and phone, one pass
  fewer) and reads a softer mip (REFLECTION_BLUR_MAX) on the full tier. Wet paint on Low: beads 0.2 -> 0.07, wet
  roughness 0.16 -> 0.22 (`set_wet(..., low)`), the white speckle on the rear deck in night races is much reduced; High
  unchanged.
- Evidence (before = 7879e90e behaviour, after = this branch, same build and settings): `evidence/fx_r4_paint/compare/`
  garage_low/high (overview, front, side, rear 3/4, other car, phone overview), menu_low/high (menu at 16:9 and
  2556x1179, garage on six cars), race_low_dolapdere_night, race_low_city_day, race_high_dolapdere_night (tod_tracks
  --phone, --phone-profile). Looked at: garage and rear 3/4 clean on Low and High; other cars no regression; menu hero
  clean but a little flatter than before.
- Tests (headless, local): test_car_materials (new test_low_wet_beads_are_shallower_and_coat_is_partial), test_garage,
  test_garage_fit, test_garage_look, test_garage_photo, test_menu_stage_pixels, test_ui_main_menu, test_wet_fx: all pass.
- Not done: a garbled light-grey strip in the Vampa bonnet geometry (front view, every preset) is mesh-level (not a
  material); the bonnet emblem stays off on Low (CarBadge Low rule); thumbnails not re-rendered.

### Lane fx/r4-lowdist: side districts on Low (2026-12-04, base origin/fx/pr14-gpu 7879e90e, RTX 5060 Ti desktop; desktop numbers are not iPhone numbers)
Why Low lost the round 3 facades, found in code and in the GPU frames:
- The phone-profile captures drew Low at render scale 0.67 (GraphicsPreset.effective_scale followed is_desktop()), so
  every Low "phone" frame was upscaled: stretched, pixelated brick (Dolapdere) and lost stucco grain. An iPhone draws Low
  at 1.0 (scaling is not confirmed on device). effective_scale now follows the phone profile, so `--phone-profile` runs
  render at the phone's scale; a desktop Low player without the flag keeps 0.67.
- Low switches to LOD2 impostors at 35 m (lod1_end_low_m); the impostor atlases keep the old flat paint. New
  `CityBuilder.impostor_walls` (on for Yildirim, Dolapdere, Taksim, Nisantasi): each impostor takes the texture, tint and
  tile of the largest wet_facade wall of its own LOD1 (`_largest_facade`, area weighted) and window_atlas.gdshader swaps the
  bright, warm/neutral atlas texels for it (windows, shops and glass keep the atlas; the hour's impostor tint still
  scales it). Same draws and triangles, one more texture read on impostors only. Also helps High beyond 140 m.
- Stretched/smeared facade UVs: the kit buildings stand at 10-45 degrees to the world axes (layout yaw, all four
  districts), but wet_facade projected on world axes, which stretched walls up to 1.4x and made the bay-tone hash change
  every metre along a rotated wall (the banded green smear on Yildirim High, the Dolapdere left block). wet_facade and the
  window rooms now project in the instance's own axes (MODEL_MATRIX yaw); heights stay world heights.
- Low LOD0 ended at 10 m: Yildirim only (the district with draw headroom) now keeps LOD0 to 18 m like the phone High
  profile. Taksim (226/230 draws at race start), Dolapdere and Nisantasi keep 10 m / 35 m.
- Not changed: the Low stucco normal strength (0.35, picked for no-MSAA sparkle), no sun shadows on Low.
Evidence: `evidence/gpu_verify/20261204_043831` (GPU_VERIFY.md, before/after sheets against 20261204_032442 for the four
districts, Low and High, day and night; 0 cells over budget), crops `evidence/fx_r4_lowdist/cmp_*.jpg` (left before,
right after, Low day) and after close-ups `after_*_spot_*.jpg` / `after_*_facade.jpg` (Yildirim, Dolapdere, Low and High).
Low before is 0.67 scale, after 1.0 plus the art changes; High before/after (1.0 both) shows the art changes alone.
Budgets, phone profile, chase view (before -> after): Low yildirim day 143.0k/182 -> 164.7k/184, dolapdere 124.3k/198 ->
127.5k/199, taksim 142.3k/186 -> 143.4k/190, nisantasi 114.8k/142 -> 114.9k/144; race start peak Low yildirim 164.0k/131 ->
173.6k/134, dolapdere 146.7k/204, taksim 168.6k/226, nisantasi 138.7k/206 (unchanged); High all under 450k/500
(yildirim launch 422.7k/149). Frame time on the desktop rose about 0.3-1 ms avg on Low (1.0 instead of 0.67 scale).
Tests (headless, targeted): test_rail_panels (new test_impostor_wall_is_the_largest_lod1_facade), test_settings,
test_perf_presets, test_world_materials, test_istanbul_yildirim, test_istanbul_dolapdere: all pass. Full suite on CI.
