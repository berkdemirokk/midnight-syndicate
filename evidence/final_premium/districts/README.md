# District frames, 2026-12-07 (High top row, Low bottom row; day, sunset, night left to right)

Source: `tod_tracks --tracks=bogaz,taksim,galata,maslak --preset=high|low`, RTX 5060 Ti, desktop profile, 1920x1061,
lighting_valid true on all 24 (sidecars next to the sheets). Source commit 72cc4153 (wet road 939d4cfc, underglow 35f0d862).
Full PNGs are not in git (frames policy); the contact sheets are scaled to 640x354 per frame.

Budgets (desktop measurements, not iPhone): Bogaz night Low 212,696 primitives / 203 draws (cap 230,000 / 230: 7.5 %
triangle headroom, below the 10 % target); Bogaz night High 415,940 / 367 (cap 450,000 / 500).

Look review (lead): Galata Low keeps its facades. Taksim Low day/sunset shows grey untextured facade boxes (Low reads
flat; open P0). Bogaz Low sunset is washed. Maslak High night: orange/violet reflection dominates the road.
