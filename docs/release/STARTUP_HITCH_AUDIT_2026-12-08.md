# Startup and first-race hitch audit + frame-time budget per preset (2026-12-08)

Lane F. From code at day/premium-push bc6362c8 (lane F 5d04204d included); `file:line` for each claim. Nothing in this
document was measured on an iPhone. The desktop numbers quoted are from the RTX 5060 Ti dev PC and are labelled as such.
No new run was made for this audit: three Godot processes of other lanes were running (the cap).

Purpose: when the owner photographs the perf card on TestFlight build ios-perf-2, each line can be read against a
budget, and a bad line points to a known suspect.

## 1. What happens between "Race" and the first frames after GO

| # | step | where | thread | what can hitch |
|---|---|---|---|---|
| 1 | Loading card up; race scene file loads in the background | `ui/menus/loading_screen.gd:77` | worker | nothing visible (card animates) |
| 2 | First-use draws of billboard FX, petals, sparks, tyre smoke, one neon material, HUD fonts | `core/pipeline_warmup.gd:16-46`, called at `loading_screen.gd:76` | main, 30 frames | compiles behind the card, not seen |
| 3 | Perf card session starts | `loading_screen.gd:191` | main | — |
| 4 | Scene switch; `RaceScene._ready` runs `_build_race` **in one frame** | `race/race_scene.gd:146` | main | **one long frozen frame behind the card** (see 2a) |
| 5 | Track scene loaded **synchronously** | `race_scene.gd:482-484` (`load(config_used.track_scene)`) | main | part of step 4 |
| 6 | Car specs and car scenes, plates, paint panoramas loaded synchronously | `race_scene.gd:533-553, 591, 637` | main | part of step 4 |
| 7 | 48 engine loops loaded (first race only, then cached) | `audio/engine_layers.gd:91-97`, from `audio/car_audio.gd:171,177` | main | part of step 4 |
| 8 | Route fly-through warm-up behind a black card, grid timer held, guard 4 s | `render/race_warmup.gd:102-255`, started at `race_scene.gd:460` | main, 1 view/frame, vsync off | compiles behind the card, not seen |
| 9 | Countdown, then GO | `race_scene.gd:1067` | main | — |
| 10 | **Music track loaded synchronously at GO** | `race_scene.gd:1069` → `audio/music_player.gd:177` → `audio/audio_lib.gd:164` | main | **visible: the first frame after GO** (see 2b) |
| 11 | First nitro, turbo, shift, impact sound: each loads its WAV on first use | `audio/car_audio.gd:562-713` → `_one_shot` `:685-688` → `audio_lib.gd:164` | main | small, visible (see 2c) |
| 12 | Residual pipeline compiles while racing (light/probe classes the warm-up rig cannot produce) | `docs/design/HITCHES.md` rounds 1-4 | render | visible on a cold cache (see 2d) |

## 2. Hitch candidates, ranked by how likely the owner will see them

### 2a. `_build_race` is one long main-thread frame (behind the card, not in gameplay)

The loading screen only background-loads the race scene file (`loading_screen.gd:77`). The track, car specs, car
scenes and the 48 engine loops are loaded inside `_ready` → `_build_race` (`race_scene.gd:146`, `:484`, `:534`,
`car_audio.gd:171`). Their size is the real load, and it happens in one frame.

- The progress bar has already reached 100 % (`loading_screen.gd:188`). The card then freezes for as long as that frame
  lasts. The player sees a stuck card, not a gameplay hitch.
- Perf card effect: the frame lands in the ring buffer (session started at `loading_screen.gd:191`) and so in mean, p99
  and the >20 ms share. It is not in "max after GO", which only counts from GO (`perf_card.gd` `_after_go`).
- One frame against about 3,600 a minute moves the >20 ms share by about 0.03 %, so it will not decide the verdict.
- iOS watchdog: a main-thread stall of several seconds at launch can be killed by iOS. This one is after launch, so it
  is not the launch watchdog, but it is unmeasured on a phone.
- Fix, if the card shows a long freeze: add the track scene path to the background load
  (`ResourceLoader.load_threaded_request(config.track_scene)` next to `loading_screen.gd:77`). `_load_track`'s `load()`
  then returns the cached resource. Small change; not made here.

### 2b. Music load at GO, on the first racing frame (most likely visible)

At GO, `play_race()` (`race_scene.gd:1069`) picks one of four race tracks and assigns its stream
(`music_player.gd:177`). `AudioLib.get_stream` does a synchronous `load()` the first time (`audio_lib.gd:164`). The
cache is erased whenever the music is released (`music_player.gd:98-101`).

- File sizes: 1.0 MB (`race_next_to_you.ogg`) to 2.0 MB (`race_cyberpunk_moonlight_sonata.ogg`) in
  `game/assets/audio/music/`. Only a resource read, no decode up front, but on the main thread and in the GO frame.
- This is the one hitch that lands exactly in the "max after GO" window (`perf_card.gd:270`).
- Not measured on any machine. Size class: a few ms on desktop is expected; on the phone it is unknown.
- Fix: load the chosen race track during the countdown (or in `_build_race`) and only start it at GO. Small change; not
  made here.

### 2c. First-use one-shot sounds mid-race

`nitro_ignite`, `blowoff`, `turbo_whoosh`, `shift_clunk`, `impact_heavy` and `impact_light` each load on their first
use (`car_audio.gd:562, 564, 587, 593, 608, 710-713` → `:688` → `audio_lib.gd:164`). They are WAVs of 19 to 124 KB.

- Each is a small synchronous read, once per app session (`_cache`, `audio_lib.gd:182`).
- The first nitro press and the first gear shift are the likely moments.
- Fix: touch these six ids once in `_build_race`. Not made here.

### 2d. Residual pipeline compiles after GO (cold cache only)

Measured on the desktop, cold cache, Bogaz night, 8 cars (`docs/design/HITCHES.md`, round 4): **about 99 compiles in
30 s after GO** with the warm-up, against 225 without. The rest are car meshes meeting light/probe combinations the
warm-up rig cannot name (`HITCHES.md` round 4, "Reading").

- On the desktop these never showed as frame spikes: p99 was 17.5 to 17.8 ms in every cell.
- The pipeline cache is on by default (`docs/perf/START_HITCH.md`, "Project settings"; `project.godot` does not
  override it).
- Implication for reading the card: a first race after installing a new build runs on a cold pipeline cache. The same
  track a second time reads warm.
- Not measured on an iPhone. The warm-up guard (`race_warmup.gd:35`, 4 s) means a slow phone warms fewer views, so it
  may compile more after GO than the desktop.

### 2e. Garbage collection

GDScript has no tracing garbage collector: objects are reference-counted and freed when the last reference drops. There
is no periodic GC pause to find.

What remains is per-frame allocation or tree scans in hot paths. A scan of `race/ vehicles/ traffic/ camera/ fx/
ui/hud/ audio/` for `find_children`, `get_nodes_in_group`, `duplicate()`, `create_timer` and `instantiate()` inside
`_process` / `_physics_process` / update functions found none. `perf_card.gd:309` is in `lightmap_usage()`, which runs
once per hook. Node count stayed flat at 4,461 through a 60 s race (`docs/perf/START_HITCH.md`, attempt 2).

The one large free is the warm-up rig (`race_warmup.gd:255`, `queue_free`). It happens before the countdown, behind the
grid beat.

### 2f. Other things checked

- **Retry.** A retry with the same track, car, hour and weather skips the warm-up (`race_scene.gd` `warm_needed`) and
  uses a 0.5 s grid beat (`:12`). This is by design, not a hitch source.
- **Dynamic resolution.** It cannot step on a phone today. `scaling_confirmed_on_device` is false
  (`core/graphics_preset.gd:11`), so the phone renders at scale 1.0 and Low's `dynamic_resolution` is ignored.
- **Thermal guard.** It steps down when the median fps of the last 20 s falls under 52 at a 60 cap
  (`core/thermal_guard.gd:12,14`). A step changes render settings, so it can cause one hitch of its own; the card shows
  it as `step N`.

## 3. Frame-time budget per preset, iPhone 15 Pro class

Device mapping: iPhone16,x (A17 Pro, 15 Pro / Pro Max) and newer start on **Balanced** (medium); older start on
**Performance** (low); High is never auto-picked (`core/settings.gd:151-160`). The game caps at 60 fps
(`project.godot:15`, `Settings.fps_cap` 60). The Quality perf mode caps at 30 (`settings.gd:126-135`).

The budgets below are **targets derived from the code's own thresholds**, not measurements:

- frame at 60 fps = 16.7 ms.
- `gpu` target ≤ 13.3 ms. The dynamic-resolution controller treats render time × 1.25 as the frame cost, so 80 % of the
  budget reads as "on budget" (`settings.gd:118-123`).
- Pass line, from `perf_card.gd:27-33` and `verdict()` `:266-279`: >20 ms share ≤ 3 %, no frame over 100 ms after GO,
  20-minute average ≥ 55 fps, no memory warning.

| card line / field | Performance (low) | Balanced (medium), default on 15 Pro | Quality (high) | desktop reference, Taksim night, phone profile, RTX 5060 Ti, 1954x1080 (NOT an iPhone number) |
|---|---|---|---|---|
| MSAA / post AA | FXAA | MSAA 2x | MSAA 2x | — |
| render scale shown on the card | 1.00 (phone; 0.67 not confirmed) | 1.00 | 1.00 | — |
| `gpu` ms | ≤ 13.3 | ≤ 13.3 | ≤ 13.3 | low 1.52 (off), medium 3.85 (2x), high 2.61 (2x) (`MSAA_HIGH_IPHONE.md`) |
| `p50` | ≈ 16.7 (cap) | ≈ 16.7 | ≈ 16.7 | 16.7 (cap) |
| `p95` / `p99` | ≤ 17.5 / ≤ 20 | ≤ 17.5 / ≤ 20 | ≤ 17.5 / ≤ 20 | p95 17.0-17.3, p99 17.5-17.8 (`HITCHES.md` r4 / RC check) |
| `>20ms` share | ≤ 3 % | ≤ 3 % | ≤ 3 % | — |
| `max after GO` | ≤ 100 ms | ≤ 100 ms | ≤ 100 ms | 35-67 ms in 30 s (`HITCHES.md` r4) |
| `min20` fps | ≥ 55 | ≥ 55 | ≥ 55 | — |
| draws / prims budget | 250 / 230k | 350 / 450k | 500 / 450k | low 185 / 178k, medium 253 / 247k, high 336 / 306k |
| VRAM MB (desktop value only, for scale) | — | — | — | low 386, medium 720, high 732 |
| thermal `step` | 0 | 0 | 0 | — |

Notes on the table:

- **Budget sources.** Draw budgets are 250 / 350 / 500 (`GRAPHICS_BENCHMARK.md:253`). Primitive budgets disagree
  between documents: `graphics_preset.gd:100-101` says Low 230k / 230 draws and High 450k / 500;
  `MSAA_HIGH_IPHONE.md` says High 420k. Medium has no primitive budget of its own; 450k is the city brief
  (`GRAPHICS_BENCHMARK.md:130`). Treat these as approximate until one budget file is the source.
- **Phone pixel count is unknown from code.** The phone renders at scale 1.0 at its own resolution, and the card does
  not print the viewport size. So the desktop `gpu` ms cannot be scaled to the phone, even roughly.
- **`gpu` is one sample per refresh.** The card reads it once every 60 frames (`perf_card.gd:328`, `_refresh` every
  `REFRESH_FRAMES`); it is not an average. Take the reading from several photos, not one.

### How to read the owner's card

1. **Read the verdict only in Performance mode (60 fps).** In the Quality perf mode (30 fps cap) every frame is about
   33 ms, so `>20ms` is about 100 % and the card always says `MISS >20ms`. The thresholds are fixed and do not scale
   with the cap (`perf_card.gd:29, 268`).
2. **First race after installing build ios-perf-2 = cold cache.** Run the same track twice and photograph both cards.
   A `max after GO` that is high on run 1 and low on run 2 means pipeline compiles (2d). High on both, and at GO, means
   the music load (2b).
3. **`gpu` ≤ 13.3 but p99 > 20** means CPU or main-thread stalls (2b, 2c, physics, script), not the GPU.
   **`gpu` > 13.3** means GPU-bound: drop to Performance, or confirm the render scale on the device.
4. **`min20` falling with `step` > 0** means thermal. The card has no thermal API ("thermal n/a"); use the `drift`
   value.

## 4. Proposed follow-ups (none made here)

| change | file | size | expected effect |
|---|---|---|---|
| Background-load the track scene with the race scene | `ui/menus/loading_screen.gd:77` | ~3 lines | removes most of the frozen-card frame (2a) |
| Preload the chosen race music before GO | `audio/music_player.gd`, `race/race_scene.gd:1069` | ~10 lines | removes the GO-frame load (2b) |
| Touch the six one-shot sound ids in `_build_race` | `race/race_scene.gd` | ~3 lines | removes first-use loads (2c) |
| Print the viewport pixel size on the card | `ui/hud/perf_card.gd:360` | 1 line | lets desktop `gpu` ms be scaled to the phone |
| Scale the card's 20 ms line with the fps cap | `ui/hud/perf_card.gd:268` | ~2 lines | a usable verdict in 30 fps mode |
| Time `_build_race` and the GO frame once on desktop, cold and warm | devtools | run only | turns 2a/2b from "unmeasured" into numbers |
