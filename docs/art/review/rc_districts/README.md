# rc_districts 2026-12-12 (Low, RTX 5060 Ti desktop, phone_profile false)

Galata night (deep navy sky) and Dolapdere day (lighter fog): `galata_dolapdere_before_after.jpg`, before left, after right.
Low draws / prims (tod_tracks COUNTS): galata night 174/156,314 -> 173/153,314, galata day 170/156,048 -> 168/155,300,
dolapdere night 200/197,825 -> 200/197,815, dolapdere day 195/184,941 -> 197/194,957.

Taksim tram already in HEAD: `taksim_tram_low_night.jpg` (taksim_gate, Low night, tram_face top, tram_34 bottom):
tram_face 186 draws / 127,053 prims, tram_34 138 / 114,056, tram_rear 140 / 115,769 (sidecars in raw/before).
Baseline Low night (tod_tracks): yildirim 235/205,448 (over the 230 budget), taksim 184/232,378 (over 230k), maslak 132/150,193.

Yildirim Low (yildirim_before_after.jpg, top night, bottom day, before left, after right; sidecar perf):
night 235 draws / 205,448 prims -> 219 / 204,668; day 232 / 209,015 -> 216 / 208,317. Change: second_row_cell_m 300 -> 700
(far impostor MultiMeshes per 700 m cell: 36 fewer draws in the SecondRow group). Look unchanged. High untouched in draw terms
(same cell size applies, fewer MultiMeshes). Tried and dropped (no draw gain): larger EMIT_CELL_M, shorter sign/tree/people/prop ranges, fewer parked cars.

Dolapdere (dolapdere_sky_after.jpg, day top, night bottom; the 12-12 before frames are in galata_dolapdere_before_after.jpg right column of the sky row, purple smog): day sky now clear blue
(zenith 0.08/0.30/0.70, horizon 0.55/0.70/0.86, fog 0.6/0.72/0.86, density 0.22). Low sidecar: night 223 / 200,373, day 216 / 190,030.
Added bld_dd_f5 flat parapet (hides the sawtooth roof); not separately verified in a frame. The jagged top edge of the right shed in the night frame is wall texture noise, not fixed.

Maslak night Low (maslak_night_before_after.jpg, before left, after right): emissive only. Glass tower material night params: crown 0.3 -> 0.5,
roof LEDs 2.2 -> 3.4, beacons 7 -> 11; far skyline ring windows 0.3 -> 0.7, crowns 1.1. Sidecar 130 draws / 150,193 prims before and after (no geometry added).
The lit top of the far centre tower is now visible; the camera is low in a deep street, so most tops stay out of frame.

Dolapdere parapet check (dolapdere_parapet_check.jpg, Low day, new dolapdere_gate views f5_parapet_a/b/c): the flat sheds along the right and left of the start straight
show clean flat roofs with a cornice band (left frame right-hand low shed, right frame DEREBOYU BAKKAL shed), no sawtooth steps. The cornice on the DEREBOYU shed is the f1 parapet;
I could not tell in these frames which flat roofs are f1 and which are the new f5 ones, so the f5 parapet specifically is likely but not proven.
