# Hero paints in Godot, 2026-12-07

`car_studio_paint5 --car=<id>` (new scenario), ShowroomSet studio, RTX 5060 Ti, desktop profile, 1920x1080, every
sidecar lighting_valid true. Rows: white, black, metallic grey, red, blue. Columns: front, side, rear, front 3/4.
Crops of the real frames (PNG not in git). Source commit: 9e81b43b plus this scenario.

Lead review:
- kestrel_apex (paint gate pass, noise 7.9): highlights flow over the doors and haunches in every colour.
- noctra_sable (noise 18.5): rippled side highlight on white and grey, the waves the zebra showed.
- kestrel_revenant (18.2): most of the top is the M_Carbon body material; white side highlight broken into streaks.
- The studio's orange backdrop panel tints every rear view orange (a white car reads amber from behind). This is the
  evaluation studio (ShowroomSet.build_studio); the in-game garage uses attach_garage with other lights.
