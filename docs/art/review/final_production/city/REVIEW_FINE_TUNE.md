# Independent review: Bogaz / Ortakoy fine tune (b452bc175..3cf714934)

Verdict: accept. No blockers. Reviewed from the committed sheets and the diff; no GPU run.

## Checks
1. Ownership: the diff 4c84c4fa4..HEAD touches only owned files (car_visual.gd only in _update_lamp_glow, one line). No existing test edited; the new test_bogaz_look_pins.gd only adds pins and is found by the runner's scan.
2. Tests rerun: 11 files (bogaz, time_of_day, landmarks, far_scenery, pins) = 47 tests, 0 failed, exit 0.
3. Cost: shader math only (a few ALU ops per pixel, no loop, no new texture, no new light, no new pass). Lamp quad is smaller (0.42 -> 0.34 m).

## Per fix
- Sunset fill: slightly_better. The shaded mosque wall now shows courses, arches and cornices and the frame is not flat (sunlit side still warmer). Still a grey wall under a blue sky in the hero view; the oxblood shore house stays dark in shade. The author says so.
- Lamp glare: clearly_better. Small core inside the lamp unit at sunset and night, unit shape readable. Tail lamps and rival lamps in the gameplay frame still read as lamps.
- Night asphalt: slightly_better. Dry grain visible in the close frames (hero, mosque, low camera), no mirror back. No visible change in the street frame; gameplay gain is small and masked by motion blur.

## Findings (all minor)
- The regression sheet and the low-camera row use look-pass frames as the "before", with different car and camera positions (Bogaz sunset and night differ in framing). The comparison is indicative only, not same-frame.
- Taksim night: not darker, no visible change except the lamps; fine. Only one Taksim frame (rivals from behind) was checked; the lamp change is global.
- Night frames come from code one sunset-only expression older than HEAD. No night capture of the final HEAD.
- Grain in motion not checked (shimmer risk at speed).
- Needs outside change stands: street_fronts.gd WARM for the amber row; post_fx.gd for split tone on Low.
