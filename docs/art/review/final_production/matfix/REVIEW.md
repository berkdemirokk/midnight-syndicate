# Independent review of the directive #036 changes (a670f264d..60473fdeb)

Four agents that wrote none of the code, read-only, 14 December 2026, 13:50 TRT: one read the code paths, one compared the
pictures before and after, and one verifier per reviewer tried to refute every finding.

**Verdict: no release blocker (P0) and no visible regression (P1). Seven notes, all P2. Nothing was changed after it.**

| Id | Note | State |
|---|---|---|
| C1 | The lighter carbon of the Aurelion applies in races too, not only in the garage | true and intended; the race frames show a dark weave, not a pale slab |
| C2 | A car whose paint or rim was already saved keeps its stored rim colour, so the new rims reach new set-ups only | accepted; saves are not migrated today |
| C3 | The garage's paint floor skips a shader paint (the garage never uses one), and no test says that a car outside the garage has no emission | test gap, for 1.0.1 |
| C4 | The colour slider walks the car's meshes twice per event | refuted as a problem: per event, not per frame |
| V1 | The Vantaro's rims read dark grey in the garage, while its thumbnail and the studio view show a brighter silver | accepted |
| V2 | The navy Aurelion is a lighter blue in the garage than on its thumbnail | this is the purpose of the change |
| V3 | By day the Aurelion's carbon reads slightly khaki in a close-up race frame | accepted |

Checked and found in order: the paint floor cannot leak into the race, the menu showroom, the thumbnails or another car
(every car owns its paint material); paint, finish and livery changes recompute it; white, black and missing paint are
handled; old saves load; the exhaust script does what it says and is the last step of the build config; the manifest
hashes match; the phone garage has no text over the car.
