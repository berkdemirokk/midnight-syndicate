# Car materials, 2026-12-03 (commit 86bc70e3)

`car_studio_vela` (noctra_vela, one of the ten modern cars whose tail lamps have no UVs), `--preset=high`, 960x540,
cloud CPU renderer (llvmpipe, `GALLIVM_PERF=nopt`, sidecar `lighting_valid: true`). Not performance evidence.

- `vela_rear_before_gpu_after_cpu.jpg`: left the committed GPU frames (evidence/screens/car_studio_vela, RTX 5060 Ti,
  before the change), right this commit on the CPU. Rear 3/4 and lights on. The tail lamp was one flat glowing slab; it
  now shows LED rows with segment joints, at the same overall light. The studio car's rims are the default silver
  (c0c0c0, as the player's), no longer the 0.40 gunmetal. Renderers differ, so compare the lamp pattern and the rim
  tone, not the exact exposure.
- `vela_tail_closeup_after.png`: the lamp close up.

Not checked here: the other nine cars, the race camera at distance (shimmer of the rows), bloom on the GPU.
