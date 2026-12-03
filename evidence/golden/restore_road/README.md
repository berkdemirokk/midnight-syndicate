# Restore lane: daytime road wash-out and asphalt repetition (fx/restore-road)

Machine: Windows 11, NVIDIA GeForce RTX 5060 Ti 8 GB, Vulkan, Godot 4.7.2, Mobile renderer. Desktop frames, not iPhone.
Same command and scenario as evidence/golden/README.md: `tod_tracks --tracks=bogaz,maslak,city --tods=day|night`,
`--preset=high|low`, 1920x1080, noctra_sable candy red, 5 rivals, autopilot 0.97, chase camera B, shot 10.0 s after GO.

`triptych_<track>_<hour>_<preset>.jpg`: historical 5beffe7b | current fx/pr14-gpu (815b4b2f golden frames; ae5b60a1
only adds CI and a bot probe) | this branch. `road_crop_*`: the lower half of the same three frames at full size, stacked.

## What was lost and why
* 47eddecb (2026-12-03) raised the dry day road specular 0.3 -> 0.75: the dry asphalt mirrored the blue sky and read pale
  blue-grey. Its ROAD_TONE day rows 0.75 (Low raised again by 3bdd7e69 after a lavapipe A/B) kept the road light, and
  the crack removal of the same commit left a flat, low-contrast scan.
* 1e0792a9 laid the 3 m scan at 3 m instead of 4 m: a finer grain that repeats sooner.

## Restored
* day road_specular 0.3 (5beffe7b), ROAD_TONE day 0.5 (Bogaz 0.55, Taksim 0.45, Dolapdere/Yildirim Low 0.55),
  asphalt tile 4 m (5beffe7b);
* wet_asphalt: scan_contrast (day 1.6, night 1.0) so the cleaned scan has grain again, and an anti-tiling second read of
  albedo and roughness (turned 37 degrees, blended in 6.5 m world patches). Night frames unchanged apart from the tiling.
* The crack-free scan stays (owner request 2026-12-03, test_asphalt_scan).

Budgets (same frames): High Bogaz 439 466 -> 439 851 primitives, 313 -> 314 draws; Low Bogaz 219 138 / 224 both.
