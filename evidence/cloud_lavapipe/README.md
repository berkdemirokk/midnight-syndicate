# Cloud software-rendered captures (lavapipe / llvmpipe)

Real Godot 4.7.2 Mobile-renderer frames from the capture harness, rendered on the CPU in the cloud container
(Mesa lavapipe Vulkan, `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`, `xvfb-run`). They show the real
engine look: shaders, lights, materials, UI. They are NOT performance evidence: frame times, fps and memory in the
`.json` files are CPU-renderer numbers and must never be read as GPU or iPhone numbers. The GPU captures in
`evidence/screens/` and `evidence/gpu_verify/` stay the reference; these never overwrite them.

## GALLIVM_PERF=nopt is required (found 2026-12-03)

Mesa llvmpipe (LLVM 20.1.2) miscompiles the Mobile renderer's scene shader: as soon as one DirectionalLight3D has
shadows enabled, every directional light loses its diffuse term and only the specular lobe is left. A minimal scene
shows it (grey plane, one light: display-linear 0.198 without the shadow, 0.012 with it), and it stays broken after
the shadow is turned off again. `GALLIVM_PERF=nopt` (no LLVM optimisation passes) gives the right picture
(0.198 with the shadow). With it the cloud garage frame matches the owner's GPU frame of the same scene
(evidence/screens/garage_q85/after_4682d3ce/desk_paint_white.jpg and desk_paint_red.jpg): bright paint, clipped front,
dark flank. Without it the same car renders grey and maroon.

Frames in this folder rendered before this note, without the variable:

| folder | scene has a shadowed directional light | lighting |
|---|---|---|
| `garage/`, `garage_sharpness_step1/`, `paint_clearcoat_ab/` | yes (the garage key light, on every preset) | unlit by the key and the fill: valid for edges, sharpness and layout only, not for the look |
| `tod_tracks/` (day, Low) | no (Low has no sun shadows) | valid |

Any High or Medium race frame rendered in the cloud before this note (sun shadows on) is unlit as well. Decisions taken
from such frames have to be looked at again on correct frames; the clear-coat A/B in `paint_clearcoat_ab/` is one.

Command (one scenario; the garage needs about 5 GB RAM, about 3 min to the first frame and 10-40 s per frame after):
    GALLIVM_PERF=nopt VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
      godot --path game --audio-driver Dummy --resolution 960x540 res://devtools/capture_boot.tscn -- --capture=<scenario>
then move the new files out of evidence/screens/<scenario>/ into evidence/cloud_lavapipe/<scenario>/ and restore the GPU files.
