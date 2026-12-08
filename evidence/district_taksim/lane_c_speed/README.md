# Lane C: Taksim road read at speed, moving chase on the S-bend (2026-12-08)

Scenario `game/devtools/scenarios/taksim_speed.gd`:
- It runs the real race with the autopilot player, 5 mixed rivals and the game's own chase camera.
- The sim is not frozen. Shots are taken while the car drives, 0.25 s apart.
- It starts shooting once the player is on the S-bend (s 250-610) at `--min-kmh` or more.

Command:

```
godot --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 res://devtools/capture_boot.tscn -- --capture=taksim_speed --tod=day --preset=low --phone-profile --min-kmh=190 --timeout=420
```

## Speed reached
- With `--min-kmh=200`, two laps never reached 200 km/h inside the S-bend: the top there was 199 km/h.
- The car reaches 207-211 km/h right after the bend exit, on s 641-689. The bend itself is taken flat at about 190-199 km/h.
- The run kept here used `--min-kmh=190`.

| shot | s (m) | km/h | chase FOV |
|---|---|---|---|
| 0 | 600 (bend exit) | 190 | 57.4 |
| 1 | 641 | 208.6 | 59.6 |
| 2 | 684 | 202.8 | 53.6 |

## Render and perf (sidecar of shot 1)
- Render: `{"adapter": "NVIDIA GeForce RTX 5060 Ti", "adapter_type": "discrete", "lighting_valid": true, "phone_profile": true, "preset": "low", "rendering_method": "mobile", "screen_space_aa": "fxaa", "viewport_size": [1920, 1061]}`
- Perf: 178,490 prims, 149 draws, frame 5.6 ms avg / 8.9 ms p99. These are desktop numbers on the RTX 5060 Ti, not iPhone numbers.

## Read
- At 190-209 km/h the setts, tram rails, kerb line and bollards read clearly, and the road ahead stays open and bright.
- The day setts keep their new tone (lane_c_cobble).
- Note for Lane A: on s 641-684 the autopilot line runs close to the right pavement, so the standing crowd and bollards pass very near the car.
