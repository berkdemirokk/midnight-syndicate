# Gap audit rows 11 and 12: lavapipe look previews (2026-12-09, cloud, no GPU)

LOOK PREVIEWS ONLY. Mesa lavapipe (llvmpipe, CPU), 960x540, phone detail profile. Never performance evidence, never
final visual evidence: the GPU capture against the golden frames is still owed.

How: rendered locally in the cloud container (the GitHub visual-preview runners were shut down mid-render, out of memory).
`GALLIVM_PERF=nopt VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run ... godot --path game ... res://devtools/capture_boot.tscn -- --capture=<scenario> ... --phone-profile`.
"before" = this branch with the three look files put back to base 82cf24ca (taksim_crowd_grade.gdshaderinc,
city_01.tscn, car_materials.gd REAR_REST); "after" = branch head. Other branch changes are in both runs, so the
Taksim Low frames both draw at the phone Low dynamic scale (0.7 here, row 13).

## Row 11: Taksim day crowd (taksim_gate, --tod=day --preset=low)

Medium was asked for, but a Medium Taksim race on lavapipe was killed for memory (15 GB container) before the first shot;
Low places the same card crowd (13,668 people, 1,163 3D figures) and the same shader.
Render block (before and after identical):
`{"adapter": "llvmpipe (LLVM 20.1.2, 256 bits)", "adapter_type": "cpu", "anisotropic_filtering": 4, "gallivm_perf": "nopt", "lighting_valid": true, "msaa_3d": 0, "phone_profile": true, "preset": "low", "rendering_method": "mobile", "scaling_3d_scale": 0.7, "screen_space_aa": "fxaa", "showroom": false, "software_renderer": true, "viewport_size": [960, 540]}`
Fixed cameras, so the pairs line up. Side-by-sides: `taksim_day_*_low__before_left__after_right.jpg`.
Seen: before, the clothes are dark browns, greys and blacks, a dark band along both kerbs; after, each person wears one
of three muted tints of their card colour (blues, teals, browns, greys), the band reads as people. Same draws.

## Row 12: City night (tod_tracks, --only=city:night --preset=medium --at=3)

The race clock runs slower than real time on lavapipe: "3 s" landed at 0.24 s (before) and 0.78 s (after), both on
the grid; the after car is about 8 m further on. The process is killed for memory after the shot, so the before run
wrote no sidecar; its log line: `[CAPTURE] run preset=medium profile=phone adapter_type=cpu lighting_valid=true adapter=llvmpipe`.
After render block:
`{"adapter": "llvmpipe (LLVM 20.1.2, 256 bits)", "adapter_type": "cpu", "anisotropic_filtering": 8, "gallivm_perf": "nopt", "lighting_valid": true, "msaa_3d": 2, "phone_profile": true, "preset": "medium", "rendering_method": "mobile", "scaling_3d_scale": 0.85, "screen_space_aa": "off", "showroom": false, "software_renderer": true, "viewport_size": [960, 540]}`
Side-by-side: `city_night_medium__before_left__after_right.jpg`. Draws 311 before, 309 after.
Seen: before, the road under and ahead of the car is black; after, the lane ahead carries a cool blue pool with the
lane lines readable and a warm pool at the right kerb. Road patch ahead of the car (x 250-380, y 330-380) mean RGB
(0.7, 1.7, 1.7) -> (5.3, 12.2, 39.3) of 255; the near-left foreground between pools stays dark.
A first after run with strength 0.3 only (both sets) barely changed the frame (blue 1.7 -> 4.6): the cool set needed
lamp_pool_cool_gain 2.0.
