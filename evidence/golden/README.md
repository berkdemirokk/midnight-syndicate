# Golden pairs: 5beffe7b (2026-11-29) against the current build

The owner named commit 5beffe7b (2026-11-29 16:14, "Garage and menu cars cast their shadow from a LOD1 proxy") as a
visually successful build. These frames re-render that commit and the current build (`origin/fx/pr14-gpu` = 815b4b2f)
on the same machine, with the same scenario, car, track, hour, weather, resolution and graphics preset. The committed
frames inside 5beffe7b (evidence/screens/...) are left untouched; nothing here replaces them or evidence/golden/manifest.json.

Machine: Windows 11, NVIDIA GeForce RTX 5060 Ti 8 GB, Vulkan, Godot 4.7.2 stable, Mobile renderer. Desktop frames, not
iPhone evidence. Captured 2026-12-03 20:14-21:25 under the shared GPU lock, one GPU process at a time.

## Folders

* `2026-11-29_5beffe7b/` - the historical build (worktree `golden-5beffe7b`, detached at 5beffe7b, never edited).
* `current_815b4b2f/` - the current build (fx/pr14-gpu head 815b4b2f plus the capture-only scenario below).
* `pairs/` - side by side, historical LEFT, current RIGHT, same file name as the two single frames.
* `*/speed_bogaz_night/` - 30 consecutive frames (3.0 s at 10 fps) around the top speed of each build's reel.

All files are JPG quality 85 made from the harness PNGs (the reels are the harness JPGs, copied unchanged).

## Command (both builds, identical)

```
Godot_v4.7.2-stable_win64_console.exe --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 \
  res://devtools/capture_boot.tscn -- --capture=<scenario> --preset=<high|low> [args] --timeout=600
```

| Pair prefix | Scenario and args | What is identical |
|---|---|---|
| `tod_tracks_<track>_<hour>_<preset>` | `tod_tracks --tracks=bogaz,maslak,city --tods=day` and `--tods=night` | noctra_sable (Tenko R), use_garage_paint false (candy red), 5 rivals with rival_mix, autopilot skill 0.97, 2 laps, weather "" (night rains, day dry), traffic default, chase camera preset B, shot 10.0 s after GO, HUD on, 1920x1080 |
| `garage_<shot>_<preset>` | `garage` | fresh temporary profile, starter car, same orbit poses and settle times. The starter opens red at 5beffe7b and in the maker's white now, so these pairs differ in paint; use `garage_red_*` for paint |
| `garage_red_<shot>_<preset>` | current: `golden_match` (new, game/devtools/scenarios/golden_match.gd); historical: `garage` | starter saved as candy red 8E0F1E first, then overview / front / rear34 / closeup_wheel with the 5beffe7b poses. 5beffe7b shot closeup_wheel after its blue paint step, so that one pair is blue against red |
| `car_studio_<shot>_<preset>` | `car_studio` (script identical in both builds) | ShowroomSet stage, same camera marks, paints and shots |
| `speed_bogaz_night_high` | `gameplay_reel --track=bogaz --tod=night --fps=10 --seconds=25` (High only) | noctra_sable, 5 rivals (no mix), traffic on, autopilot 0.97, 960x540 frames resized bilinear from the 1920x1080 window (the only size 5beffe7b can write) |

Galata is not in these pairs: the track does not exist at 5beffe7b.

## Graphics preset definitions (both builds pass --preset explicitly)

| Field | 5beffe7b High | current High | 5beffe7b Low | current Low |
|---|---|---|---|---|
| 3D scale | 1.0 | 1.0 | 0.67 | 0.67 (dynamic resolution on, desktop) |
| MSAA | 2x | 2x; garage/menu showroom 4x at scale 1.0 | off | off |
| anisotropy | engine 4x | 16x | engine 4x | 4x |
| race viewport mesh_lod_threshold | 1 px (engine) | 2 px | 1 px | 4 px |
| road mirror mesh_lod_threshold | 1 px | 8 px | (no mirror) | (no mirror) |
| rival LOD2 start | 35 m | 50 m desktop profile | 16 m | 12 m, rivals min LOD1, car mesh_lod_bias 0.3 |
| post-FX speed blur taps | 5 | 0 | 0 | 0 |

## Speed windows

Neither reel holds 3 s above 200 km/h (5beffe7b peak 211 km/h at 9.5 s, current 209 km/h at 10.8 s), so each folder is
the 3 s around its peak: 5beffe7b 8.0-10.9 s (178, 211, then a contact at 108 km/h), current 9.3-12.2 s (187-209-177 km/h).
The autopilot fired nitro in the 5beffe7b window and not in the current one, so the nitro FOV kick, camera push-back and
speed lines (nitro-only since b473bc87) are not equal in that pair.

## Notes

* The shared pipeline cache `%APPDATA%/Godot/app_userdata/Midnight Syndicate/vulkan/pipelines.mobile.nvidia_geforce_rtx_5060_ti.cache`
  reached 2 147 464 281 bytes (just under 2^31) at 20:20; from then every windowed capture segfaulted (exit 139) in
  both builds. The later runs used a private APPDATA copy without that cache and all passed. The file was not deleted.
* Race frames are a live race: the AI, physics and grid changed since 5beffe7b, so rival positions and the player's
  exact spot 10 s after GO differ (the hour, weather, car, camera rig and track section are the same).
