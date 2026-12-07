# District visual report, 2026-12-07

Frames: evidence/final_premium/districts/ (Bogaz/Ortakoy, Taksim, Galata, Maslak; High and Low; day, sunset, night)
and evidence/final_premium/lod_low/ (Taksim, Nisantasi, Dolapdere, Yildirim Low at the new LOD).

Fixed: Low preset facades past 35 m were grey impostor boxes in Taksim, Nisantasi, Dolapdere, Yildirim (LOD1 cut copied
from Yildirim). LOD1 now 110 m on Low (commit 9e81b43b); Taksim Low day before/after in lod_low/. Measured Low, 10 s
after GO (desktop counts): Taksim 165,422 tris / 202 draws worst, Nisantasi 129,449 / 140, Dolapdere 156,637 / 180,
Yildirim 158,367 / 148; cap 230,000 / 230. A lap-wide worst case was not measured.

Not done today: Ortakoy mosque/bridge geometry, Galata window depth and tram, Taksim square identity, Maslak tower
entrances, Nisantasi shopfronts, Dolapdere workshops. Taksim still uses the Yildirim building kit (no PhotoFronts set),
so it shares its look with Yildirim.
