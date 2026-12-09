# cloud_signs: lavapipe look preview (CPU, NOT evidence of final look or performance)
Nisantasi night, `nisantasi_gate --tod=night --phone-profile --preset=low`, 960x540, llvmpipe, GALLIVM_PERF=nopt, lighting_valid true.
- before/: base 6ec9cbee (integration/merge-all-2026-12-08)
- after/: cloud/signs-textures d6fe5ca6
Preset high ran out of memory: 13.5 GB in the container, and the GitHub preview runners shut down.
Honest look: at 960x540 on the CPU the two still frames match. The changes (mipmaps, anisotropy, ASTC for
lettering, the neon sub-pixel fade) act on shimmer under motion, minification at phone resolution and ETC2 block artefacts,
and a still CPU frame cannot show those. A GPU or iPhone check is still needed.
