# Car slots: repair or replace (decided 2026-12-07)

One decision per catalog slot, made once so the car round does not go back to model hunting.
Paint gate (game/tests/car_paint_metrics.gd): noise p99 <= 9 deg, disagreement p99 <= 12 deg, LOD0 <= 150k tris
(owner decision 2026-12-07: was 90k; a creased Catmull-Clark paint shell needs about 50-140k paint triangles and every
collapse back under 90k left slivers at the panel borders). LOD1 <= 28k and LOD2 <= 7k are unchanged. LOD0 is drawn
within 22 m, so the player car and close rivals use it in races too: the frame-time cost is still to be measured.
The paint step is assets_src/pipeline/paint_subd.py, switched on by "paint_subd" in a vehicle config.
Baseline numbers: evidence/car_surface/baseline.json. Audit frames (untracked): evidence/screens/car_audit/.

Rule for any new model: CC0 or CC BY 4.0, not a copy of a real car (name, tags, description and look checked),
recorded in ASSET_MANIFEST.json, THIRD_PARTY_LICENSES.md and game/ui/credits_third_party.txt.
Rejected on 2026-12-07: Ferrari SF90 (CC BY-NC-SA), Aston Martin Vanquish, VAW Kaveria (BMW look),
Syzygyn (Porsche 935 analogue), Furai Eclipse (Lamborghini Essenza look), Plymouth Superbird.

Decision: every slot keeps its model and is repaired with the Kestrel Revenant method (paint shell to quads, one
creased Catmull-Clark level, collapse to budget, face-weighted normals), except bosfor_yildirim, which takes the
Tokii Abyss GT.7 (CC BY 4.0, fiendishfarlander76). "Restyle" marks a front or rear that sits too close to a real
car and gets new lamps, grille or badge in the same pass.

| Order | Slot | Class | Noise | Disagr. | Source | Decision |
|---|---|---|---|---|---|---|
| 1 | noctra_sable | street (starter) | 18.5 | 3.2 | vinish.dev Track Day Coupe | repair (parked: the retopo cage gives 10.4 with paint_subd at 172k; needs a cleaner paint cage) |
| 2 | bosfor_yildirim | hyper | 14.8 | 10.6 | Tokii Abyss GT.7 (new) | replaced 2026-12-07: noise 6.3, disagr. 0.7, LOD0 138.6k, LOD1 22.4k, LOD2 6.4k, 5-spoke wheels all round |
| 3 | kestrel_strike | super | 26.0 | 14.3 | Unity Fan Concept 025 (CC0) | repair |
| 4 | kestrel_vanta | super | 14.4 | 9.8 | vinish.dev Mid-Engine Supercar | repair |
| 5 | kestrel_gtr | gt | 21.3 | 12.1 | vinish.dev Electric Super GT | repair |
| 6 | noctra_titan | super | 20.0 | 5.6 | vinish.dev Super SUV | repair |
| 7 | noctra_meridian | gt | 14.1 | 10.5 | vinish.dev Grand Tourer | repair |
| 8 | noctra_volta | gt | 21.5 | 12.4 | vinish.dev Electric Sports Saloon | repair |
| 9 | kestrel_marten | sport | 19.4 | 11.3 | vinish.dev Rear-Engine Sports Coupe | repair + restyle (round-lamp nose) |
| 10 | kestrel_lynx | sport | 18.1 | 10.1 | MMC Works Sport Coupe | repair |
| 11 | noctra_sovereign | sport | 20.0 | 5.9 | vinish.dev Super Saloon | repair |
| 12 | noctra_regent | sport | 20.3 | 14.3 | Fishboe Gourami | repair + restyle (upright bar grille) |
| 13 | arden_bruiser | muscle | 12.9 | 7.7 | vinish.dev Street Machine | repair |
| 14 | arden_havoc | muscle | 13.6 | 8.3 | vinish.dev Muscle Coupe | repair |
| 15 | arden_shaker | muscle | 12.7 | 6.8 | vinish.dev Shaker Hood Coupe | repair |
| 16 | arden_ramjet | street | 13.7 | 8.2 | vinish.dev Ram-Air Coupe | repair |
| 17 | noctra_vela | hatch | 12.7 | 7.3 | vinish.dev Rally Hatchback | repair |
| 18 | bosfor_kivilcim | hatch | 19.8 | 10.3 | vinish.dev EV Hatchback | repair |
| 19 | bosfor_serce | hatch | 20.8 | 10.2 | vinish.dev Pocket Rocket Hatch | repair + restyle (round lamps, roof) |
| 20 | atmaca_modified | classic | 20.6 | 11.5 | vinish.dev Drift Sedan | repair |
| 21 | bosfor_moda | classic | 11.8 | 3.0 | vinish.dev Vintage Convertible | repair |
| 22 | bosfor_sahil | classic | 14.8 | 6.0 | vinish.dev Woodie Wagon | repair |
| 23 | bosfor_vali | street | 15.9 | 9.7 | MMC Works Sedan | repair |
| - | kestrel_revenant | hyper | 8.1 | 0.6 | V12 Goblin | done (6d2be2d9) |
| - | bosfor_kartal, bosfor_lale, bosfor_galata, bosfor_pera, noctra_azure, kestrel_apex | | pass | pass | | keep |

Order: the starter car first, then by price and visibility (hyper, super, gt, sport, muscle, hatch, classic).
Police and traffic cars come after the catalog. Frames go to the owner in batches of four to five cars.
