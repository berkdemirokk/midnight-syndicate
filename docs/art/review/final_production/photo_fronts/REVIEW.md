# Independent review: final/photofronts (1306efe30)

Verdict: accept_with_fixes. The compaction change is correct and safe. The core claim (warning root cause) is unproven.

- Warning text never reproduced (my fresh headless run of 11 related test files: 58 tests, 0 failed, 0 WARNING/ERROR lines). The singular-matrix cause is a hypothesis.
- test_hidden_instances_are_not_drawn_singular (since renamed test_hidden_instances_are_compacted_out_of_the_draw) fails on old code only because `_hidden_instances` does not exist; the determinant check cannot fail headless (MultiMesh reads back identity). Wall-unit path (line 357) is 0 hidden headless, so untested.
- Compaction algorithm checked with 20000 random cases (n<=12): visible set always equals the non-dropped set.
- city_builder far-LOD batches (LOD2_Batches) are different MultiMeshes; no conflict with visible_instance_count here.
- Before/after pixel diff is noise-dominated (mean 8-14, max 255); looked at the sheet: no visible change, but it is not proof of equality.
- No test assertion weakened (one test added); no suppression, no cap or timeout change, no assets.
- Untracked evidence/screens/tod_tracks/bogaz_night_t0.2.json is runner output, not committed.
