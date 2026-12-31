# Versions (2026-12-29)

- **1.3.1** is the branch `release/ios-1.3.1` (b5c2b145, from the owner's account): the game code of main at `99318bf5` with `MARKETING_VERSION` 1.3.1, "for App Review". Whether it was uploaded or sent for review is not known here. The App Store text and the privacy section in `docs/STORE_1.3.0.md` and `docs/pages/privacy.html` describe exactly that code, so they are the texts for 1.3.1.
- **Everything merged into main after `99318bf5`** (the gap-list work: speed unit, rating ask, crash note, and what follows) belongs to the version after 1.3.1 and is not in those texts. main's `web/ios/project.yml` still says 1.3.0; the owner picks the next version number.
- A TestFlight build from main reports main's version in its "Verified" line, today 1.3.0 unless the owner bumps it; App Store Connect refuses a build whose version is lower than one already sent for review.

# Maps that differ (branch se/maps from se/clip, 2026-12-30/31, cloud session)

main stays at 015a5963. The skeleton: per-place and along-the-lap road width (`Place.width`, a lateral warp in `Track.at/near`), open sides with no houses (`Place.open`: water, drop, forest, rock), a climb profile (`Place.climb`, `climbAt`), a strait through the lap (`Place.strait`), a mountain road with no town (`street.wild`, world/wild.ts), hillside terraces (`street.terraces`). Rebuilt: Bosphorus (wide, suspension bridge 40 m over the strait, low bridge home, no tunnel), Balat (narrow lanes up a 42 m hill above the Golden Horn), new Uludag (forest, hairpins, rock face, drop with guard rail, a town in the valley, snow up top). Each place has its own light and air (`AIR` in world/hour.ts).

## What gets wiped, and why (one list; add to it whenever a lap changes)

Only what a changed lap makes meaningless. Stars, places, money, cars and every other road's bests stay.

| What | Where | Why | How |
|---|---|---|---|
| Best times and ghosts of every event on Bosphorus (`coast`), Balat, and (Dec 31) Beyoglu, Nisantasi, Galata, Bagdat, then Yildirim, Tokyo, Napoli, Como, Roma, Osaka, Kyoto, Izmir and Ankara (new laps or new road widths) | `readSave` in career.ts (`MAP_REV` in place.ts: all fifteen at 2; `Save.maps`), ghost keys get `@2` | the laps were rebuilt | dropped once, when a save older than the rebuild is read |
| Best and drift score of c1e4, c2e3, c7e4 | `MOVED` in career.ts | these drifts moved from the Bosphorus to Galata (c1e4) and Beyoglu (c2e3, c7e4): the new Bosphorus bends are too wide to hold a slide | dropped once, same rule |
| Best and score of the chases c4e4 and c6e1 | `MOVED` in career.ts | moved off the new, narrow Beyoglu (to Bagdat and Nisantasi): three police cars boxed a good driver in | dropped once, same rule |
| Best and drift score of c11e3 | `MOVED` in career.ts | moved from the new 18 m Bagdat to Nisantasi: a car left alone scored a podium on the wide avenue | dropped once, same rule |
| Game Center: times on the rebuilt roads go to new boards `se.best.coast2`, `se.best.balat2`, `se.best.beyoglu2`, `se.best.nisantasi2`, `se.best.galata2`, `se.best.bagdat2`, and (Dec 31) `se.best.yildirim2`, `se.best.tokyo2`, `se.best.napoli2`, `se.best.como2`, `se.best.roma2`, `se.best.osaka2`, `se.best.kyoto2`, `se.best.izmir2`, `se.best.ankara2`; Uludag has `se.best.uludag` | ios/GameCenter.swift | old boards hold times on the old laps | the owner must create these sixteen boards in App Store Connect |

Not wiped: c15e4 (Balat) is a knockout again instead of a drag (the quay no longer runs 402 m); its stars stay, and its best is already dropped with Balat's. Uludag is new, so it has nothing to drop; it joins the daily and weekly pool from 2027-01-11 (no released version has that pool yet).

## Balance and checks

- Tight lanes and hairpins: the car follows less of the bend by itself (`tight()` in sim.ts) and a hard knock cuts the throttle for a moment (`WALL.stun`). A car left to the walls is 12 % behind a driven one in Balat, 34 % on Uludag (it was 5 %).
- Phone budget (`tools/budget.mjs`, cloud renderer, so the counts not the speed): all three under 450k triangles and 250 draws, Balat closest (about 406k).
- Pictures: /mnt/project-files/street-empire/shots/m36-maps and m37-maps.

# Body kit, race replay, replay video (branches se/parts, se/replay, se/clip, 2026-12-30, cloud session)

For the version after 1.4.0; main stays at 015a5963 until the 1.4.0 upload has started. The branches stack: se/clip contains se/replay, which contains se/parts.

- **Body kit (se/parts):** `Look.kit` 0-3: a black front lip; the lip and body-colour side skirts; the full kit with a wider splitter and a rear diffuser with strakes. `kitFor()` in `src/car/look.ts` measures each car's own body (a depth map of its triangles) so the parts sit on it; the meshes ride with the wing (shared per car and design). Garage tab "Kasa kiti", 7.000 a level. The wing choice (lip, low, tall) was already there. Seen on all 15 cars; subtle on cars whose factory front is already aggressive (Kagero), clearer on Lumessa, Yakamoz, Funke.
- **Replay (se/replay):** `src/race/replay.ts`. `Tape` samples every number/flag field of every car, the police and the two roadblock cars, the traffic and the knocked cones (as changes) 10 times a second; between samples positions follow the recorded speeds (Hermite), so the error is about a millimetre on average (tests/replay.test.ts). `begin()` keeps the race as it is (exact, Float64) and `finish()` puts it back, so the race behind the result screen drives on as if nobody had watched (tested). `Director` cuts between trackside, chase, wheel, overhead and orbit shots; a trackside spot is chosen where the line to the car stays over the road. View hook: `RaceView.director`. UI: result screen button `#f-replay` (in place of the photo button; the photo is in the replay bar; online keeps the photo), bar `#replay`: play/pause, start again, 1x/½x/¼x, scrub, camera, video, photo, back.
- **Replay video (se/clip), NOT built on a Mac yet:** `src/clip.ts` copies each drawn frame into a 2D canvas (at most 1280 wide, game name in the corner, as on photos) and records it with `MediaRecorder` with the game's sound (`Sound.tap()`), at most 30 s. MP4 with AAC is tried first (what iOS records); in the app any MP4 comes before WebM. In the cloud Chromium, MP4 with Opus sound lost its picture, so a browser without AAC records WebM (checked: picture and sound). `ios/App.swift` `shareVideo` writes the file and opens the share sheet; the photo-library text now names videos too. To check on the phone: the Video button shows, the share sheet offers Save Video, the file plays with sound, nothing stutters while recording.

# Store art, look fixes, music, reverse races (branch se/store, 2026-12-30, cloud session)

The owner wants the gaps closed before the next upload, so 1.4.0 has not been uploaded yet and this branch goes into main as part of it. Checked on the cloud CPU renderer only, never on an iPhone.

- **Snow was missing half the town.** The dressing shader (signs, arcades, shutters, barriers, parked detail) did not compile in snow: a local called `patch` is a reserved word in GLSL ES 3.0. Every snowy race since snow came in drew sky through Yildiz Pasaji and lost every sign. Fixed in `world/shader.ts` (`SNOW_DUST`). `tests/glsl_words.test.ts` now fails on any such name in shader text, and `tools/qa_shaders.mjs` loads every road at every hour and weather and prints any shader that fails: all 15 roads clean in rainy night, sunset, day and snow (60 of 60).
- **Store pictures** (`tools/store_shots.mjs`): the chase waits for the roadblock across the street (`__race.block`, metres to it), the chase clock and the garage header are hidden under the headline (`css` per scene), the snow picture waits for clear road (`__race.gap`, metres to the nearest car). Run them with `WAIT=2500000` on the cloud CPU renderer; a 3x frame takes seconds.
- **Look, no added draws or triangles:** by day Balat's shops show a drawn room behind glass, not a night-lit pane (`houses.ts`); painted walls and painted boards get grain and soft mottling (`wall()` in `shader.ts`); by day a shop sits darker than the street with more reflection; Lake Como's ridges get woods, bare rock up high and snow on the far crest (`italy.ts` `ridge`, vertex colour only).
- **People:** looked at closely, left as they are (eight scanned figures, nine activities, shadows by day).
- **Music:** two new tunes made in code (`audio/music.ts`): `neon` for Japan's dry nights, `sun` for day and sunset races. `trackFor` picks chase, then rain, then sun, then neon, then the streamed track. About 10 MB more audio memory. Nobody has listened yet.
- **Reverse races:** `new Track(place, true)` is the same road taken the other way (s counted back from the line, d to the other side) with its side lanes moved along; `Track.base` is the forward road the town is laid out on and `Track.fwd(s)` converts. World, street sounds, tunnel and quay lookups, police lamp walls and smash spots use the forward road. No jumps in a reverse race; barrier arrows are mirrored (`Layout.reverse`). Six longer circuit races are reversed (`REVERSE` in `career.ts`: c5e4, c6e3, c8e4, c11e1, c14e2, c23e1); none is a ranked two-lap race, so leaderboards are untouched. `tests/reverse.test.ts` checks the geometry on all 15 roads and drives each road both ways. A best time a player set on one of these six before 1.4.0 was set the forward way.
- **Alternate app icons (merged from se/icons, not yet built on a Mac):** `ios/Assets.xcassets/AppIcon-Night.appiconset` and `AppIcon-Sunset.appiconset`, named in `ios/project.yml` by `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES` with `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS: YES`. They are for App Store Connect's product page tests; the game has no icon picker. If build-ios fails on the asset catalog, take them out: delete those two lines from `project.yml` and the two `.appiconset` folders (or revert the merge commit of se/icons); nothing else uses them.
- **Main after this round:** se/store and se/icons merged; version still 1.4.0 (nothing of 1.4.0 has been uploaded). Full check PASS on se/store at `d255be78`; the merge with se/icons adds only the icons, `project.yml` and `lab.ts`'s `bg=none`.
- **In-car view:** the bonnet camera already exists (Settings, camera). A cockpit view would need modelled interiors for every car: left out.
- **Not done, with the reason:** body parts (bumpers, skirts, spoilers) need new shapes fitted to each of the cars and checked one by one; a shareable replay needs recording every car, a replay camera and a video bridge on iOS. Both are bigger than one round.

# Gap-list work on main, after 1.3.1 (2026-12-29, cloud session)

Order and background: the Claude Doc "Street Empire eksik listesi". Each item is merged on its own once the full check passes on top of the latest main.
1. **Speed unit, rating ask, crash note** (`523bdd8d`): Settings > Speed unit (km/h or mph, first guessed from en-US/en-GB); `src/review.ts` asks the shell for the rating box after an earned win (8 races, 120 days apart), `ios/App.swift` once a version (SKStoreReviewController, proven only by a Mac build); `src/measure.ts` notes a run that ended without going to the background (`crash` line, kept on the phone). Checked: tsc, 189 tests, build, first60 TR/EN 852x393, qa_results, qa_flow pay, budget Yildirim day and Tokyo night. Pictures: `shots/m19-gaps1/`.
2. **Cloud save rule** (`564b8e85`): `src/cloud.ts` keeps whichever save is further on (stars, then races, then money; a tie keeps the phone's), puts the other aside under `se.save.other` and never deletes it; an unreadable save is never chosen; it never restarts the game in the middle of a race. Without the iOS bridge it does nothing. The bridge (`ios/CloudSave.swift`, iCloud key-value storage) and the entitlement are on branch **se/icloud**, kept out of main: the owner first turns on iCloud (key-value storage) for the app ID in the developer account; then a Mac build and a test on two devices.
3. **Daily and weekly races from every road and car** (`0e331386`, `0980ca98`): from **11 Jan 2027** (week 2027-W02) both draw from fixed lists of all 15 roads and 14 cars; before that they are the same races as in 1.3.1. Round the City keeps its Istanbul list. Weekly times from W02 go to a new Game Center board **se.weekly2** (create it in App Store Connect as a recurring weekly board, like se.weekly), because 1.3.1 phones still race the old pool. If the next version ships later than 11 Jan, nothing breaks: phones on 1.3.1 and on the new version simply race different weekly roads until everyone updates.
Checked for 2 and 3 together: tsc, 193 tests, build, first60 TR/EN 852x393, qa_results, qa_flow pay, budget Izmir night.
4. **Today's three tasks** (`0b2fb2a9`, `456fc56a`): `src/tasks.ts`, three a day drawn by the date from eight short ones, each pays 1,500 to 2,500 once, nothing lost by skipping one; counted on career, daily and weekly races. A row under the day's and week's races shows them; the result screen names a finished one and adds its pay. Pictures: `shots/m20-tasks/`.
5. **Photo and share** (`0f20a47a`): a camera button in the garage and on the result screen; `src/photo.ts` reads the 3D picture right after a frame (no extra GPU memory), adds the name in a corner and hands a JPEG to the iOS share sheet (`ios/App.swift` `share`, `NSPhotoLibraryAddUsageDescription` added in project.yml so Save Image does not crash). Swift side proven only by a Mac build; check on the phone: the sheet opens, Save Image works.
Checked for 4 and 5 together: tsc, 196 tests, build, first60 TR/EN, qa_results, qa_flow pay (passed on the retry; the first run hit the known flaky triple-retry line), budget Ankara night.
6. **Bosfor Yakamoz, a nineties family saloon** (`fadf4d87`…`90699db7`): our own design (FLEET_BRIEF row), rear drive, the slowest and cheapest car to buy (25,000), own small four-cylinder voice `i4c`, targets on every road. Not in the daily/weekly lent lists. Triangles like the other full-size cars (race 72k). Check on the phone: in the garage its flat roof mirrors the ceiling lamps and the clear glass can make it look roofless at a glance. Pictures: `shots/m21-yakamoz/`. Checked: tsc, 196 tests, build, first60 TR/EN, qa_results (passed when run alone; the run beside other browser work failed one line), qa_flow pay, budget Balat night.
7. **Online prize** (`1276ec02`): 3,000 / 2,000 / 1,200 / 600 by place for the first five online races a day, only when another person raced; no change to the messages between phones, so TALK and the Game Center player group stay. **Drift online is not built**: it needs each phone to share its drift score and a new result rule, which changes the online messages (TALK and the player group in `ios/GameCenter.swift` must move together) and wants a test on two phones.
8. **Neon and stickers** (`87afea7b`): neon under the car (5 colours, 4,000 each, one draw), stickers in the paint shader (race roundel, arrows, chequers). Cash only; a paid pack would be a product the owner makes in App Store Connect. Pictures: `shots/m22-neon/`. Seen in the cloud browser on Beyoğlu-type roads and before this work: large blue-grey shards on the pavement in some race pictures (also in `shots/m19-gaps1/hud_852x393_en.png`), probably the CPU renderer; check on the phone.
Checked for 7 and 8 together: tsc, 197 tests, build, first60 TR/EN, qa_results, qa_flow pay (passed on the retry), budget Coast night.
9. **Steering help, text size, colours** (`58ba9d32`): Settings rows Steering help (Strong: the car follows 72% of the bend, normal 50%, and eases back from the edge of the road with the thumbs off; player only, never online), Text size (Large), Colours (Colour-blind friendly: blue and orange for green and red). Targets unchanged: every other car and every target run keeps the plain help (tests/help.test.ts), so tools/targets.ts needed no new run. Pictures: `shots/m23-access/`. Checked: tsc, 199 tests, build, first60 TR/EN, qa_results, qa_flow pay (the first run failed one line, the retry and a third run passed: the known flaky lines), budget Tokyo night.
10. **Snow and the Winter Trial** (`960e87ea`): snowy nights (`RaceEvent.snow`, `?snow`): falling flakes (two draws), a pale cold haze, snow on everything facing up and on the pavements, banks along the kerbs and slush on the road; driven and timed as wet. From week 2027-W02, a night trial in a December to February week is snowy two times in three ("Winter Trial"); earlier weeks unchanged. `tools/budget.mjs` takes `SNOW=1`. Pictures: `shots/m24-snow/`. Check on the phone: heat in snow, and whether the flakes read well.
11. **Manual gears** (`c3b260f6`, from the gap list's open part): Settings > Gears Automatic/Manual; manual shows + and − over the nitro (E/Q, PageUp/PageDown, gamepad Y); no pull past the top of a gear, weak pull below its range; player only, never online or in target runs. Picture: `shots/m23-access/hud_manual_852x393_tr.png`. Check on the phone whether the buttons sit well under the thumb.
12. **Online drift** is on branch **se/online-drift**, not in main: it changes the online messages (TALK 4 to 5) and the Game Center player group (152 to 153) together, so only a test on two phones can show it works.
- **Online check in the cloud (2026-12-29):** `tools/online.mjs` (scale 0.3) times out on this cloud machine on both 99318bf5 and today's main, waiting for two CPU-drawn pages to finish a race. With scale 0.08 and long waits both builds race together, finish and start the rematch; the "X left" note shows for 3 s and the tool's poll missed it twice on main (once caught on 99318bf5). `tools/online_leave.mjs` records every note: on main "Ada ayrıldı" shows 17 s after the other page closes. So online play did not break; the misses are the slow machine. The real check is two iPhones.
- **iPad, prepared but switched off:** the screens were checked at 1180x820 (iPad landscape, `shots/m25-ipad/`): menu, garage, race list, race, result and settings fit; the result's photo button now sits beside Retry and Menu on wide screens. `ios/project.yml` carries the iPad orientations, but `TARGETED_DEVICE_FAMILY` stays `"1"` (iPhone only). To turn iPad on: set it to `"1,2"`, test on an iPad, and add iPad screenshots in App Store Connect, which Apple then requires. The owner's decision.
- **Pearl paint** (`dc7b9c11`): Garage > Finish > Pearl, in-game cash like the other finishes; three's thin-film iridescence on the one car that wears it, so the colour shifts with the angle. Only the idea came from the owner's reference picture. Pictures: `shots/m26-pearl/`. Check on the phone how it reads in the garage light.
- **Sweep, Dec 30 (merged to main from `se/pigeons`; full check passed at `3ae5eb46`):** the blue-grey 'pavement shards' were the pigeons going up through the camera (also in 1.3.1); they now fly away over the pavement, darker at night, and shrink near the lens (`shots/m27-pigeons/`). The garage header logo ran over the Menu chip in every language since the photo button came in; fixed (`shots/m28-bigtext/`). New test: manual gears with strong steering help. The Yakamoz roof is in the model end to end (it only reads thin against the white lab floor). qa_flow pay passes alone (4 of 4) but can fail once inside the full-check sequence; the failing line is not captured yet.
- **Career by day** (`14aeb706`): 18 races, about one a chapter, run in daylight where the name fits (never wet, never Tokyo or Osaka). Phone budget PASS by day at Beyoglu, Naples, Como, Rome, Galata and Kyoto. Pictures: `shots/m29-day/`.
- **Drag race** (`23e86a17`): two cars side by side, 402 m from the line on the start straight, on the 8 roads with no bend tighter than 350 m there; five career knockouts became drags and Quick Race has it. Pictures: `shots/m30-drag/`.
- **Version 1.4.0** set in `web/ios/project.yml` (MARKETING_VERSION). The build number is the workflow's run number (`CURRENT_PROJECT_VERSION=$GITHUB_RUN_NUMBER` in build-ios.yml), so it rises with every run and cannot repeat an earlier upload; a local Xcode build would use the file's `1` and must not be uploaded. Since 1.3.1 (b5c2b145) `web/ios/` changed in App.swift (rating ask, share sheet), GameCenter.swift (board `se.weekly2`) and project.yml (photo-library add text, iPad orientations with iPad still off, version): only a Mac build proves them.
- **Shop and store work, branch `se/store` (full check PASS at `8ca386ed`, every step first try; merge after the 1.4.0 upload has started):** new App Store pictures in `tools/store_shots.mjs` scenes streets, police, neon, tokyo, snow, day, weekly (tr and en, 2868x1320; copies in `shots/m31-store/store_tr|store_en`; on the cloud CPU renderer run them with `WAIT=900000`). the starter pack is offered once on the result of a win (a small card over the car, never a screen of its own; nothing if the App Store gives no price; never again once seen). New one-time product **`bosphorus_night_pack`**, "Boğaz gecesi / Bosphorus night": neon (all colours), the three stickers and pearl free on every car, a teal neon of its own and three paints (Bosphorus navy, Ferry teal, Bridge gold). Neon, stickers and pearl stay for game cash without it. Hidden until App Store Connect has the product. To open it there: In-App Purchase, Non-Consumable, Product ID `bosphorus_night_pack`, reference name "Bosphorus night", suggested price tier 99,99 TRY / 2.99 USD (the plan's starter-pack range is 49,99-99,99 TRY), display name tr "Boğaz gecesi" / en "Bosphorus night", description tr "Her arabada neon, çıkartma, sedef ve özel renkler." (50 characters) / en "Neon, stickers, pearl and new paints for every car." (51); Apple allows 55. ios/Store.swift lists the new id, so only a Mac build proves it. Store text for 1.4.0 in six languages: `docs/STORE_1.4.0.md`. Two alternative app icons are on their own branch `se/icons` (project.yml changes: merge after a build-ios run of that branch passes); pictures in `shots/m31-store/`.

# Merge state and TestFlight from main (2026-12-29, cloud session)

- **Everything is on main.** No open pull requests. `se/yildirim`, `se/measure`, `se/weekly`, `se/contact-wheelwell` are deleted; their work is in main (Weekly Trial, measurement with nothing sent, privacy and support links). Three old branches stay unmerged on purpose: `chatgpt/premium-production` (1 commit, a WIP backup from 2026-12-08, 1047 behind), `codex/se-recovery-20` and `codex/street-finish-15` (754 and 861 own commits on a line that split from main on 2026-12-10, 439 behind): older, competing versions of the game.
- **1.3.0 texts:** the App Store listing for what main holds is at the top of `docs/STORE_1.3.0.md` (TR and EN); `docs/pages/privacy.html` has a 1.3.0 section in both languages. Both are drafts: publishing the page (the `pages` branch) and the store text are the owner's.
- **A push to main** runs only `ci.yml` (install, build, tests). `build-ios.yml` runs only when started by hand, and uploads only with `upload=true`.
- The old paste message further down (se/yildirim, game=web) is void.

**Message for Claude Code on the owner's computer (TestFlight only):**

```
Street Empire'ı main'den TestFlight'a yükle. Repo: berkdemirokk/midnight-syndicate, dal: main.
1) `git fetch origin main` ve `git log --oneline origin/main -5` ile main'in son commit'ini gör. web/docs/HANDOFF.md'nin en üstünde "Last checked on main" satırındaki commit'ten sonra gelen commit'ler varsa, önce web klasöründe `npm ci && npx tsc --noEmit && npm test && npm run build` çalıştır; biri başarısızsa dur ve bana sor.
2) `gh workflow run build-ios.yml --repo berkdemirokk/midnight-syndicate --ref main -f upload=true`
3) `gh run list --workflow build-ios.yml --repo berkdemirokk/midnight-syndicate -L 1` ile run'ı bul, `gh run watch <id>` ile izle. "Web game, archive and upload" işi yeşil bitmeli; "Verified <sürüm> (...)" satırını ve sonucu bana söyle. Sürüm web/ios/project.yml'deki MARKETING_VERSION'dır; 1.3.1 incelemeye gittiyse main'de daha yüksek bir sürüm gerekir, o zaman dur ve bana sor.
Sınırlar: yalnızca TestFlight'a yükleme. App Store'a incelemeye gönderme yok, force-push yok, dal silme yok, secret'lara dokunma yok. Hata olursa düzeltmeye çalışmadan önce bana göster.
```

- **Last checked on main:** `c09b1513` = version 1.4.0 (code: everything above up to the drag race; later commits change only `web/docs/`), cloud CPU renderer, not an iPhone: tsc clean, 205/205 tests, build OK, first60 PASS at 852x393 in TR and EN, qa_results all ok, qa_flow pay PASS on its retry, budget PASS Izmir night. Each earlier item was checked the same way when it went in (list above).

# Paving, tunnel echo, bad pixels, finish shot (branch se/picture, 2026-12-29 last)

- **Paving by day:** stones stay drawn further out (by their size, `road.ts` setts), soft wear beyond; the side lane is dry when the road is dry.
- **Tunnel echo:** the first version was no louder than the street when measured. Now the echo alone is about 6-7 dB over it (`space.ts` tube; `node tools/audio_render.mjs v8 --tour --place=roma --only=reflect`, fifth stop).
- **Bad pixels:** street pieces with a zero normal wrote NaN, a black and white speck. Guarded in `world/shader.ts`; `tools/qa_nan.mjs` finds such pixels and their mesh. All 15 roads clean.
- **Finish shot:** the ramps are not drawn after the flag (the car goes round them), except with reduced motion.
- **Smoke:** thins out evenly; tail lamps tint it little by day.
- **Checked:** two-player online race on the tunnel build PASS; day load of all 15 roads at most 405k triangles, 153 draws (desktop count, phone settings). Not run on an iPhone.

# A tunnel on every lap, day paint, shade (branch se/picture, 2026-12-29 later)

- Plan and what the pictures lacked: `docs/plans/2026-12-29-asphalt-look.md`.
- **Tunnel:** `TUNNEL` in `src/race/place.ts` (from, to), built by `world/tunnel.ts` in two draws, a style for each city. Look only, the walls the cars are held by did not change. `Layout.lot()` answers with a lot of kind `tunnel` there and `driven()` is true on its footway, so the street builds nothing in it. Rain, headlamp ticks and walkers stop at the portals; the echo is louder (`audio.ts`). Review: `?auto&race&fxdemo=tunnel&from=<metres before>&at=<seconds>`, the picture stands still.
- **Paint:** by day panels that look down go dark and the mirror is stronger; inside the tunnel (`streetTube`) a car mirrors lamps at every hour.
- **Day light:** more and greyer sky light in the shade (`hour.ts`). **Speed:** edge blur from 120 km/h instead of 145.
- **Load, desktop count, phone settings, night rain:** at most 415k triangles and 159 draws at the seconds measured.
- **Not done:** no iPhone run; the echo has not been listened to.

# Eight cars, level houses, long lens (branch se/picture, 2026-12-29)

- **Houses step up a slope:** while `Bag.home` is set, everything above the foot of a house is held at one height (`gloss.w`, or the third part of `ax` for fronts; read as `hlLev`). What stands on the pavement must be built with `stand(..., false)`. Level edges are not split, which freed about 30k to 80k triangles a frame.
- **Eight cars in a circuit** (`FIELD`, `WINDS`): the player starts sixth, two line up behind. All 15 roads, phone settings, night rain, desktop count: at most 414k triangles and 160 draws at the seconds measured.
- **Night:** the player's beams light the paint of cars ahead (`damage.ts`). **Damage:** dents are shaded per pixel, scuffs keep the paint's colour.
- **Finish shot:** long lens (`uLens`), film grain (`uGrain`); both off in battery saving, grain off with reduced motion. The car goes round a ramp past the flag.
- **Burst:** `BURST_PULL` 9.8 makes it worth what holding the bar down is worth (0.02 s over two laps, twelve runs), so records compare. Builds before this had a slightly stronger one.
- **Online:** the host lets a guest's burst and full turn reach the computer's cars. The messages did not change.
- **Open:** no iPhone run. Loading a road with hills computes them behind the loading screen (about 0.1 s of it in Node).

# Only Three.js, hills, real places, moments, wet cars (branch se/picture, 2026-12-28 late)

- **The Godot game is gone** from the repository (last at 79c944e7a). `ci.yml` checks types, build and tests of `web/`; `build-ios.yml` builds only the web game, only when started by hand, and uploads only with `upload=true`.
- **Hills:** `src/race/world/hills.ts`, for the eye only. Rules, targets, ghosts and online play stay flat; the last line of every vertex shader raises the vertex. Anything placed on the screen by hand goes through `seen()`. Review with `?flat`. Houses lean with the street (up to 13 percent) instead of stepping: every facade part would need its house's number.
- **Real places:** `docs/plans/2026-12-28-real-places.md` holds the research per road and the ranked list; all 20 items are in, some details are by eye.
- **Moments and kerbside things:** `world/moments.ts`, `smash.ts`, `smash_view.ts`. Review: `?moment=<seconds>`, `?fireworks`, `?bare`.
- **Tricks:** `Taps` in `modes.ts`; burst (nitro twice on a full bar), full turn (brake twice at speed on a straight), three kinds of ramp in `ramps.ts`.
- **Online:** `TALK` 4, player group 152, state flags carry the full turn and the burst.
- **Load, desktop, phone settings, night rain, all 15 roads:** under 450k triangles and 250 draws, heaviest about 444k.
- **Not done:** no iPhone run. Vertex texture reads, spray fill rate, heat and speed are unknown there.

# Side lanes, drift, damage, detail (branch se/picture, 2026-12-28 night)

- **Side lane:** `src/race/bypass.ts` holds one lane a road (table `AT`, found with `tools/bypass_find.ts`). Walls in `CarSim.walls()`, rivals in `Rival.choose()`, the world in `world/lane.ts`; `Layout.lane/wall/driven` in `world/kit.ts` keeps things off it. Skill `lane`. Seen with `?fxdemo=lane&at=<seconds>`.
- **Drift:** `CarSim.step()`; `driftLevel` 0 to 3, `driftBoosts`, `boostLevel`. Measured with `tools/telemetry.ts --drift`.
- **Damage:** `src/car/damage.ts`, up to six marks a car, new at every start. Seen with `?fxdemo=damage`.
- **Run `npx tsx tools/targets.ts` after any change to the driving or a road:** it was run after this stage. The drift targets come from one scripted driver and swing a lot from run to run of the rules (up to 175 percent for one car in the rain), so look at them if an event feels unfair.
- `TALK` was 3 here: online rooms do not mix with games that do not know the lanes.
- **Balance:** the scripted career wins 42 percent (the version before 38 percent with the same buying rule); the 60 percent quoted before came from another choice of car by the script.
- **Load, desktop, phone settings, night rain:** at most 427k triangles (izmir) over nine cities; the limit is 450k.
- **Not done:** no iPhone run, so no heat, speed or feel on a phone.

# Plays, sounds and looks better (branch se/picture, 2026-12-28 evening)

**Not in the TestFlight build.** Plan and comparison: `docs/plans/2026-12-28-next.md`, `docs/plans/2026-12-28-against-the-best.md`.
- **Race:** ramps (`ramps.ts`), things to smash (`smash.ts`), six cars in circuit races (`FIELD` in `modes.ts`), a look at the car that was taken down (`View.kick`). Far rivals and the mirror use one light model (`Mirror.stand`), which keeps six cars inside 450k triangles.
- **Online:** still four cars. The state packet is 38 bytes (height added), so the player group is 151 and `hello` carries `TALK`; an older game is dropped from the room. Raise both whenever a message changes.
- **Sound:** at most 24 voices. What the player just did, and the countdown, pass `own` to `Voices.shot`, or the town and five rivals crowd it out. The new sounds cost about 15 MB of memory.
- **Career balance:** test driver wins 60 percent, podium 100 percent (`tools/career_curve.ts`).
- **Not done:** no iPhone run, no drift feel pass, smashed things are worked out on each phone by itself online.

# World tour, picture, languages, cars, interface (branch se/picture, 2026-12-28)

**Not in the TestFlight build.** Plans: `docs/plans/2026-12-28-picture.md`, `docs/plans/2026-12-28-world-cities.md`.
- **Roads** `napoli` (bay, castle, volcano, basilica, laundry) and `como` (lake, mountains, cathedral, round hall): `src/race/world/italy.ts`. Season "World Tour": ten races added at the end, so old event ids do not move.
- **Picture:** tone curve mixed with a softer one (`uSoft`), speed blur cut to about a third, 2.4 pixels a point instead of 2.0, mirror 896 instead of 640, night fronts at 2048. The setting "Sharp" is now "High": 3 pixels a point, larger mirror, full glow. Frame-time governor, heat steps and battery saver are unchanged. Pixel cost is up about 44 percent on Automatic: **watch heat and smoothness on the phone first**; to turn it back, set `maxScale` and `mirror` in `src/ctx.ts`.
- **Languages:** Italian, German, French, Spanish (`src/lang`). Unknown phone languages start in English. No native speaker has read them.
- **Cars:** shared detail kit on all cars (`src/car/detail.ts`), open cockpits with a driver (`src/car/open.ts`), three new cars: Corsaro 62, Vesper 55, Solara. Daily and weekly lent cars come from the fixed list `LENT` in `src/career.ts`: never add to it without a plan for older versions.
- **Interface:** `src/screens/screens.css` header states the rules: flat, hairlines, 3-point corners, ivory main action, amber only for won, owned or live.
- **Owner, with the next build:** Game Center leaderboards `se.best.napoli` and `se.best.como` (and `se.best.tokyo`, `roma`, `osaka`, `kyoto`, `izmir`, `ankara`, all with the `se.best.` prefix). The app already sends to them; online play now uses player group 151, so it never meets older builds that lack the new roads and cars.
- Checked on a desktop graphics card, not an iPhone: tsc clean, 129/129 tests, budget PASS in night rain for Naples, Como, Tokyo and Beyoglu; screens looked at in Turkish and German, wide and upright.

# Tokyo, the first road outside Istanbul (branch se/picture, 2026-12-28)

**Not in the TestFlight build.** Plan for the world cities: `docs/plans/2026-12-28-world-cities.md` (next: New York, Paris, Dubai).
- Road `tokyo` (2.4 km): narrow buildings with a lit sign for every floor, a crossing under three giant screens, a railway bridge with a train over the road, a red and white lattice tower on the horizon. All in `src/race/world/tokyo.ts`; signs are ordinary Japanese trade words, no brands. Lit signs sit in their own bags that are never thinned out, so they read far off and in the wet road.
- Career chapter 16, c16e1 to c16e5, added at the end: old event ids, rewards and saves are unchanged. The daily and weekly races still use the seven Istanbul roads only, so their dates do not shift. New achievement `tokyo`.
- **Owner, with the next build:** a Game Center leaderboard `se.best.tokyo`, plus one line in `boards` in `ios/GameCenter.swift`. Until then Tokyo times stay on the phone.
- Checked on a desktop graphics card (RTX 5060 Ti), not an iPhone: tsc clean, 119/119 tests, budget PASS in the rain (Tokyo 6, 16, 26 s; Galata 16 s), pictures at iPhone 16 size by day, sunset, night and rain. The Japanese lettering uses the phone's own font and was only seen with the Windows one.

# Branch se/picture (2026-12-28 morning): the wet street at night

**Not in the TestFlight build.** Starts at se/weekly (5dec55a95).
- The orange wash over road and pavement in some bends is gone. Cause: three.js ignores a material's `envMapIntensity` for `scene.environment`, so the cars' baked shop windows also lit the street. `road.ts` now drops `lights_fragment_maps`; the street shows its own mirror image and lamps. The line across the Balat setts came from the same light.
- Lamp pools on the ground are stronger (rain 1.3 to 2.0, dry 2.2 to 3.4) to make up for the light that went.
- Tail lamps on wet road: two bent streaks with soft edges instead of a hard-edged red sheet (`glow.ts`, `fx.ts`).
- Rear glass: the pale lamp blob is a third as bright (`paint.ts`).
- Second round, same day:
  - Passage entrances (Beyoglu, Galata) are real vaulted arcades with lit shops, ribs and lanterns running back through the house, not flat yellow arches (`houses.ts`, `passage`; the ground-floor wall leaves the opening free).
  - Rivals keep their number plate at a distance: `view.ts` gives the far body the race body's plate, no re-bake needed.
  - Passers-by have faces again: the shader took eyes and brows for hair, and the small mips washed them out (`people.ts`; the skin layers are listed by number, so check them after a new people bake).
  - Rear glass lamp blob dimmed further; the seven day marks fit their tile in the menu.
  - Checked: tsc, 118/118 tests, first60 end part PASS, budget PASS for Galata rain (16, 30 s) and Beyoglu rain (5, 12 s). Bagdat and Galata pictures looked at too.
- Checked on a desktop graphics card (RTX 5060 Ti), not an iPhone: tsc clean, 118/118 tests, first60 open and road parts PASS at 852x393 TR, budget PASS for Yildirim and Beyoglu rain at 6 s and 26 s. Judge the brightness of the dry night road on a phone.

# Branch se/weekly (2026-12-28 morning): the Weekly Trial

**Not in the TestFlight build.** Starts at se/measure (4faed0b6), so it carries the measurement and the privacy links too.

**How it works.** Every week, Monday 00:00 to Monday 00:00 UTC (Istanbul: Monday 03:00), one two-lap time trial: a road, time of day, weather and lent car picked from the week alone (`weekly()` in `src/career.ts`), the same on every phone, no server. Its bronze, silver and gold times come from the existing targets table. Bronze pays 10,000, silver 20,000, gold 35,000; a better tier later in the week pays only the difference, so the most a week pays is 35,000 (with the bonus up to 45,500). Each week in a row with a prize adds a tenth, up to the fourth week; a skipped week starts the run again and costs nothing else. Tries are unlimited; the best run of the week becomes the ghost and goes to the Game Center board `se.weekly`.

**Edge cases, as built and tested (`tests/weekly.test.ts`):** a race keeps the week it started in, so a run across Monday midnight pays that week; the phone's clock set back to an earlier week pays nothing (the latest week the game has shown is saved, and the races list and menu move it on); set forward, a future week pays once and the real week later pays nothing more (offline the phone cannot know the real date); no connection: everything but the board works; a missing board: Game Center drops the score and nothing else changes.

**Where it shows.** A Weekly Trial tile on the home menu between the daily race and Online (what the next tier pays, or a tick once gold is in); a row under the daily race in the races list (road, weather, car, time left, best this week, weeks in a row, the three times); its own result screen (tier, money, record, weeks in a row, or the clock note). Measurement: a `week` line per run with the tier and whether it was stale.

**Checked (desktop CPU renderer, not an iPhone):** tsc clean; 118/118 tests (7 new); build OK; first60 PASS at 852x393 TR and 390x844 EN; qa_results all ok (852x393 TR); qa_flow pay PASS (the first run failed the triple-retry line while reading the counting prize, with the same money figures; it passed on the rerun); qa_layout: home and races clean at both sizes, the rest are the known settings-scroll and HUD-font notes; budget PASS for this week's road (Balat, rainy night) with ?event=weekly. Pictures: `shots/m17-weekly/` in the project folder (menu, races, weekly HUD and result in TR and EN, landscape and portrait).

**Needs the owner in App Store Connect:** a Recurring leaderboard `se.weekly`: score format elapsed time to 1/100 s, lower is better, start Monday 00:00 UTC, duration 7 days. Without it the trial still works; only the world board stays empty. The ranking screen has no weekly tab yet (next step if wanted); Game Center's own sheet shows it once the board exists.

# Branch se/measure (2026-12-28 morning): measurement and privacy links

**Not in the TestFlight build.** This branch starts at f542c317 (se/yildirim) and adds, on top of the 1.3.0 candidate:
- `src/measure.ts`: a log on the phone of where players stop (open, race start, finish, quit with the race clock, shop, unlock) and of errors (message and file:line, no page address, at most five a start). Each line carries races run, best chapter and days since the first start; no player or device id. Capped at 200 lines.
- Nothing leaves the phone: `COLLECT` and `KEY` are empty. Setting them sends new lines once, as text/plain with sendBeacon, when the game goes to the background, and shows a "Share anonymous data" switch in Settings. Lines logged while it is off are never sent later. A PostHog format is ready: `COLLECT = 'https://eu.i.posthog.com/batch/'`, `FORMAT = 'posthog'`, `KEY = 'phc_...'` (anonymous events with `$process_person_profile: false`, one random id per start, never stored).
- `src/links.ts`: Privacy policy and Support links at the bottom of Settings, opening in Safari; an empty or non-https address hides its link.
- `docs/privacy-1.3.0-draft.md`: text for the owner to add to the privacy page (purchases are back in 1.3.0; the measurement paragraph only once it is switched on) and the App Store privacy answers for that day.
- Checked: tsc clean, 111/111 tests (7 new in `tests/measure.test.ts`), build OK, first60 PASS at 852x393 TR, Settings pictures at 852x393 TR and 390x844 EN/TR; a page load logs `open` and `start` and makes no request outside the game.

**Switching it on (the owner, with Claude Code; the token is never sent to a cloud session):** in `web/src/measure.ts` set
`export const COLLECT = 'https://eu.i.posthog.com/batch/';`, `export const FORMAT: 'plain' | 'posthog' = 'posthog';` and `export const KEY = 'phc_...';` (the project token from PostHog > Project settings). Then `cd web && npx tsc --noEmit && npm test`.
To check one send: build and open the game (a TestFlight build, or `npx vite` in a desktop browser), start and leave one race, then send the game to the background or close the tab. Within a minute PostHog > Activity shows `se_open`, `se_start` and `se_quit` events with `races`, `chapter` and `day` properties. In the browser's network tab the request goes to `eu.i.posthog.com/batch/` with status 200. If nothing arrives, check that Settings shows "Share anonymous data" switched on.

**Needs the owner:** pick the service (suggested: PostHog EU, 1 million events a month free, no card needed to start), create the project and enter the token as above; confirm the privacy and support pages are still live (the cloud browser cannot reach github.io); update and publish the privacy page; the App Store privacy answers. **Next step for a session:** once the owner has entered the token, add the two data types to `ios/PrivacyInfo.xcprivacy`, test one send on a phone, then merge into the line after 1.3.0.

# Handoff, 2026-12-28 (night, cloud session)

**Status for the next session (keep this block current).**
- Last code commit that passed the full final check: `661e8548` (rival name tags step aside from prompts), checked 2026-12-28 02:51 UTC: tsc clean, 104/104 tests, build OK, first60 PASS at 852x393 TR and 390x844 EN, qa_results all ok (852x393 TR), qa_flow pay PASS, budget PASS for Yildirim day, Balat night, Beyoglu night at 6 s and 26 s. Fallback: `65bd8984` (same checks).
- Commits after the candidate change only `web/docs/`; they do not change the build.
- Half done: nothing. Next step: the owner's TestFlight upload through Claude Code (message below), then the App Store Connect items.

**Message for Claude Code on the owner's computer (TestFlight only):**

```
[GEÇERSİZ, 2026-12-29: se/yildirim silindi ve build-ios artık game girdisi almıyor; güncel mesaj dosyanın en üstünde.] Street Empire 1.3.0'ı TestFlight'a yükle. Repo: berkdemirokk/midnight-syndicate, dal: se/yildirim.
1) `git fetch origin se/yildirim` ve `git log --oneline origin/se/yildirim -8` ile kontrol et: derlenecek kod commit'i 661e8548 (veya web/docs/HANDOFF.md'nin en üstünde "Last code commit that passed the full final check" olarak yazan commit). Ondan sonraki commit'ler yalnızca web/docs/ altını değiştirmeli; başka dosya değiştiren bir commit varsa dur ve bana sor.
2) Workflow'u çalıştır: `gh workflow run build-ios.yml --repo berkdemirokk/midnight-syndicate --ref se/yildirim -f game=web -f upload=true -f perf_card=false -f with_iap=false`
   (game=web şart; varsayılan godot. with_iap ve perf_card yalnızca Godot işini etkiler.)
3) `gh run list --workflow build-ios.yml --repo berkdemirokk/midnight-syndicate -L 1` ile run'ı bul, `gh run watch <id>` ile izle. "Web game, archive and upload" işi yeşil bitmeli; "Verified 1.3.0 (...)" satırını ve sonucu bana söyle.
Sınırlar: yalnızca TestFlight'a yükleme. App Store'a incelemeye gönderme yok, main'e birleştirme yok, force-push yok, dal silme yok, secret'lara dokunma yok. Hata olursa düzeltmeye çalışmadan önce bana göster.
```

**Only the owner, in App Store Connect:** non-consumables `rainy_night_pack` and `supporter_pack`; Game Center leaderboards `se.best.yildirim` and `se.best.balat`. The upload works without them: a product that the App Store does not return simply does not show in the shop, and a score sent to a missing leaderboard is ignored (`ios/GameCenter.swift` drops the error). Testers then see no paint packs and no online board for Yildirim and Balat until they exist.

**Start here.** Everything is on `se/yildirim` (draft PR #38, on top of #37 on top of #35). Nothing is merged to main; 1.2.0 in Apple review was not touched; no build was started.

**Done 2026-12-27 / night to 2026-12-28** (each round through an independent review):
- Round 5: UI pass (settings, race list, store, results, pause, HUD, garage; design tokens in `screens.css`; `?insets=t,r,b,l` with the test flag) and gameplay pass (career results show the finishing order, `src/race/standings.ts`; drifter and clean rivals stay off the walls).
- Sweep of 7 roads and 11 cars (`shots/m10-sweep/numbers.md` in the project folder). Rival LOD is now budget-aware (`src/race/view.ts` `models()`): Galata rain at 6 s 483k → 425k triangles, Beyoglu 435k → 381k; 0.4 s hold against flicker, a fresh count after camera cuts.
- Cars: white sliver at the rear arch gone on Funke, Halcyon, Kante, Meridian (`clearOf()` in `funke.ts`); Sperber tail and bumper step, Kagero splitter/skirt/diffuser, Falke diffuser cleaned. All within budget (hero ≤210k: halcyon 209.4k, kante 208.8k, falke 208.8k are closest).
- Garage joins cars and rims ahead of time while idle (`car.ts` `prepare()`, `garage.ts` `ahead()`); no shared geometry is disposed any more.
- Drifter rivals slide visibly again (about 0.58 s a lap) with few wall touches.
- Opening: "Licina Games" at the bottom of the opening and plain loading screen; the first picture no longer waits for the two cars on the lift (CPU renderer: 8.0 s → 7.1 s).
- Heat: **Battery saver** switch in Settings (30 fps, saving pixel size, heat step 2, no glow); the result screen draws at 30 fps; no glow at the hottest heat step. Already there before: iOS thermal state and Low Power Mode steps (`native.ts` STEPS, `ios/App.swift`), garage at 30 fps when idle, pixel ratio capped at 2 on phones, frame-time governor on "auto".
- Shop: two looks-only packs, `rainy_night_pack` (6 paints) and `supporter_pack` (3 paints); the shop says Cash and upgrades are never sold.
- QA tools fixed for the home menu and the counting prize (`qa_flow`, `qa_layout`, `qa_input`).
- Layout: race-list buttons 44 pt in short landscape; the tuning panel fits above the home bar at 852x393; a new car's name fits a portrait phone; garage buttons 44 pt.
- Vantaro: a low teardrop door mirror on a short blade instead of the periscope.
- **Final check on a40b2ac2 (CPU renderer, not an iPhone):** tsc clean; 104/104 tests; build OK; first60 PASS at 852x393 and 390x844 in TR and EN with no console errors; qa_results all ok (852x393 TR, 390x844 EN); qa_flow pay PASS; qa_input runs through; qa_layout clean at both sizes except known false alarms (settings sheet rows that scroll, HUD banner font boxes, checked on a screenshot); phone budget PASS at Balat and Galata rain (6 s). Build candidate: `se/yildirim` at a40b2ac2.

- Sound: Beyoglu and Nisantasi have their own street acoustics (`src/audio/city.ts`; a test checks no two roads share one). Tour renders peak about -2 dBFS on all four city roads with no clipping; the full mix peaks at -1.8 dBFS.
- Gameplay: a rival making room or going round now keeps the same half metre off the kerb (worst single rival 2.7 → 1.3 wall touches a lap; Beyoglu c4e2 2.7 → 1.0, Balat c15e1 2.0 → 1.0); the drifter holds a wet slide 0.38 s instead of 0.55 s. Race targets unchanged; career curve 67% wins, podium 97-100%, nobody stuck.
- Roads: on the CPU renderer only, two asphalt glitches were seen and not explained: Beyoglu at about 26.6 s can draw the road in the land colour, and a one-off white patch on the Balat setts that the standard budget tool does not reproduce. Balat setts read very pale by day: darkening the stones by a third barely changes it, so it comes from the sun sheen that the road shader adds when driving towards a low sun (by design: 'dry stone takes a sheen against a low sun'). Judge it on a phone before toning `sheen` down. Nothing was changed: on 2026-12-28 the standard budget tool at Beyoglu night 26 s and Balat day 26 s drew both roads correctly, so both came from the temporary probe, not the game. Look on a phone first.
- Rival name tags step aside while a banner, tip, warning, draft note or the boss's line is on screen (`src/race/hud.ts` `tags()`).
- **Final check on 65bd8984 (CPU renderer, not an iPhone):** tsc clean; 104/104 tests; build OK; first60 PASS at 852x393 TR and 390x844 EN; qa_results all ok (852x393 TR); qa_flow pay PASS; budget PASS for Yildirim day, Balat night and Beyoglu night at 6 s and 26 s. Build candidate: 65bd8984.

**Owner's App Store Connect steps for 1.3.0** (prefix `com.berkdemirok.midnightsyndicate.`; a product not created there simply does not show in the game):
- Non-consumable `rainy_night_pack`, "Yağmurlu gece / Rainy night", suggested 4.99 USD tier.
- Non-consumable `supporter_pack`, "Destekçi paketi / Supporter pack", suggested 3.99 USD tier.
- The five 1.1.0 products stay as they are (`starter_pack`, `premium_car_collection`, `legendary_collection`, `exclusive_paint_pack`, `vip_collection`).
- Game Center leaderboards `se.best.yildirim` and `se.best.balat`.

**Choices left to the owner (not built):** rewarded ads (needs an ad SDK and account, the tracking prompt, and changes the privacy label; the economy plan allows at most 3 a day), the monthly Night Card season pass (a bigger system), changing which packs sell cars (the 1.1.0 packs do; the plan says cars are not sold).

**Known leftovers:** Yildirim corners are 55 m (tighter needs a sim change); a rim design's first spoke build is one ~15 ms step; real heat, stutter and touch feel only show on the owner's phone.

**Build:** `.github/workflows/build-ios.yml`, run it manually with game=web and upload=true (the default is godot). It uploads to TestFlight only, never to review. The cloud session's token gets 403 on dispatch, so the owner starts it (or signs in to GitHub in the cloud browser when asked).

# Handoff, 2026-12-26 (evening, cloud session)

**Start here.** Work after #35 is stacked in draft PRs: #37 (`se/contact-wheelwell`: three contact circles per car, wheel housings above the road) and #38 (`se/yildirim`, on top of #37). #38 holds Yildirim Quarter (sixth road, Quarter Cup c13e1 to c14e5), the Valenhall Meridian (Aston-style V12 GT), the Vexron Sperber (Porsche-style mid-engined coupe) and Yildirim's street fixes. 99 tests pass, build clean. Never merge to main without the owner.

**Round 3 merged (2026-12-26 evening)** after an independent review: Balat, a seventh road (chapter 15, c15e1 to c15e5, leaderboard `se.best.balat`); polish of the Meridian, Sperber, Halcyon, Kante and Vantaro bodies; the first minute (start lamps, launch lesson, no blocking controls card, button names on the first grid, finish banner, result screen). Review follow-ups not yet done: Balat's far bank by day reads as mountains; Sperber rear bumper slivers side-on; Halcyon outer diffuser fins hang low; the portrait ranking empty card wraps one word per line; career results show no finishing order; full-width front shut lines (negative z) leave a centre tick on Funke, Furore and Meridian (give them as one half). Next: sound and performance.

**Round 4 (2026-12-26 night):** cars drawn in 7 draws each instead of 23 to 31 (`src/car/merge.ts`; a race frame 175 → 131 draws at coast 12 s); review follow-ups fixed (centre tick of front shut lines on Funke, Furore, Meridian; Sperber tail side-on; Halcyon fins; portrait ranking card; Balat's far bank by day). Sound measured for all 11 voices: no clipping, no clicks (not listened to).

## What "finished" means for 1.3.0 (the owner: finish everything, then TestFlight; leftovers get fixed after TestFlight)
Content is complete: 7 roads (coast, beyoglu, nisantasi, galata, bagdat, yildirim, balat), 11 cars, 75 career events, daily race, free drive, online, store.
Claude's list, in order, each through an independent review before it lands:
1. Review round 4 (performance, follow-ups).
2. Interface pass on iPhone sizes with safe areas: main menu, garage, store, race HUD, results, settings, pause (design critique, accessibility and copy checks on real screenshots).
3. Gameplay pass: handling feel, rival AI, difficulty curve, race flow; career results show the finishing order.
4. Sweep: every road at night, rain and day within the phone budget; every car at the five lab cameras (vehicle-audit).
5. Release check: type check, tests, build, the first-minute flow at 852x393 and 390x844 in TR and EN with no console errors; handoff and build steps current. Then tell the owner the build is ready.
The owner's list: start the TestFlight build (below), test on an iPhone (heat over 15 minutes, stutter, touch, haptics, sound by ear, online with two phones), create leaderboards `se.best.yildirim` and `se.best.balat` and the 1.3.0 purchases in App Store Connect, merge the draft PRs, submit and release.

**TestFlight from the cloud is not possible**: the cloud session's GitHub access cannot start workflows (HTTP 403 on the dispatch). The owner starts it: GitHub > Actions > build-ios > Run workflow, branch `se/yildirim`, game `web`, upload ticked; or `gh workflow run build-ios.yml --ref se/yildirim -f game=web -f upload=true`. Version 1.3.0, build number = the run number. Leaderboard `se.best.yildirim` still has to be created in App Store Connect.

Screenshot tools in the cloud: `CHROME=/tmp/chromium` (npm `@sparticuz/chromium`, CPU renderer). qa_leak and budget.mjs with 8 pages time out there.

# Handoff, 2026-12-26

**Start here.** The lead branch is `claude/lucid-einstein-zyecrc` (draft PR #35, never merge it without the owner). The owner asked on 2026-12-26 for: more roads, more driving, less heat, a better opening screen, a way to earn money, more features. All six are built; version is now **1.3.0**, and no build of it is on TestFlight yet.

| Asked for | Built | Still open |
|---|---|---|
| Heat | Phone picture 2.0 instead of 2.4 pixels a point (30% fewer pixels in a race), menu and garage 30 pictures a second when untouched (65% fewer), mirror every second picture, the first heat warning cuts a third of the pixels, steps come back after 75 s | **Must be felt on an iPhone**: 15 minutes of racing |
| Roads | Galata (tower built in code, `landmarks.ts` `tower`) and Bagdat Avenue: five places | Own leaderboards in App Store Connect |
| Driving | Two Shores Cup: season 3, 20 races on the new roads (events 41 to 60); free drive (`mode: 'free'`), pays up to 20.000 a day | Balance by human play |
| Opening | Launch logo, opening picture, loading card with street and tip | |
| Money | Shop with five one-time purchases: `docs/STORE_1.3.0.md` | Owner's steps in App Store Connect, a Sandbox purchase |
| Looks | No white hairlines on cars at night, warm faces beside a phone screen, shaded vans | Hands and faces close up |

# Before that, 2026-12-25 (night)

The lead branch is `claude/lucid-einstein-zyecrc` (draft PR #35, never merge it without the owner). It passes the type check and 90 tests. The gap list and who closed what: `web/docs/GAPS_2026-12-25.md`, "Wave 4".

**Release state.** Build 111 (`8bb148cfc`) is on TestFlight, and 1.2.0 with that build is Waiting for Review since 19:46, manual release. The three leaderboards are not part of that submission.

## What is in the game
- Career of 20 races, then the Night League with 20 more, 120 stars. Stars follow the targets shown on the race card. Bosses and chases ease after losses. A test walks both seasons with an average driver, so no event can block the road unnoticed.
- Circuit, knock-out, duel, time trial, drift and police chase; daily race with a seven-day streak; ghost; 15 achievements.
- Three places, mostly night and rain (2 of the first 20 races at sunset); Bosphorus bridge at Ortakoy built in code and lit red (the owner's choice).
- Online racing, invites and world ranking over Game Center.
- Lessons on the road, tilt steering, controller, sensitivity, three cameras.
- Sound and music made in code, in a worker (`src/audio/worker`), so the first touch does not freeze.

## Checked, on a desktop only
Independent release check: flow at two phone sizes, budgets (450k triangles, 250 draws), online with invites, memory over 9 races, old and broken saves, every race kind to its results, layout in two languages at three sizes, no console errors. Verdict: ready for TestFlight.

## Never checked
- Any build after 95 on an iPhone: heat, stutter, haptics, touch.
- Online racing and invites between two phones.
- Sound and music by ear; tilt; a controller on a phone.
- Pausing inside a slow-motion moment in the middle of a race.

## Known weak points
People's faces and hands look plastic close up, dark vans are flat, shader objects grow slightly over many races (0 to 12 in 9).

## Rules that bite
- Leaderboards `se.best.coast`, `se.best.beyoglu`, `se.best.nisantasi` exist in App Store Connect but are not in review. Apple takes a first leaderboard only together with an app version: take 1.2.0 out of review and submit all four together, or add them to the next version. A draft submission holding `se.best.coast` is open.
- iOS builds: always pass `-f game=web`; the workflow's default is the old Godot game. A push that touches `web/ios` starts a build and cancels one that is running on the same branch. "The job was not acquired by Runner" means that no Mac was free: run it again.
- Uploads to TestFlight are approved; the owner also approved the review submission of 1.2.0. Pressing "release" stays with the owner.
- One GPU page at a time, through `tools/browser.mjs`; this PC has hard-reset under graphics load.

---

# Earlier the same day

Read this, then `web/PLAN.md`, `web/README.md`, `web/docs/FLEET_BRIEF.md`. All work is on branch `claude/lucid-einstein-zyecrc`, draft PR #35. `game/` (Godot) is untouched.

## What the owner asked for
- The game in Three.js, cars rebuilt from scratch, run like a studio with the right skills and subagents, without stopping.
- Cars in the style of Porsche, Ferrari, Lamborghini, BMW, Mercedes, Audi and a Vespa-type scooter. Style only: no real names, logos or signature parts copied one to one (project rule).
- The city and everything in it realistic, as if you were there. **This is the top priority.**
- Commit everything. When the whole game is finished, upload it to TestFlight (owner approved, 2026-12-24). Not before it is finished.
- Replies in short, plain Turkish.

## State on 2026-12-25
Checked: type check, 42 tests, build, `tools/flow.mjs 852x393` (real taps through garage, race, prize, tuning, buying, settings, pause) on the real GPU, phone budget at all three places by night, sunset and day. Every merged round was looked at in pictures.
Not checked: any iPhone, any human play or listening, notch insets on a device.

| Area | State | Weakest points |
|---|---|---|
| Garage and career screens `src/garage*`, `src/screens/**` | Done | Device look |
| City `src/race/world*`, `src/race/place.ts` | Three places: coast, Beyoglu, Nisantasi. Three hours: night, sunset, day (`world/hour.ts`). `?place=` and `?time=` choose for review | Far shore by day still a little toy-like, sea glints, vans |
| Race feel `view.ts fx.ts hud.ts`, `sim.ts` | Done | Human play |
| Audio `src/audio*` | Done by measurement | Nobody has listened yet |
| Cars | All nine drivable; Serce scooters stand on the pavements | Vantaro mirrors and lower front, Halcyon and Kante tails |
| Career `src/career.ts` | 20 races. The stars needed equal the race number, so a podium always opens the next race. Rivals eased on 2026-12-25 | Balance by human play |
| iOS shell `web/ios` | Builds and starts in the simulator | A real iPhone |

QA gate: `web/docs/QA_2026-12-25.md`.

Two traps found on 2026-12-25:
- Never set `ctx.filter` on a canvas and then draw many shapes: each one becomes a blur pass on the graphics card, which reset the driver (coast by day, black screen). Safari ignores it anyway. Use `softly()` in `world/kit.ts`.
- What a race creates must be freed in `RaceView.leave()` or `dispose()`. Check with `node tools/qa_leak.mjs`.

## How the work is organised
- Lead owns `main.ts`, `ctx.ts`, `car/fleet.ts`, `car/design.ts`, merges and judges pictures. One specialist per area in its own git worktree, disjoint files, acceptance criteria in the task, independent review after.
- Budgets, phone tier: race frame at most 450k triangles and 250 draws including the mirror; car hero 210k, race 90k, far 32k triangles; garage 350k and 150 draws.
- Too many specialists at once hit the account's 5-hour limit and all stop together. Three or four at a time is safer; resume the stopped ones.
- Look at every render before calling it done. Desktop speed is never reported as iPhone speed.

## Running it
In `web/`: `npm ci`, `npm run dev`; `npm test`; `npm run build`; `npx tsx tools/bake.ts <car>`; `node tools/shots.mjs --car=<id> side front`; `node tools/play.mjs "name:race&auto&test&skip=9:960x540"`; `node tools/flow.mjs 844x390`.
The browser tools go through `tools/browser.mjs`: real graphics card on Windows, CPU renderer elsewhere (`SE_GPU=0` forces it). A lock file lets one tool use the card at a time, across worktrees.
Design sheets: `assets_src/ai_generated/chatgpt/car_design/*.png` and `docs/art/OWNER_TARGET_GARAGE_2026-12-12.png`, both on `codex/se-recovery-20`.

## TestFlight, when the game is finished
Same bundle ID, signing key and build counter as the Godot game (last upload 88), version 1.2.0 in `web/ios/project.yml`:
`gh workflow run build-ios.yml --ref claude/lucid-einstein-zyecrc -f game=web -f upload=false`, look at the simulator screenshot artifact, then the same with `upload=true`.
Pushing a change under `web/ios` also builds, and never uploads. Testers who update get this in place of the Godot game; its saves, cars and purchases do not carry over.

## Private playable page
https://claude.ai/artifact/5kdGW2gmjT52C1jRLFLX7V still holds the first version. Update it after the QA gate.
