# Aurelion (bosfor_yildirim) AAA gate 1

Image: aurelion_before_after.jpg. Left = before (red studio paint; garage frame is the garage close-up), right = after (silver studio paint). Camera angles of the hood, wheel and LOD1 rows differ slightly between before and after; the "before" LOD1 frame is a distant shot (no close LOD1 frame existed).

Design sheet: assets_src/ai_generated/chatgpt/car_design/aurelion_design_sheet.png

Changes (assets_src/vehicles/hero_reshape/aurelion_aaa.py, last post step in the vehicle config):
- Paint normals low-passed (moving least squares) so hood, flanks and roof reflect smoothly. LOD0 noise p99 7.8 to 8.3 degrees (gate 9).
- The white bar across the hood is gone. The light blade now sits on the nose lip as in the sheet.
- Recessed intake mouth with bezel, dark tunnel and vanes at LOD0.
- Corner lamp units with housing, reflector, LED stack and lens.
- Faceted grey fender slits replaced by smooth dark vents with carbon louvres.

Triangles (Godot-measured), before to after: LOD0 89080 to 87979, LOD1 22865 to 23156, LOD2 6185 to 6887, LOD3 unchanged shape (2375 in Blender), wheel rig 29552 unchanged.

Not done: brake discs and calipers, panel gap seams, glass changes, tail lamp rebuild. The LOD3 file was only re-exported.
