# Taksim near guard: no mirror bars in front of low cameras (2026-12-08)

Left column: b4ea7036 (round 1b). Right: wet_asphalt `near_guard_m` = 16 on the Taksim setts (taksim_street.gd).
Rows: tram side (640:3.5:1.6:-1.5:12:1.8), cafe (660:3.5:1.6:-9:6:2.2), bookshop (668:-3:1.6:9:11:2.2), chase at=1.
High night, RTX 5060 Ti desktop, lighting_valid true. Chase at=1: 394,159 prims / 380 draws.

Cause: the bold and short mirror streaks have a fixed length on screen, so a lit shop front a few metres from a camera
at 1.2-1.6 m (the chase camera is at the same height, 1.18 m over the car) mirrored as bars from the kerb to the frame
bottom. Height alone could not separate the views, so the guard fades the streaks and tightens the mirror cap by
distance from the camera, reaching further when the eye is lower (crash and replay cameras).
