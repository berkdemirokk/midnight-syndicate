# Independent review of final/carlook (1380719f1)

Verdict: reject as a "toy look removed" delivery; mergeable only as a small, low-risk tweak.

Ran: 20 test files (car_materials, car_paint_surface, paint_finish, car_brands, brand_ui, contact_shadow, all garage_*, car_lod3, car_lod_single, world_materials, ui_garage_preview): 99 tests, 0 failed. No test edited. Diff touches only owned files. Shader diff: one extra pow, no sample, no pass.
Not run: GPU reproduction, draw-call counters (no PerfProbe checked).

Sheets looked at (Aurelion, Lumessa, Vantaro garage; Kagero, Serce race):
- Aurelion garage: before and after near identical; splitter still mid grey, intake void and headlamp patches unchanged.
- Lumessa garage: after is greyer/beige, muddier, not pearl; still a smooth balloon, flat dark rims. Arguably worse than before.
- Vantaro garage: rims slightly darker, paint unchanged.
- Kagero and Serce race: no visible difference.
Targets 2 (strips), 4, 5, 6, 7 not met; 1 and 3 barely. The author's own NOTES.md says the same.

Risks: pearl_white() also darkens light silver (Aurelion is silver) and affects every white/silver car and the player's chosen colour. PAINT_CLEAR 0.35 -> 0.5 is the value the file comment says produced foil blotches on licensed bodies (2026-12-04); not checked on those bodies.
Needs outside change: game/ui/garage/garage.gd (layer_paint with studio pano for the garage car).
