# Engine probes (2026-12-14)

Two small scripts that run in an **empty Godot 4.7.2 project** (Mobile renderer, no game code). They isolate two
things that showed up in the game's desktop measurements. Machine: the development PC (Windows 11, RTX 5060 Ti 8 GB,
one 1920x1080 display at 180 Hz). These are desktop results; they say nothing about an iPhone.

The empty project is one file, `project.godot`:

```
config_version=5

[application]
config/name="ridprobe"
config/features=PackedStringArray("4.7", "Mobile")

[rendering]
renderer/rendering_method="mobile"
```

## 1. `rid_probe.gd`: the shutdown warning `7 RIDs of type "Texture" were leaked.`

Every windowed run of the game ends with this warning from `RenderingDevice::finalize`
(`servers/rendering/rendering_device.cpp`). The script builds one small scene per case (camera, sun with shadow,
procedural sky, a plane and a box, plus the case's extra element), draws 60 frames and quits.

```
Godot_v4.7.2-stable_win64_console.exe --path <empty project> --audio-driver Dummy --verbose -s rid_probe.gd -- --case=<name>
```

| Case | Extra element | Warning at exit |
|---|---|---|
| `refl` | one `ReflectionProbe` (update once) | **`7 RIDs of type "Texture" were leaked.`** |
| `decal` | one `Decal` | none |
| `subvp` | one `SubViewport` with its own camera, shown in a `TextureRect` | none |
| `lights` | an omni and a spot light with shadows | none |
| `glow` | glow, fog and colour adjustment in the environment | none |

So the same seven textures are reported by an empty project with one reflection probe and by nothing else that was
tried. In the game the number is 7 after 7 race loads and after 10 race loads alike, and a `--verbose` exit lists no leaked object
and no resource still in use. Reading: this is shutdown behaviour inside the engine's reflection probe code on the
Mobile renderer. It is not game code, and the count does not grow with play. We do not claim a driver bug, and we do
not claim it is harmless on every machine; we have no report of a visible effect. The engine source was not changed
and the reflection probes stay in the game (supervisor ruling, directive #031).

The cases `particles`, `msaa`, `scale`, `refl_always`, `base` and `all` exist in the script; they were not needed for
this conclusion and their runs are not reported here.

## 2. `timer_probe.gd`: why hidden-window runs showed a 31 ms p99

The script sets `Engine.max_fps = 60`, records 300 wall-clock frame intervals (`Time.get_ticks_usec()`), then times
100 calls of `OS.delay_msec(1)`.

```
Godot_v4.7.2-stable_win64_console.exe --path <empty project> --audio-driver Dummy --resolution 1920x1080 --position <x,y> [--always-on-top] -s timer_probe.gd
```

| Window state | `Sleep(1)` mean | Frame p50 | p95 | p99 | Max | Frames over 20 ms |
|---|---|---|---|---|---|---|
| Behind the foreground window (`--position 20000,0`; Windows moved it to x = 1280) | 15.405 ms | 16.569 | 18.459 | 30.618 | 31.736 | 10 of 300 |
| Behind the foreground window (`--position 1910,40`) | 15.496 ms | 16.551 | 21.199 | 30.762 | 31.679 | 18 of 300 |
| On top, 640 px of it on screen (`--position 1910,40 --always-on-top`) | 1.515 ms | 16.669 | 16.983 | 17.099 | 17.124 | 0 |
| On top, whole window on screen (`--position 0,0 --always-on-top`) | 1.505 ms | 16.665 | 16.771 | 16.948 | 17.353 | 0 |

Godot asks Windows for a 1 ms timer at start (`timeBeginPeriod` in `platform/windows/os_windows.cpp`) and its frame
limiter sleeps in steps of that resolution. Windows 11 does not keep that promise for a process whose windows the
user cannot see: the sleep then lasts a whole 15.6 ms system tick, and a frame that misses its tick takes two. The
capture harness hides its window off screen, so every earlier p95/p99 figure near 30 ms came from the measuring
setup, not from the renderer. A player's window is visible, so players get the 1 ms timer.

Rule that follows: frame-time percentiles are only reported from runs with `--always-on-top` and the harness option
`--show-window`, with the window on screen. Such runs were made only while nobody was using the PC.
