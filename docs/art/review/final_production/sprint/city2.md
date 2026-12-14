# City lane, second pass: evening light of Taksim, Yildirim and Nisantasi (14 December 2026)

Sheet: city2_before_after.jpg (Godot capture harness, RTX 5060 Ti desktop, 10 s into the race; the last two frames are fixed cameras).

- Cause of the amber side: not the sun. The street lamps burned at full night energy (14 to 36) at sunset. They now run at a tenth,
  traffic light glow at a fifth, the car beam at the 7 % of the Bosphorus sunset.
- Sun: paler gold. In Taksim and Nisantasi it stood square to the street, so both fronts lay in shade; it now comes from behind and
  rakes down one row of houses. Neutral-cool, stronger fill, softer contrast.
- Taksim: paler stone as a whole (one factor for the kit and the infill fronts), shop light and stone uplight from 40 % to 12 % of the
  night, covers and grates in worn steel, dark rails. The setts had kept the wet night recipe at sunset: now dry.
- Yildirim: the far hill is the day town in evening haze with a few lit windows, the mosque sits in the haze.
- Nisantasi: own grade row (the old one mixed orange fog in). Dolapdere shares the Yildirim numbers.
- Low preset (no sun shadows): own, darker and warmer evening numbers (EVENING_LOW); the High fill washed it to a white noon.
- Unchanged: the Bosphorus, all days, all nights (frames on the sheet; the Taksim day "before" is the older art frame).

Cost: no new light, draw, pass, texture or shader code; only numbers set at build time.
Pins moved: Taksim sunset beam, from "no row" to 0.07 (same strictness). New test: test_street_sunsets.
Still weak: street canyons show little golden sky, so they read as early evening beside the Bosphorus; the red shop front in Yildirim stays
strong; left-hand Nisantasi fronts are still a little brown; Galata and Maslak sunsets were not touched. No iPhone test.
