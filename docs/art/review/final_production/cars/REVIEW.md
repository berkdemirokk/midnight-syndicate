# Independent review of final/carlook (1380719f1)

Verdict: accept_with_fixes. Safe to merge, but the P0 goal (remove the toy look) is NOT met.

- Tests: 95 run, 0 failed (author list plus all test_garage_* framing tests, test_car_paint_surface, test_paint_finish). No test edited, no assertion weakened.
- Cost: car_paint.gdshader adds one multiply, no sample/pass/loop. Garage strips are two extra softbox meshes on the probe-only layer (2 draws in the garage, none per car).
- Garage sheet (Aurelion, 4 views) before vs after: visually near-identical. Flank strips not visible, splitter still mid grey, intake void and headlamps unchanged.
- Race sheet (Lumessa, car34): marginal. Bonnet still blown white, no shut lines, no lamp depth.
- Targets 4, 5 (beyond a specular bump), 6, 7 (race) not done. Garage paint never uses layer_paint, so flop does not reach the garage.
- NOTES.md says white Lumessa; race render is red, and flagship sheets are 3 passes of 8 planned.
- pearl_white() also darkens light silver (v > 0.74, s <= 0.12): side effect on silver cars, not shown on a regression sheet.
