# City kit diag: blank grey facade in Nisantasi Low frame
- Frame: evidence/cloud_lavapipe/tod_tracks/nisantasi_day_low.png (sidecar: preset low, 960x540). Lap 10% = s 122 m.
- Layout buildings near s 120-135 m: bld_ns_b2, bld_apt_c1, bld_ns_a3, bld_ns_a4 (s 132.2, left). bld_ns_a4 is the only greige (M_Plaster_Greige) Nisantasi wall, so the grey block is most likely a4. Not confirmed without a render.
- Generator: assets_src/world/kit_istanbul_modular/build_modular.py calls city_families.build_city (nsbelle family). Side and back faces go through plain_face() (city_families.py:856).
- Cause: plain_face() emits only window holes. Floor bands and corner columns exist only on the front (plan items). Window reveals (win_lite) and the cornice are LOD0 only, so at LOD1 a side wall is plain stucco with dark holes.
- Not the cause: side faces already use sp["wall"], the same stucco as the front. side_windows gives about 4 bays per floor, so windows are not missing.
- Line 949 "side and back windows keep their reveals only" is in build_apt70 (bld_dd_h1/h2), not Nisantasi.
- Not a LOD-setting bug: LOD1 is used by distance policy. The defect is the LOD1 side-face content.
- Fix (step 2): nsbelle only, via a frame= argument to plain_face: floor bands and corner columns (LOD0 boxes, LOD1 flat quads).
