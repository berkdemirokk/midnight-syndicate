# Wave 8 vehicle seam classification (2026-12-06)

Method: `classify_seams.py` / `classify_all.py` (in this folder) import each shipped LOD0 and classify every
position whose duplicated loops carry normals split by more than 60 degrees:

- **gap** - the position touches a boundary edge (panel gap or open edge): intentional.
- **crease** - adjacent faces genuinely meet at more than 35 degrees: intentional hard edge.
- **defect** - smooth-connected faces whose normals were split: accidental.

## Noctra Sable (after the repair in 735166d1)

`CLASSIFY gap=298 crease=0 defect=0`

All remaining hard splits sit on panel gaps. Welding further would close the door and bumper gaps, so the
body repair is complete.

## Whole fleet (33 shipped LOD0 models)

`SEAMS_TOTAL cars=33 with_defects=4 defects=4`

Four cars have exactly one accidental seam each (bosfor_galata, bosfor_moda, bosfor_pera, bosfor_sahil);
police_patrol has one intentional crease. Every other split in the fleet is a gap.

The four single-seam defects are not repaired here on purpose: the cars carry UVs and textures, so the
Noctra weld would merge UV islands, and re-authoring all normals (clear custom normals + smooth by angle)
risks changing the look of four production cars for one seam each. Recorded for a future, targeted pass
that edits only the affected loops.
