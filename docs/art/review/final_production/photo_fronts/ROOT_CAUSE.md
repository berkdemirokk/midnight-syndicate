# photo_fronts.gd:357 zero-scale MultiMesh instance

## What the code did
`_hide_wall_units` (line 357) and `_replace_back_row` (line 338) hid a MultiMesh instance by writing
`Transform3D(Basis.from_scale(Vector3.ZERO), at)`. That is a singular basis (determinant 0). Any engine path that
inverts or normal-transforms a drawn instance matrix (cull bounds, normal matrix) hits a "det == 0" style check on it.
The 17 back-row impostors of Bogaz (layout order, `nth`) and the kit AC units / box signs on relief frontages were hidden this way.

## What I could and could not reproduce
The exact warning text was NOT captured. Neither a headless run of test_photo_fronts (rows built, 23 s) nor windowed
captures on the Vulkan Mobile renderer (RTX 5060 Ti, tod_tracks bogaz:night, 3 runs) printed any WARNING/ERROR that
names photo_fronts.gd; the only warning is the unrelated exit-time "7 RIDs of type Texture were leaked". The GitHub
career-bot log of run 49121335560 also has no such line. So the singular-matrix mechanism is the suspected cause
(the directive says line 357 is a zero-scale `set_instance_transform`), not a verified one. Zero occurrences before and
after is therefore not proof by itself; the regression test is what pins the behaviour.
Note: a headless MultiMesh reads back identity, so wall-unit hides (read-back based) are 0 in headless; the 17 back-row
hides are index based and do show.

## Fix
`_hide_instances`: each hidden instance is swapped with the last visible slot (transform, colour, custom data) and
`visible_instance_count` is lowered. No singular matrix is ever written, the engine computes the AABB over visible
instances only, so culling stays tight. Back-row hides are collected per batch and compacted after all rows are placed
(their `nth` is a layout-order index that a swap would shift).

## Sweep
`from_scale(Vector3.ZERO)`, `scaled(Vector3.ZERO)`, `scale = Vector3.ZERO` in game/ (non-test): only the two sites above.
The taksim_dressing.gd:690 hit is `Vector3.ZERO` as an origin, not a zero scale.

## Evidence
- test_old_code.log: new test fails against the old file ("PhotoFronts keeps no count of the instances it takes out of the draw").
- test_new_code.log: 9/9 pass, 17 hidden instances, 17173 drawn instances, none singular.
- before_after_diff.jpg: bogaz night, 0.2 s after GO; old | new | diff x8. New-vs-new noise floor mean abs diff 14.1,
  old-vs-new 8.3 / 14.1 (max 255 from rain and asphalt sparkle): no visible change.
