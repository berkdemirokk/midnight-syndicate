# Restore lane 2: day road (fx/restore2-road)

Base `origin/fx/pr14-gpu` 014cc1f3. Machine: Windows 11, RTX 5060 Ti 8 GB, Vulkan, Godot 4.7.2, Mobile renderer
(desktop frames, not iPhone evidence). Captured 2026-12-03 under the shared GPU lock, private APPDATA (pipeline cache
workaround), with the golden README command:

```
Godot_v4.7.2-stable_win64_console.exe --path game --audio-driver Dummy --resolution 1920x1080 --position 20000,0 \
  res://devtools/capture_boot.tscn -- --capture=tod_tracks --preset=<high|low> --tracks=bogaz,maslak,city,taksim,nisantasi --tods=day --timeout=900
```

Triptychs: `5beffe7b | base 014cc1f3 | candidate` (Taksim and Nisantasi are not in the golden set: `base | candidate`).

| Set | Day ROAD_TONE High (default/bogaz/taksim/maslak) | Low (default/taksim/dolapdere/yildirim) | scan_contrast | anti-tiling, tile 4 m | Verdict |
|---|---|---|---|---|---|
| base 014cc1f3 | 1.05 / 1.05 / 0.85 / 1.05 | 0.6 / 0.5 / 0.65 / 0.65 | none | no (3 m) | pale grey concrete on High (Bogaz, Maslak) |
| **A (shipped)** | 0.5 / 0.55 / 0.45 / 0.5 | 0.5 / 0.45 / 0.55 / 0.55 | 1.6 | yes | dark grainy asphalt like 5beffe7b, paint readable, no blue cast |
| B (`rejected_B/`) | 0.75 / 0.75 / 0.6 / 0.75 | 0.55 / 0.47 / 0.6 / 0.6 | 1.4 | yes | Bogaz and City still read grey; between base and A |
| C (`rejected_C/`) | same as A | 0.45 / 0.45 / 0.5 / 0.5 | 1.8 | yes | near identical to A on screen; Low sits on the real-asphalt floor (0.44) for no visible gain |

Day road_specular stays 0.3 in every set. Night and sunset are unchanged (scan_contrast 1.0, same table rows).
Set A is the bca668c7 (origin/fx/restore-road) value set, rebuilt on 014cc1f3 without its conflicts.

`road_crops_*.jpg`: the road area left of the car per track, columns 5beffe7b | base | A | B | C.
`road_patch_stats.txt`: luma, luma std-dev (grain) and blue-minus-red of two road patches per frame (the golden patches
sometimes hold a rival car: the camera spot differs, see the golden README).

Draw calls / primitives of set A (capture COUNTS lines): High max 328 draws (Taksim) / 365 184 prims (Bogaz);
Low max 202 draws (Taksim) / 204 718 prims (Bogaz). Budgets High 450k/500, Low 230k/230 hold; base is the same within 0.5 %.
