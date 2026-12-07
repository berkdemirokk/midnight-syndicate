# Yildirim architectural trim sheet

Sheet = 4 m x 4 m, 2048 x 2048 px (512 px/m). UV (0..1) = metres / 4.
Strips run along U and tile left-right exactly (all repeat periods divide 4 m).

**V orientation:** v = 0 is the BOTTOM of the image. The PNGs are written top-first, so image row 0 (top) is v = 1.0 (glTF / Godot convention). Rows below are listed bottom to top (R0 is the bottom strip of the image).

Normal map: tangent space, OpenGL convention (+Y green = up in V). Relief is +proud / -recessed, max 0.10 m.
Each row has 2 px of flat safety at both row edges (no relief crosses a boundary).

| row | v (m) | px from bottom | content |
|---|---|---|---|
| R0 | 0.00-0.60 | 0-307 | main roof cornice: bed moulding, fascia, cyma crown, top fillet |
| R1 | 0.60-0.90 | 307-461 | dentils 0.10 wide every 0.20 m under a small fillet |
| R2 | 0.90-1.15 | 461-589 | floor string course: torus, fillet, chamfer |
| R3 | 1.15-1.40 | 589-717 | window head: ogee architrave, drip lip on top |
| R4 | 1.40-1.60 | 717-819 | window sill: bevelled nose, drip groove under |
| R5 | 1.60-1.80 | 819-922 | jamb: two-step architrave (use rotated vertical) |
| R6 | 1.80-2.40 | 922-1229 | pilaster: shaft, recessed panel, edge beads (use rotated vertical, symmetric) |
| R7 | 2.40-3.00 | 1229-1536 | rustication: V channels every 0.30 m (centred at 0.15 / 0.45 of the row, so the row also tiles vertically); vertical joints every 0.5 m, staggered by 0.25 m between courses |
| R8 | 3.00-3.40 | 1536-1741 | balcony slab edge: fascia, bottom drip lip, corbels every 1.0 m (centred at x = 0.5 + k) |
| R9 | 3.40-4.00 | 1741-2048 | frieze: beads top and bottom, recessed panel + 8-petal rosette every 0.5 m |

Deviations from the brief: rustication block joints are every 0.5 m (0.6 m does not divide 4 m, tiling wins); joints sit at x = 0.125 + 0.25k so none lands exactly on the U seam. Row boundaries are rounded to whole pixels.

## How it was made

Not a Cycles bake: each row profile is evaluated analytically as a height field (numpy inside Blender's Python), and the tangent-space normal and cavity AO are derived from it. This is exact, tiles perfectly, is deterministic and takes about 6 s. Basecolor = neutral warm plaster (linear ~0.6) x plaster grain x AO x groove dirt; roughness = 0.78 base, rising to ~0.9 in crevices, plus grain. A Cycles preview with a low raking sun (upper left, 25 deg) is rendered at the end.

```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python build_trim_sheet.py
```

Outputs: `game/assets/world/yildirim/trim/yd_trim_{basecolor,normal,roughness}.png` and `yd_trim_preview.png` next to the script.

Licence: project-owned; plaster grain derived from the Poly Haven CC0 set white_plaster_02 already in the repo.
