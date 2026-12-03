# Garage sharpness, step 1 of the quality recovery plan (2026-12-03, cloud lavapipe CPU render, no perf meaning)

Garage overview and front at `--preset=medium`, 1920x1080, same cameras, default car.

- before: Medium as shipped until now: 3D at 0.85 scale, bilinear upscale, no anti-aliasing (`perf.scaling_3d_scale` 0.85).
- after: the showroom profile (Settings.set_showroom): native scale and MSAA 4x on desktop Medium/High, anisotropy 16x.

`crops_before_left_after_right.jpg`: 2x nearest-neighbour crops, before left, after right. Wiper, mirror housing,
rim spokes, seat edges and the hood badge lose the stair-steps. Mean |Laplacian| of the four crops: 12.8 -> 16.9,
5.7 -> 7.5, 8.0 -> 10.7, 3.3 -> 3.9. The frame times in the JSON files are CPU-renderer numbers.

Not changed by this step (step 2 of docs/design/QUALITY_RECOVERY_PLAN_2026-12-03.md): the black lower-door band,
the grey read of the white paint, the hood bloom, the grey stripes.
