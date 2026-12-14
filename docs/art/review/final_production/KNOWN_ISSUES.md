# Known issues: final production candidate (2026-12-14)

Candidate code: 3d73a46b1. Severity as in the red team reports: P0 blocks the release, P1 must be fixed before a public
release, P2 can ship documented. The red team's own list is in RED_TEAM_REPORT.md.

## Open gates (why there is no App Store release yet)

| # | Gate | State |
|---|---|---|
| G1 | **Physical iPhone test** | **NOT RUN.** No device was available to the team. No iPhone frame rate, memory, battery, heat, touch or safe-area result exists. Every number in this pack comes from the development PC. |
| G2 | **Quality target 90 of 100** | **NOT MET.** ChatGPT's scores from selected pictures (14 December): on 60473fdeb cars 78, garage 79, Istanbul 84, UI 76; on the final candidate cars 80, garage 84, Istanbul 86. The independent red team looks at more (defects, code, measurements) and scores lower; both sets and their scope are in RED_TEAM_REPORT.md. |
| G3 | TestFlight upload of this build | Not done. It needs the owner's explicit approval. |
| G4 | App name clearance ("Street Empire") | Not done. No trademark search was made by a lawyer or a registry service. |
| G5 | Spanish and Catalan store texts | Machine written, not read by a native speaker. Same for the Spanish and Catalan game texts. |

## Gameplay

- **The police chase is a basic mode (P2, planned for 1.0.1).** In the two Bosphorus pursuit events the chase usually ends
  about 8 seconds after GO: a fast car leaves the police car 90 m behind, the cooldown runs out, and the rest of the event
  is a race. The HUD and the result now say so (ESCAPED; SURVIVED only when the time was really survived). Heat levels 2
  to 5, roadblocks and special units are not reachable in normal play and are not promised in the store text.
- **Early career balance (P2).** Erken kariyerde bazı trafikli etkinliklerde güvenli sürüş yapan ajan düşük yıldız
  alabiliyor; insan denge testi sınırlı. (In some early events with traffic the cautious test driver can get few stars;
  testing of the balance with people is limited.) Rival speeds and rubber banding were not changed.
- Traffic contact is frequent on the narrow part of the Bosphorus street (two lanes of oncoming traffic on 10 m of road).
- "All 30 cars can be raced" is proven for loading, specification and physics. Only a part of the fleet was driven in
  full races by the test driver.
- Every race in this pack was driven by the autopilot. Nobody has judged the touch controls, the difficulty or the feel on
  a phone.

## Content of the release build

- 73 events in seven Istanbul districts, 30 cars, four languages. The 12 Barcelona events exist only in debug builds
  (85 events there); the release build lists Istanbul only.

## Cars

- **Kagero** (the starter car): the head lamps still read as rectangles set on the nose, plain glasshouse and flat tail, a
  hook in the door crease, a hot spot on the rear window. Its splitter, wheel wells, grille and exhaust were repaired today.
- **Lumessa**: weak rear, lamps small on white paint, the brake disc is a flat dark plate behind the spokes, decimation
  folds and a dark roof panel on LOD2.
- **Aurelion**: the front is still slightly toy-like, the rear bumper face is one dark panel in the studio view, the top
  band of the wing reads grey in the garage rear view, the splitter width differs per LOD, the carbon looks slightly khaki
  in a close-up by day.
- **Vantaro**: uneven highlights on the red panels; the rims read dark grey in the garage and brighter on the thumbnail.
- Ironclad: the chrome bumper clips white and the lamps are flat discs in the garage front view.
- Saved games keep the rim colour they were saved with, so a car that was painted before today does not get the new satin
  rim by itself.
- **Low preset: rivals look crumpled between 12 and 28 m (P2).** From 12 m on, Low draws a rival with its LOD2 model (about
  6,600 triangles); tail panels are folded and bumpers are missing, worst on the Blackridge Stampede
  (`cars/low_preset_rival_lods.jpg`). Not new: the distance dates from early December and was chosen for the phone budget.
  Keeping LOD1 to 20 m would fix the picture and costs about 13,700 triangles and 2 draw calls per rival in that band
  (four cars at 13 m: 26,223 against 81,086 triangles). That cost was never measured on a phone, so it was not changed in
  the freeze. Low is the start setting of the iPhone 15 (not the Pro models) and older.
- LOD1 and LOD3 of the Kagero and LOD0 of the Lumessa contain a few degenerate triangles (no visible effect found).

## Garage and menus

- On the collection and purchase screens REAR 3/4 and OVERVIEW stay close to a side view: the free area there is too low for
  a real 3/4 view. The garage, upgrade, paint and rims screens show real 3/4 views.
- In the side view a light tube of the garage still passes behind the cash amount of some cars.
- From a low front corner the lower door of a dark car mirrors the studio floor as a pale panel.
- Some collection thumbnails carry a white key-light patch.
- Small phones (1334x750): the first letters of the main menu mission title can sit on the car's front wheel; one line of
  the mission card wraps to a single word; in Catalan the state text of a locked city breaks inside the word.
- The car-select screens and the garage were not captured with an iPhone notch overlay.

## City and race picture

- Wet road reflections shear at speed: the mirror picture is one frame old on every second frame
  (`game/race/race_scene.gd`, `_reflection.every_second_frame`).
- Race paint: the bonnet keeps a pale highlight core in the day sun and reads copper at night. Measured with one paint
  colour on one track.
- The Low preset is lighter and flatter than High at sunset; it keeps the city's colours. Its cost on a phone was not
  measured.
- Not checked: sunset in the six districts other than the Bosphorus after the head lamp change, and the same on Low.

## Audio

- All long test runs used the silent audio driver. The mix was measured (levels, clipping, ducking), but nobody has
  listened to this candidate on a phone speaker or headphones.

## Open findings of the independent red team (14 December)

The red team looked at commit 60473fdeb. What was fixed after it is in RED_TEAM_REPORT.md. These points are still open.
All are P2 unless marked: they can ship documented, and each lowers the quality score.

| Area | Open point |
|---|---|
| Cars | Lumessa reads as a clay model in its default white; the white paint clips to flat white in the day sun. |
| Cars | Rivals at LOD1 show dents, dashed seams and speckle. Their number plates turn into a dark patch beyond 6 m (the LOD1 meshes of four hero cars have no plate surface). |
| Cars | Vantaro and tyres in general: polygonal outline, soft rims, no sidewall detail. |
| Cars | Aurelion: kinked reflections, coarse carbon weave, a hole in the arch liner. |
| Cars | Above about 227 km/h a wheel turns more than half a turn per physics tick, so on a display faster than 60 Hz the in-between frames can show it turning backwards. The pose at each tick is right. |
| Cars | Nitro flames start under the tail, not exactly at the exhaust tips. |
| Garage | After another paint or rim is chosen, the factory colour and rims cannot be chosen again, and a stock car has no swatch marked as the current one. |
| Garage | Crude and cluttered props behind the car; the matte floor and dark walls give dark cars little presence. |
| Garage | The closest view still shows the whole car; a view tab stays underlined after a free orbit. |
| Garage | The phone pictures come from a desktop window with the phone profile. The real iPhone composition was not seen. |
| City | The suspension bridge ends in mid-air beside the mosque. The mosque does not hold up close to the camera. |
| City | The crowd shows clones and faceless figures; street life differs a lot between districts. |
| City | Far scenery changes visibly when it comes into view. |
| City | Taksim: manhole and drain covers are almost black. |
| City | Coast terraces: flat-coloured props, plane trunks with a texture cut. |
| City | Maslak: some bollards still stand in pairs, a few red and white hairlines show on the kerb at distance. Several shop signs repeat or cannot be read, and some side walls are blank. |
| City | Road surface: large polygon-shaped tar seams, and lane markings that break off. |
| City | Galata: a warm lamp glow stays on one wall at noon. |
| City | Bosphorus street, on the climb after the bridge: the ends of the tram rails stand a few centimetres above the cobbles at the joints. |
| Light | Wet road reflections can turn into opaque bars and pixel blocks; a white glare streak can stand beside the player's car at night. |
| Light | Head lamp pools are softer now but can still end in a visible edge on a crest. Day exposure still differs a little between districts. |
| Light | Some lit surfaces clip to flat white. White barrier blocks and road paint turn navy blue at night on the coast. |
| Light | The dark panel behind the HUD is visible against the sunset sky. |
| Driving | The career ladder needs a podium, and the starter car ended Wharf Sprint third of four in 19 of 20 test-driver races and fourth in one. The card says why the next event is locked. Rival speeds were frozen by decision; whether a person finds this too hard needs a playtest (P1 for balance, not measured with people). |
| Driving | Being caught by the police was never seen in a race of the test driver. Traffic contact is frequent. Drift thresholds were not tested with people. |
| Audio | Engine pitch follows the engine speed loosely: in the measured race 58 % of the frames are within 60 cents, in the chase 43 %. Light hits are masked by the engine (0.6 dB below it). Music is quiet (8.5 dB below the engine). The sound set is small. |
| Content | 33 of the 73 events use the Bosphorus track. Weather and modes vary little. |
| Menus | The pictures on the career cards were taken on 2 December, before the present look (pink trees and a purple sunset on the Bosphorus). New ones are 21 small files from the capture harness; found after the freeze, so left for 1.0.1. |
| Menus | Career list: long event names are cut in the list and the unlock sentence is about 6 pt high on the smallest phone. A tap shows both in full. |
| Menus | Red marks the selected item on some screens and lime on others; on the career screen red also means locked and next. |
| Menus | Results screen: the retry icon sits nearer to the wrong word, and TEKRAR / TEKRAR İZLE look alike (same in Spanish and Catalan). |
| Menus | Police pursuit screen: it names the event and the reward but does not explain how to escape or what gets you caught. |
| Menus | City map: some labels almost touch on the smallest phone. Small differences in number formats and in the spelling of one district. |
| Menus | PLAY and the career's NEXT badge agree now; the career list still opens on its first race without a star, and QUICK RACE starts a race without a choice of track (the free race with a choice is inside the career card). |
| Race HUD | Thin parts (track line, lap strip, "/ 6", map ring) fade on a pale sky or a busy front. Place, clock and speed stay readable. |
| Race HUD | Time trials and drift sessions do not show the time or score that the next star needs. |
| Race HUD | The touch buttons are plain outlined boxes with words and "<", ">" signs. |
| Garage | Upgrade labels lie on the orange lift; the view tabs lie on bright ceiling lamps. |
| Camera | A car close behind the player can cover part of the view; the camera avoids walls only. |
| Camera | The near view is tight: on a wide phone the car takes about 42 % of the picture height. The far view is one tap away. Not changed without a test in motion on a phone. |

## Technical

- **Shutdown warning `7 RIDs of type "Texture" were leaked.`** Every windowed run on Windows ends with it. It is
  reproduced by an empty Godot 4.7.2 Mobile project with one `ReflectionProbe` and by no other element that was
  tried (decal, sub-viewport, shadowed lights, glow): see `probes/README.md`. In the game the count is 7 after 7
  race loads and after 10 race loads alike, and the exit lists no leaked object and no resource in use. Recorded as verified
  engine-internal shutdown behaviour. Not claimed: a driver bug, or that it is harmless everywhere. The engine was
  not patched and the reflection probes stay.
- **The warning reported at `photo_fronts.gd:357`: NOT REPRODUCED.** It appeared in none of the runs tried for it (headless
  tests, three windowed night captures, the career-bot log of de0cae954). The line wrote a zero-scale, that is singular,
  instance transform, which is a plausible cause. That path was replaced by compaction and has tests
  (`photo_fronts/ROOT_CAUSE.md`). Recorded as not reproduced, not as a proven fix.
- **Windows keeps Godot's driver pipeline cache in memory, and the file grew on every session** (about 0.4 GiB per session
  of seven loads; 1.8 GB on the development PC). The cache is switched off for Windows builds only
  (`rendering_device/pipeline_cache/enable.windows`); measurements in MEMORY_REPORT.md. The iOS Metal driver never had
  this cache. A file left by an older build is not deleted.
- **Frame-time percentiles from hidden-window runs are not valid** (Windows 11 gives a hidden process a 15.6 ms
  timer; `probes/README.md`). Percentiles in this pack come from visible, on-top windows only.
- The headless career-bot prints "resources still in use at exit" notices: audio streams that still play when the process
  ends. No script error is attached to them.
- With `--verbose`, each windowed run on this PC prints two Vulkan loader errors about Steam layer files that are
  registered on the PC but missing. PC configuration, not the game.

- Clean-up for 1.0.1: unused functions left after the kerb fixes (`_bufe`, `_cesme`, `_bakeries`, `VINE_SCALE`); no effect in the
  game.

## Process notes

- The development PC's own profile had the race camera stored as "bumper" since 11 December. Some race pictures sent to
  the reviewer before 13:30 therefore show no player car. The game's default view is the near chase camera; every picture
  in this pack taken after the freeze asks for it by name (`--camview=near`).
