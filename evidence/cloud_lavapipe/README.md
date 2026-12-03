# Cloud software-rendered captures (lavapipe / llvmpipe)

Real Godot 4.7.2 Mobile-renderer frames from the capture harness, rendered on the CPU in the cloud container
(Mesa lavapipe Vulkan, `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`, `xvfb-run`). They show the real
engine look: shaders, lights, materials, UI. They are NOT performance evidence: frame times, fps and memory in the
`.json` files are CPU-renderer numbers and must never be read as GPU or iPhone numbers. The GPU captures in
`evidence/screens/` and `evidence/gpu_verify/` stay the reference; these never overwrite them.

Command (one scenario, ~1-2 min per frame, ~5 GB RAM for the garage):
    VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" \
      godot --path game --audio-driver Dummy --resolution 960x540 res://devtools/capture_boot.tscn -- --capture=<scenario>
then move the new files out of evidence/screens/<scenario>/ into evidence/cloud_lavapipe/<scenario>/ and restore the GPU files.
