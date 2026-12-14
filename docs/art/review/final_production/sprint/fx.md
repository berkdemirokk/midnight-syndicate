# Lane fx: nitro, tail lamps, paint, contact (2026-12-14)

Sheet: fx_before_after.jpg (the two upper "after" pairs and the Taksim one are High preset, RTX 5060 Ti).

- Nitro: two nested-cone spikes became two soft blue-white jets (shaders/nitro_flame.gdshader): camera-facing strip, a
  shared half-float profile that is zero on its border, faint shock diamonds, flicker on TIME, orange root at ignition.
- Nitro light: pale and cool, weaker, and it leaves the car's own layers out. On Low the body shares the world's
  layer, so there the light is off and the road pool does the job.
- Tail lamps: REAR_REST 2.8 -> 0.75, REAR_BRAKE 6.0 -> 1.9, deep red. The tonemap turned the old levels orange or white.
  The halo is a point with a faint tail, about four times stronger while braking.
- Tenryu R, Cassira and Marlowe: the reverse lamps used the head lamp material and burned white in every race. They
  are a dark red lens now (CarMaterials._reverse_lamps_out).
- Paint specks: cause was the rain drop layer at one to two pixels per drop. Drops now fade out below about 7 pixels.
- Paint: the two lights that ride on the race camera no longer burn a white dot into the roof.
- Contact shadow: darker and wider at the sill, so it shows behind the bumper. Body pitch and roll up by about a fifth.

Cost: flames 2 draws per burning car (4 before), one shared material, no writes per frame after ignition. Lamp halos stay
one draw. Tenryu R, Cassira and Marlowe have one more lamp surface. Taksim night frame 259 draws (263 before), Yildirim
sunset 287 (285); the cars in view differ a little, so read both as "no change".

Pins changed on purpose: rear lamp rest range, brake ceiling (6.0 -> 2.0), flame mesh count (4 -> 2), flame profile test
in place of the cone test, nitro road light pale and cool instead of warm. New: light mask test, reverse lamp test.

Still weak: the sky mirror turns red paint pink on roof and deck by day; glass and carbon roofs keep the white camera
dot (standard material); on a wet night road the moon makes a pink spot on a red deck. Desktop frames only, no phone run.
Taksim and Tenryu R "after" frames were shot with the rest level at 0.65.
