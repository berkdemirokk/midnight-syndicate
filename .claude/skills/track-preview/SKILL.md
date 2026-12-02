---
name: track-preview
description: Render race-camera previews of a track in Blender on the CPU to review city identity, massing and street composition without a GPU. Use before and after any city/building/layout change when the capture harness cannot run (cloud sessions).
---

# Track preview (cloud review aid)

`blender -b --factory-startup --python tools/track_preview.py -- <track> <s,s,...|auto:N> <out_dir> 960x540 16`

- Builds the track from shipped data: road GLB + every layout building (kit GLBs as linked instances), kit QA
  materials, day sky; camera 7.5 m behind / 2.4 m above the centreline, looking 30 m ahead. Taksim: 577 buildings,
  4 views in about 1.5 min on 4 cores.
- District offsets live in the layout instances (`district`, `s_offset_m`) and in the centerline JSON (`districts`).
- Always make a before set, change, then an after set; put both in one sheet and look at it.
- It is NOT evidence for the quality gate: no engine shaders, lights, props, traffic or post. Never present it as a
  game screenshot (CLAUDE.md). Final judgement needs the capture harness on the GPU.
