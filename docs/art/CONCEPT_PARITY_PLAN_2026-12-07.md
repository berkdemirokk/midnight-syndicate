# Concept parity plan — the whole game should look like the Istiklal concept (2026-12-07)

Owner request: "It should look like the left image; make a plan for the whole game." The left image is
`docs/art/refs_local/districts/03_Taksim_Istiklal.png`. The right image is the current Taksim night frame.

An honest starting point: the left image is a concept render, not a game frame. On an iPhone with the Mobile
renderer we cannot match it pixel for pixel. We can get close enough that someone looking at the two frames side
by side says "same place, same mood". This plan is built to reach that.

## 1. What the difference actually is (left vs right)

| # | Pillar | Concept (left) | Game now (right) | Share of the gap |
|---|---|---|---|---|
| 1 | Architecture | 19th-century stone blocks with deep cornices, columns, carved windows, iron balconies with flowers | Flat boxes; about 330 Taksim buildings are 10-triangle boxes | very large |
| 2 | Lighting | Hundreds of small warm lights: light washing up the facades, shop interiors, lamps; dark sky; strong contrast | Even, flat, washed-out light; no baked lighting (no LightmapGI anywhere in the project) | very large |
| 3 | Life on the street | Crowd, tram, flags, light garlands across the street, bollards | Empty | large |
| 4 | Composition | Narrow street, low camera, landmark at the end of the street (Galata Tower, monument) | Wide road, endless corridor, no focal point | large |
| 5 | Road | Wet cobbles, sharp red and white light lines | Smeared mirror; partly fixed (17eeec05) | medium |
| 6 | Shop windows | Detailed lit interiors, names, display goods | Flat orange light | medium |
| 7 | Image finishing | Filmic contrast, bloom, depth haze, district grade | At night, contrast and saturation are off (`grade_contrast = 1`) | medium |

Lessons from this session: changing only lighting values is not enough. Pillars 1, 2 and 3 are most of the gap.
Haiku lanes failed at art judgement. Art lanes now run on Sonnet, with lead review.

## 2. Pillars and techniques (all possible with the Godot 4.7 Mobile renderer)

### P1 — Architecture: a hero facade kit per district (the biggest lever)
- No box building in view from the road. Every building in sight within 150 m of the road gets a real LOD0/LOD1;
  beyond that, a textured impostor with baked ornament and lit windows.
- Industry method: modular facade pieces plus a **trim sheet** (one 2K texture: cornice, moulding, window frame,
  pilaster strips) plus **high-poly to low-poly normal bake** in Blender. Relief that reads at low triangle cost.
- Ornament depth targets: cornice ≥0.25 m proud, window surround ≥0.15 m, balcony 0.8–1.0 m out.
- Per-district architectural vocabulary (DISTRICT_TARGETS S1–S7): Taksim/Galata 19th-century stone; Nisantasi
  Belle Epoque plus boutiques; Dolapdere/Balat narrow bay-windowed timber houses; Ortakoy waterfront mansions;
  Maslak glass towers; Yildirim mixed housing.

### P2 — Lighting: baked static light plus many small lights
- **LightmapGI bake** (supported on Mobile): bake facade uplights, lamp pools and shop-window light onto the
  static city. This is what gives the concept's "hundreds of lights" look, and the GPU cost is low (one texture
  read). Budget: 1–2 lightmap atlases per track, ASTC compressed.
- Separate night and day bakes, or bake night only with the day lit dynamically (to be decided in the Taksim trial).
- Dynamic: only the cars and a few hero lights (shop fronts near the car).
- Night grade: contrast 1.15–1.25, a dark, saturated sky, warm/cool split (warm lamps, cool shadows).

### P3 — Life
- Crowd: **animated impostor cards** (sprite sheets rendered from CC0 3D people in Blender, 8 angles). Hundreds
  of people for a few draw calls. Close up, a few real meshes (Quaternius CC0).
- Per district: tram (Taksim), flags, light garlands across the street, bollards, cafe tables, hanging laundry
  (Dolapdere), boats (Ortakoy).
- Moving traffic and pedestrians: kept off the racing line, collision-free.

### P4 — Composition
- Every long straight ends on a **landmark**: Taksim → monument and Galata Tower silhouette; Galata → the tower;
  Ortakoy → mosque and bridge (already working); Nisantasi → clock tower or corner block; Maslak → tower cluster.
- Make the street read narrower: bollards, tables, kiosks along the sidewalk; facades closer to the kerb where the
  track allows. The track lines do not change (no gameplay change).
- Chase camera: about 10 % lower, FOV checked (game feel must be tested).

### P5 — Road
- Wet cobble (Taksim, Galata) with the pool mask plus highlight streaks (merged). Fix the remaining Taksim
  stepped columns.
- Tram rails, manholes and patches visible.

### P6 — Shop windows
- Every ground floor: a ≥0.6 m recess, an interior_mapping room (8 atlases ready; the floor face is still weak),
  awning, sign with an invented name, display goods.
- Owner AI textures (AI_TEXTURE_SPEC) feed only this layer: shopfront variety.

### P7 — Image finishing
- Per-district LUT (colour grade), bloom on lamps and neon, height fog/haze for depth.
- iPhone cost is measured on device; it is not assumed.

## 3. Order of work (a pilot first, then expand)

| Phase | Work | Done when | Estimate |
|---|---|---|---|
| 0 | Close what is already running: Taksim facade pass 2 (Sonnet), street dressing (budget) | Merged, frames reviewed | today |
| 1 | **Taksim pilot**: P1 trim sheet and facade kit, P2 LightmapGI trial, P3 crowd impostors, P4 vista, P6 shop windows | Next to the concept frame, the owner says "it looks like it" | 2–3 days |
| 2 | Pipeline write-up: the Taksim method as a checklist plus scripts (kit generator, bake, crowd cards) | Another district can run it alone | 0.5 day |
| 3 | Galata and Nisantasi (closest to Taksim in vocabulary) | Side by side with each concept | 1.5 days each |
| 4 | Ortakoy, Dolapdere | Same | 1.5 days each |
| 5 | Maslak, Yildirim | Same | 1 day each |
| 6 | Cars: hero paint, wet beads, reflections (car realism) | Studio and race frames | 1 day |
| 7 | iPhone measurement (TestFlight), Low preset tuning, independent score | Score ≥ 90 for a release | 1 day |

Total: about 12–15 working days. One day cannot bring the whole game to this level; trying would repeat today's
light-only tweaks.

## 4. Rules (unchanged)
- Every district: a Godot capture before and after, placed side by side with the concept. If the lead's
  comparison does not show a clear difference, it is not merged.
- Budgets: High ≤450k primitives / ≤500 draws, Low ≤230k / ≤250 per frame; iPhone numbers only from the device.
- Assets: CC0 / CC BY 4.0, recorded in the manifest and licences file; no brands or logos (the tram livery and
  shop names are invented).
- Art lanes run on Sonnet; the review, tests and merge decision stay with the lead.

## 5. Owner decisions
1. The time estimate (about 12–15 days) and the "Taksim pilot first" order.
2. A LightmapGI bake grows the build by about 5–15 MB per track (measured in the pilot).
3. The chase camera is about 10 % lower (affects game feel; the owner plays it and decides).
