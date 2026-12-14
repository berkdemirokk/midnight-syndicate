# photo_fronts.gd:357 zero-scale MultiMesh instance

## What the code did
`_hide_wall_units` (line 357) and `_replace_back_row` (line 338) hid a MultiMesh instance by writing
`Transform3D(Basis.from_scale(Vector3.ZERO), at)`. That is a singular basis (determinant 0). Any engine path that
inverts or normal-transforms a drawn instance matrix (cull bounds, normal matrix) may hit a "det == 0" style check on it.
The 17 back-row impostors of Bogaz (layout order, `nth`) and the kit AC units / box signs on relief frontages were hidden this way.

## What was and was not reproduced
The warning text was NOT reproduced. Every run that was tried, all without a warning naming photo_fronts.gd:
1. Headless test run of test_photo_fronts (rows built, 23 s) and the related test files (reviewer: 11 files, 58 tests, 0 WARNING/ERROR lines).
2. Three windowed tod_tracks captures, bogaz:night, Vulkan Mobile renderer, RTX 5060 Ti. Only the unrelated exit-time "7 RIDs of type Texture were leaked" appeared.
3. The CI logs of commit de0cae95 (GitHub career-bot run 49121335560): no such line either.

The singular-transform cause is SUSPECTED, not proven: the directive points at line 357, a zero-scale
`set_instance_transform`, and a singular matrix is a plausible source of a "det == 0" style check in cull bounds or
the normal matrix. Whatever produced the warning, this change removes every singular transform written by
photo_fronts.gd, so the suspected path is closed either way. Zero occurrences before and after is not proof by itself.
Note: headless MultiMeshes (dummy renderer) keep only counts, `get_instance_transform` reads back identity, so the
wall-unit hides (read-back based) are 0 in a headless run; the 17 back-row hides are index based and do show.

## Fix
`_hide_instances`: each hidden instance is swapped with the last visible slot (transform, colour, custom data) and
`visible_instance_count` is lowered. No singular matrix is ever written, the engine computes the AABB over visible
instances only, so culling stays tight. Back-row hides are collected per batch and compacted after all rows are placed
(their `nth` is a layout-order index that a swap would shift).

## Sweep
`from_scale(Vector3.ZERO)`, `scaled(Vector3.ZERO)`, `scale = Vector3.ZERO` in game/ (non-test): only the two sites above.
The taksim_dressing.gd:690 hit is `Vector3.ZERO` as an origin, not a zero scale.

## Round 2 (tests)
- `_hide_instances` now starts from the current visible count (a second pass on the same batch cannot miscount) and
  reports and skips slots outside the visible prefix. The swap plan is the pure static `_compaction_moves`.
- game/tests/test_photo_fronts_compaction.gd: nothing / one / several (incl. tail, duplicates) / all dropped and a second
  pass. visible_instance_count is checked on a real hand-built MultiMesh through `_hide_instances`; the buffers cannot be
  read back headless, so transform, colour and custom data are checked by applying the helper's own move plan to plain
  arrays with known per-instance values. The `set_instance_*` calls inside the helper are not exercised by a read-back.
- Source guard in the same file: no .gd under game/world/street_fronts/ writes `from_scale(Vector3.ZERO)`,
  `scaled(Vector3.ZERO)` or `scale = Vector3.ZERO` (also the literal `Vector3(0, 0, 0)`). Proven by a scratch line
  re-adding the old write: test failed ("photo_fronts.gd:678 writes a zero scale"); line removed, not committed.
- The round 1 test is renamed test_hidden_instances_are_compacted_out_of_the_draw (assertions unchanged); its
  determinant check is weak headless, the new file carries the exact checks.

## Evidence
- test_old_code.log, test_new_code.log (round 1, before the rename): old file fails "PhotoFronts keeps no count of the
  instances it takes out of the draw"; new file 9/9 pass, 17 hidden instances, 17173 drawn instances, none singular.
  The test name inside them is the pre-rename one.
- before_after_diff.jpg: bogaz night, 0.2 s after GO; old | new | diff x8. New-vs-new noise floor mean abs diff 14.1,
  old-vs-new 8.3 / 14.1 (max 255 from rain and asphalt sparkle): no visible change; noise dominated, not proof of equality.
