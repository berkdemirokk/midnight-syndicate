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
