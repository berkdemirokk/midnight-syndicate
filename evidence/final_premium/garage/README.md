# Garage today, 2026-12-07 (garage_premium, before any garage change)

Real capture, RTX 5060 Ti, desktop profile, lighting_valid true. Rows: overview / front, rear 3/4 / side, other car /
iPhone landscape (2796x1290). Lead review (P1, not touched today):
- The car is lit and reflective, but the room is dark brown and the floor ring busy; it reads as a dark UI over a car,
  not a bright showroom.
- The right paint panel covers the car's tail in the front and side views and on the iPhone layout; the left stats
  column crowds the nose (the mission bar: panels must not cover important parts of the car).
- Rear 3/4 framing is good; the other-car frame crops the car's nose under the stats.

## Framing fix (same day)

Cause: picking a car kicked the turntable to 2.2 rad/s; it eased back to the idle spin about 84 deg off, so the measured
fit (made at turntable angle 0) no longer matched the car: the "front" view showed a flank and the tail ran under the
paint panel. Now the stand is turned back 2.2 rad on a pick and tweens to 0 in 1.1 s, landing square.
After: garage_framing_after_sheet.jpg (same six frames). Front, side, rear 3/4, other car and iPhone: the car sits
between the stats column and the paint panel (side view tight, about 8 px each end). Open: the idle spin (0.12 rad/s
after 4 s) still turns the car slowly away from the fitted angle.
