# Race camera look previews (cloud, 2026-12-09)

visual-preview.yml on Mesa lavapipe, Bogaz night, preset Low, 960x540, shot about 10 s after GO.
**Every frame here has "lighting_valid": false** (the workflow does not set GALLIVM_PERF=nopt): look previews, not evidence.
Render block (all frames): llvmpipe (LLVM 22.1.2), cpu, mobile renderer, preset low, scaling_3d_scale 0.67, fxaa, phone_profile false.

- before_t10: base integration/merge-all-2026-12-08 before PR 22. The car's rear sits in the middle of the frame on a straight (the owner's complaint).
- after_far_t10: merged camera with integration 09327489 (far preset F). The car is small and low, and the road, a rival and the city fill the frame. Framing log: back 11.3 m, up 1.8 m, fov 75.8, 220 km/h.
- after_hood_t10: --camview=hood, but rendered before PR 23. race_scene's set_mode(CHASE) at GO put it back in a chase (mode=0, the default rig); PR 23 fixes this.
- near and bumper at 10 s: no frame. Both jobs froze (Godot's own --timeout=5400 never fired, no output) and were cancelled at the 120 min job limit. bumper and hood should have rendered the same scene in that run, and only one froze, so this points at the lavapipe runners, not the camera. The 16 s shots and the whole first after-run froze the same way.
No corner frame yet: all shots at 9-10 s are on the Bogaz straight.
