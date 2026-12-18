# Kagero, the starter car: new body (14 December 2026)

Sheet: `car_before_after.jpg`. BEFORE is the build of 3d73a46b1, AFTER is this branch. All frames come from the capture harness.
The race frames were shot one step before the last build; that step only shortened the wheel-well liners.

What the player sees
- A wide coupe after the Kagero design sheet: two C-shaped red lamps in a black band, the plate in its own frame, a black
  diffuser with upright fins, one metal-rimmed trapezoid exhaust, a lower black wing on two solid posts and a black roof.
- The rear tyres now stand below the body instead of hiding behind a closed tub.
- In the garage: see-through glass with seats inside, navy paint, carbon side vent, black rubber, red calipers.

How it is built
- Hull: "Generic Sport Coupe Car" by MMC Works (CC BY 4.0, already in the repository), reshaped by
  `assets_src/vehicles/hero_bodies/kagero/build_kagero_coupe.py`; wheels are the Kagero's own. No download.
- Rebuild: `py -3.10 assets_src/pipeline/rebuild_vehicles.py noctra_sable`. The old parametric body stays in the repository.
- Credits name MMC Works for this car in the game text, ASSET_MANIFEST.json and THIRD_PARTY_LICENSES.md.

Cost (before, after)
- LOD0 122,911 / 112,296 triangles with wheels, 23 / 23 surfaces, 13 / 12 materials. LOD1 22,531 / 24,582 triangles,
  14 / 15 surfaces. LOD2 7,744 / 6,284 triangles, 8 / 9 surfaces (the wing is its own part there).
- Day race frame on the PC: 233 / 234 draws, 259k / 257k primitives. No new light, pass or shader. Not measured on a phone.
- The car fills 36.3 % of the frame height at 121 km/h, the same as before. Physics files are untouched.

Still weak
- By day the rear tyres are black on their own black shadow: they separate on light road, not on dark road.
- The dark rims stay close to the tyre in tone (rim colour and tyre shade are shared code, not changed here).
- Red paint turns pink on the boot lid by day (shared paint shader, as before).
