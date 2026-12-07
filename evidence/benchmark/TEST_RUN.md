# Verification run of full_race_benchmark

Run on 2026-12-04 with `py -3.10 evidence/benchmark/run_benchmark.py phone` (phone profile, Low, 2556x1179, 30 fps,
`--with-audio`, engine movie writer). Machine: Windows 11 dev PC, NVIDIA GeForce RTX 5060 Ti 8 GB, Godot 4.7.2, Mobile
renderer. Not a phone: these are not iPhone numbers.

- Result: exit 0, `errors=0`; every required mark is in the log (`bench_index.py` exit 0); 3177 frames = 105.9 s of
  video at 2556x1179 (MJPEG) with 48 kHz stereo PCM audio. The run took 300 s of wall time.
- Hero car `noctra_sable` (shown as Shinryu Tenko R) is selected in the garage; the race is `ortakoy_night`: Bosphorus
  coast road, night, 1 lap, 3 rivals; the player (autopilot) wins in 54.2 s.
- Scripted by input: one handbrake drift at `s=778 m` (`curvature 0.0069`, 147 km/h entry, score 106) and one nitro burn
  (3.2 s) after it. The autopilot's own nitro bursts at the launch are the `nitro_auto_*` marks.
- Index table: `test_run_phone_low.index.md`. The mark times are the same on the desktop
  run (a 1280x720 / High check run gave identical frame numbers), the flow is deterministic at `--fixed-fps 30`.
- Frames cut from the recording: `test_run_phone_low_nitro_f1340.png` (phone HUD, touch pads, nitro) and
  `test_run_phone_low_results_f3000.png` (results screen). Results PNG and sidecar written by the harness:
  `evidence/screens/full_race_benchmark/results.png|json` (`render.phone_profile: true`, `lighting_valid: true`).

Things to know before the final recordings:

- The player crosses the line at 1:21.5; the results screen comes 15 s later (`finish`), because the race waits for
  the rivals up to `RaceManager.finish_wait_s` = 15 s and the autopilot keeps driving. That is how the game behaves; it
  is the "dead time after the line" the finish target talks about, not a scenario delay.
- The first-race tutorial cards are off by default (`--hints` keeps them).
- The movie size comes from the project viewport, not the window: use `run_benchmark.py` (it handles `override.cfg`) or
  see the README.

