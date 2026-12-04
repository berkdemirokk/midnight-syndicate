# Full race benchmark recording

One uninterrupted engine recording (real renderer, real game audio, engine movie writer) of the whole player flow:
main menu, garage with the hero car `noctra_sable` (chosen through the carousel), career screen, loading card, then the
Bosphorus coast road at night (`ortakoy_night`, 1 lap, the event the career opens with): grid, engine on the grid,
countdown, launch, gear changes, corners, one scripted handbrake drift, one scripted nitro burn, the finish line and the
results screen.

The scenario is `game/devtools/scenarios/full_race_benchmark.gd`. It walks the real scenes the way the player does
(`Router.goto` main menu, GARAGE row, garage carousel and SELECT, RACE, career screen, START through `LoadingScreen`,
`race_scene`). The driver is the autopilot (skill 0.97, the career evidence setting): this is regression evidence, not
human approval. It drives the player's own car with the player's camera and HUD. Only two things are scripted, by input:
the drift (handbrake for 0.5 s, then throttle and steer through the sharpest corner 80..600 m ahead, as
`race_bogaz` does it) and the nitro (`RaceScene.force_player_nitro`). The car's position and velocity are never touched.
Nothing in gameplay, physics, audio or visuals changed for it.

## Commands

Easiest: `py -3.10 evidence/benchmark/run_benchmark.py desktop|phone [--out <dir>]` takes the GPU lock, records, and writes
`bench_<variant>.avi`, `.log` and `.index.md` (default folder `%TEMP%\street_empire_bench`). The raw commands it runs:

Take the machine GPU lock (`%TEMP%\street_empire_gpu.lock`, see `tools/ui_capture.py`) around the run: one GPU process at
a time. `<tmp>` is a folder with a few GB free (the AVI is MJPEG, about 1.5 to 3 MB per second at 1080p).

Desktop, High, 1920x1080:

```
godot --path game --resolution 1920x1080 --position 20000,0 --fixed-fps 30 --write-movie <tmp>/bench.avi res://devtools/capture_boot.tscn -- --capture=full_race_benchmark --with-audio --preset=high --timeout=420 > <tmp>/bench.log
```

Phone profile, Low, 19.5:9 (phone HUD layout, touch pads visible, phone detail profile). The engine movie writer sizes
the video from the project viewport, not from the window, and a 1920x1080 monitor cannot open a 2556 px window, so the
phone run needs a temporary `game/override.cfg` (never committed; `run_benchmark.py` writes and removes it) and a window
of the same aspect that fits the monitor:

```
# game/override.cfg
[display]

window/size/viewport_width=2556
window/size/viewport_height=1179
```

```
godot --path game --resolution 1900x876 --position 20000,0 --fixed-fps 30 --write-movie <tmp>/bench_phone.avi res://devtools/capture_boot.tscn -- --capture=full_race_benchmark --with-audio --preset=low --phone --timeout=420 > <tmp>/bench_phone.log
```

The 1080p desktop run needs no override (`--resolution 1920x1080`). A window of another aspect than the project viewport
crops the video (the UI is cut at the edges), so do not change `--resolution` on its own.

`godot` is `C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe`. The window is hidden off-screen by the
harness. `--with-audio` is required: without it the harness mutes the master bus and the movie has no sound. Keep
`--timeout=420` (the harness default is 120 s and the whole flow takes about 100 s of recorded time plus the warm-up).

Other arguments after `--`:

| argument | meaning |
|---|---|
| `--fps=30` | only if the run uses another `--fixed-fps`; otherwise read from the engine |
| `--stop=<mark>` | end the run right after that mark (quick check, e.g. `--stop=go`) |
| `--results-hold=7` | seconds the results screen stays in the recording |
| `--hints` | keep the three first-race tutorial cards (off by default: they cover the top of the HUD in the first career race) |
| `--event=<id>` | another career event (default `ortakoy_night`) |

The run also writes one PNG of the results screen to `evidence/screens/full_race_benchmark/` with its sidecar (the
`render` block names preset, scale, adapter and whether the lighting is valid; a frame with `lighting_valid: false`
is not look evidence).

## Marks

The scenario prints `BENCH_MARK <name> frame=<n> t=<s> [detail]` to the log. `n` is the movie frame (0-based, the
frame number inside the AVI), `t = n / fps`.

| mark | moment |
|---|---|
| `menu` | main menu on the hero car (showroom) |
| `garage` | garage opened, hero car on the turntable (views: overview, front, side, rear 3/4) |
| `hero_selected` | SELECT pressed on the hero car after stepping to the next car and back (profile's selected car is `noctra_sable`) |
| `event_select` | career screen on `ortakoy_night` |
| `loading` | START pressed, loading card |
| `race_loaded` | race scene is the running scene |
| `grid` | pre-race warm-up done, cars on the grid, engines running |
| `countdown` | countdown starts (tick 3) |
| `go` | GO, launch |
| `nitro_auto_start`, `nitro_auto_end` | the autopilot's own nitro bursts before the scripted one (launch, repeated) |
| `first_shift` | first gear change after GO; later ones are `shift` (up to 6) |
| `finish_line` | the player crosses the line; the autopilot keeps driving until the race ends |
| `drift_corner` | the corner picked for the drift (`s` = metres along the lap) |
| `drift_start`, `drift_end` | the car's own `drift_started` / `drift_ended` signals (score in `drift_end`) |
| `nitro_start`, `nitro_end` | the scripted nitro burn after the drift |
| `finish` | the race ends and the results are built: every car is in, or RaceManager.finish_wait_s (15 s) after `finish_line` (position and time in the detail) |
| `results` | results screen is up |
| `end` | scenario done |

## Index table

```
py -3.10 tools/bench_index.py <tmp>/bench.log          # plain table
py -3.10 tools/bench_index.py <tmp>/bench.log --md     # Markdown table for this README
```

Exit code 0 means every required mark is in the log (`menu garage hero_selected event_select loading grid countdown go
first_shift drift_start drift_end nitro_start nitro_end finish_line finish results`).

Cut a clip by mark with ffmpeg (time from the table):

```
ffmpeg -ss <t> -t <seconds> -i bench.avi -c:v libx264 -crf 18 -c:a aac clip.mp4
```

## Evidence

See `TEST_RUN.md` in this folder for the verification run of the scenario (marks, result, machine). The long final
recordings are made by the director after the city merge.
