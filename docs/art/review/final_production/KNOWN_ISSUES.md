# Known issues: final production candidate (2026-12-14)

Candidate code: 60473fdeb. Severity as in the red team reports: P0 blocks the release, P1 must be fixed before a public
release, P2 can ship documented. The red team's own list is in RED_TEAM_REPORT.md.

## Open gates (why there is no App Store release yet)

| # | Gate | State |
|---|---|---|
| G1 | **Physical iPhone test** | **NOT RUN.** No device was available to the team. No iPhone frame rate, memory, battery, heat, touch or safe-area result exists. Every number in this pack comes from the development PC. |
| G2 | **Quality target 90 of 100** | **NOT MET.** ChatGPT's scores from pictures of this candidate (14 December, 13:50): cars 78, garage 79, Istanbul 84, UI 76, visual average 79.25. The independent red team's scores are in RED_TEAM_REPORT.md. |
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

- **Kagero** (lowest of the four, 74): plain front and glasshouse, a hook in the door crease, a hot spot on the rear window.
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

- The REAR 3/4 tab is close to a side view for the long cars (Aurelion, Vantaro).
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

## Process notes

- The development PC's own profile had the race camera stored as "bumper" since 11 December. Some race pictures sent to
  the reviewer before 13:30 therefore show no player car. The game's default view is the near chase camera; every picture
  in this pack taken after the freeze asks for it by name (`--camview=near`).
