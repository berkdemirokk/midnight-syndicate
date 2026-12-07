# Physics report: gear readout and race start, 2026-12-07

Both reviewers of QUALITY_SCORECARD.md flagged "gear 1 at 89 km/h" (yildirim_night_low) and "the player is 4th-5th at
10 s". Checked with a traced capture: `--capture=tod_tracks --preset=low --only=yildirim:night --trace`
(RTX 5060 Ti desktop; one line per sim second with every car's speed and gear).

## Gear readout: correct, no bug
- noctra_sable (the capture's player car) is the only car with a real gearbox (`gear_ratios` 3.3 ... 0.934, final drive
  3.2457, rear wheel 0.355 m, redline 7500, upshift at 0.97).
- Gear 1 tops out at 7500 rpm = 26.0 m/s = 93.7 km/h; it upshifts at 90.9 km/h. 89 km/h in gear 1 is the frame just
  before the 1-2 shift.
- Every other car uses the speed-band gear display (top_speed / gear_count), so at the same speed it shows a higher gear
  (trace, sim 3 s: rival 80 km/h g2, player 80 km/h g1).

## Speed at 10 s: a corner, not a fault
- Trace sim 5 s: all six cars 94-101 km/h. Sim 6-8 s: all six drop to 25-50 km/h (corner at lap progress about 0.06).
  Sim 10 s: the player is back at 76 km/h, accelerating in gear 1.

## Start position: by design
- `RaceConfig.player_grid_slot = -2`: the player starts mid-grid (4th of 6). The tod_tracks captures are driven by the
  autopilot (`race_scene.gd` player_ai, grid hold 30 m), so 4th-5th at 10 s is the start slot, not a player's result.
- Nothing changed: rival speed, thresholds and the grid were not touched (mission rules).

Open, not measured here: a human-driven start. The career bot (85/85 events, earlier report) is the only evidence of
winnable races.
