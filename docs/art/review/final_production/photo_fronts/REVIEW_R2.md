# Independent review, round 2 (commit c27cf5ed3)

Verdict: accept. One disclosed limit remains (see below).

## Checked
- Diff 222f39a72..HEAD touches only owned files (photo_fronts.gd, two test files, docs). No new asset, no raised cap,
  no suppressed warning. The one changed round 1 test is a rename only; its assertions are unchanged.
- Tests: 12 files referencing street_fronts/photo_fronts (bogaz_back_row_fronts, day_road_interior, istanbul_district_identity,
  istanbul_dolapdere, istanbul_galata, photo_fronts, photo_fronts_compaction, photo_rows_look, sign_textures, street_fronts,
  street_props, wave12_architecture): 64 tests, 0 failed, rc=0, 0 WARNING/ERROR lines.
- Sweep: no non-test .gd in game/ writes a zero scale.
- Code: swap plan is correct (the tail slot is never a dropped slot nor an earlier receiver). Cost: one sort over a few
  dozen indices at build time, no per-frame work; a shorter visible count draws less.

## Mutation proof (scratch edits, all restored, tree clean)
| Scratch edit | Result |
|---|---|
| from_scale(Vector3.ZERO) line added to photo_fronts.gd | source guard fails (only test failing) |
| swap skipped in _compaction_moves | one_dropped, several_dropped, second_pass fail |
| visible_instance_count not lowered | 5 fail incl. round 1 test and all_dropped |
| helper assumes -1 on entry again | second_pass fails |
| set_instance_transform copy removed from _hide_instances | NOT caught (6/6 pass) |

## Remaining limit
The set_instance_* calls inside _hide_instances are not covered: headless MultiMesh cannot read them back. They are
reviewed by reading only (move.x receives from move.y, same as the tested plan). A windowed read-back is the only fix.

## Write-up
ROOT_CAUSE.md says plainly the warning was not reproduced, lists the three kinds of run tried, and calls the
singular-transform cause suspected, not proven. Tracked in docs/.../photo_fronts: REVIEW.md, ROOT_CAUSE.md,
before_after_diff.jpg, test_old_code.log, test_new_code.log (each under 4 KB). No dangling references.
Minor: ROOT_CAUSE.md says the guard failure message was at photo_fronts.gd:678; harmless.
