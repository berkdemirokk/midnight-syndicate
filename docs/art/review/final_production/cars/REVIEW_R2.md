# Independent review of round 2 (flagship car look, garage)

Verdict: accept_with_fixes. Not reproduced on the GPU (no new capture by the reviewer); judged from the committed r2 sheets and a code diff.

Checked and true
- Diff 1380719f1..HEAD touches only owned files. No test assertion removed or loosened; one test added (white paint metallic). No new asset, no new texture sample in shaders (shader files untouched).
- Tests: 87 tests, 0 failed, rc 0, on this PC's profile and again from an empty APPDATA profile (garage, car_material, car_paint, wheel, lod, showroom, contact_shadow families). The author's single failure (test_garage_boards 'BOKS 2') did not reproduce here.
- Red prop gone at all four sizes in the rear 3/4 sheet. Aurelion, Kagero and Vantaro keep one colour across views (front silver flood is gone). Lumessa is clean white again. PAINT_CLEAR back to 0.35 (the proven value).

Not met
- Item 1: the garage is now very dark. Aurelion reads near black in HUD frames, flank gradient and highlight line barely visible. Lumessa is flat white with no shoulder line or flank gradient. Kagero and Vantaro are the only two with a visible highlight and fall.
- Item 7: Aurelion intake is still a black void and headlamps have no lens depth (author says so).
- Item 8 not started. Race look not re-captured by the reviewer.
- Cost: ShellLiner adds one extra draw per paint/trim LOD0 mesh in the garage; not measured on a phone.

Toy-like: Lumessa (body shape: bulb nose, capsule lamps, plus flat shading). Aurelion is a lighting problem (too dark), not shape.
