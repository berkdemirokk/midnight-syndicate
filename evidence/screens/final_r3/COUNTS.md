# Final round 3 render counts (tod_tracks, 1920x1080, RTX 5060 Ti dev PC, not an iPhone)

## Head 424442c9 (merged lanes A, B, D), re-captured 2026-12-01

Source: evidence/screens/final_r3/tod_high.log and tod_low.log (COUNTS lines, 10 s after GO, HUD on), 12 shots each, errors=0.
Contact sheets: tod_high_sheet.jpg, tod_low_sheet.jpg (frames in evidence/screens/tod_tracks/).
A cell marked `^` is above the 3dfbed50 reference below (draws or primitives). Nothing is hidden; equal or lower cells are unmarked.

A first High run on this head was discarded: the worktree's import cache was stale (16 lane B kit glbs, e.g.
`bld_mt_chamfer_b.glb`, `prop_sign_box_is_merkezi_8m.glb`, failed to load, so Maslak drew 135 to 138 draws). The project was
re-imported (`--headless --import`, 0 errors) and both passes re-run; the table is from the re-run only.

| track/time | high draws | high prims | low draws | low prims |
|---|---|---|---|---|
| city/day | 237 | 296718 ^ | 183 | 222933 ^ |
| city/sunset | 247 ^ | 294542 | 180 | 216625 |
| city/night | 251 | 297348 ^ | 192 ^ | 223578 ^ |
| maslak/day | 177 | 253296 | 157 | 188448 |
| maslak/sunset | 186 | 250840 | 155 | 185938 |
| maslak/night | 190 | 253970 | 157 | 186780 |
| bogaz/day | 253 ^ | 419036 | 212 | 303203 |
| bogaz/sunset | 267 | 416670 | 214 ^ | 302293 ^ |
| bogaz/night | 272 ^ | 421864 | 214 | 301323 |
| galata/day | 275 | 421086 ^ | 204 | 322256 |
| galata/sunset | 285 | 419651 ^ | 202 | 320766 ^ |
| galata/night | 290 | 423654 ^ | 204 | 321332 ^ |

Largest rise: city/night Low +7 draws (185 to 192) and +4203 prims (+1.9 %); city/sunset High +6 draws. Every other rise is at most
2 draws and under 0.2 % prims. Run-to-run spread was not measured on this head (one run per preset); the city/night Low shot was
taken at HUD clock 00:09.88 instead of 00:10.03, so it is a slightly different moment. The rises are not attributed to a cause.

Looked at (every frame, both sheets, plus full-size bogaz_night, maslak_day, galata_day):
- No floating cars or props, no black patches, no missing textures, HUD complete in all 24 frames.
- bogaz/night (High and Low): behind the trees on the right a grey back building shows flat white window rectangles and a large blank
  ochre side wall; reads as low-detail filler, not broken.
- maslak/day, sunset, night: a shop sign at the right frame edge is cut by the frame ("GI..."): camera framing, not a mesh clip.
  maslak/day: a white block sits on the left kerb at the frame edge (dressing piece, grounded).
- galata: the tram rails are dark blue flat strips on the cobbles in all three times of day (unchanged look, flagged for art review).
- city/night Low reads clearly darker than High (expected on Low, no lamp reflections on the road).

## Reference: head 3dfbed50 (kept for comparison)

Re-captured 2026-12-01 on head 3dfbed50. Source: the earlier tod_high.log and tod_low.log (COUNTS lines, 10 s after GO, HUD on). 12 shots each, errors=0.

| track/time | high draws | high prims | low draws | low prims |
|---|---|---|---|---|
| city/day | 237 | 296458 | 184 | 221329 |
| city/sunset | 241 | 295939 | 182 | 218757 |
| city/night | 251 | 297218 | 185 | 219375 |
| maslak/day | 177 | 253542 | 157 | 188760 |
| maslak/sunset | 186 | 251054 | 155 | 186250 |
| maslak/night | 190 | 254216 | 157 | 187124 |
| bogaz/day | 251 | 419037 | 212 | 303438 |
| bogaz/sunset | 267 | 418591 | 212 | 300248 |
| bogaz/night | 270 | 421865 | 216 | 303486 |
| galata/day | 275 | 420642 | 204 | 322829 |
| galata/sunset | 285 | 419197 | 202 | 320503 |
| galata/night | 290 | 423200 | 204 | 321069 |
