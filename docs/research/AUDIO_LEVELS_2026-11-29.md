# Audio level check, 2026-11-29

Objective measurement only: nobody has listened to the game's audio yet, and this does not replace a listening test.
Tool: `py -3.10 tools/audio_levels.py [--md out.md]` (numpy + stdlib wave). Pass rules: no clipped samples
(|x| >= 0.999), DC offset at most 1 % of full scale, loop seam jump at most 20x the median sample step.

## Findings

- 73 WAV files measured. None clip. The synthesised SFX and UI sounds peak at -1.0 dBFS (normalised by
  tools/audio_synth.py); music peaks at -1.9 dBFS; the layered engine banks peak between -20 and -5 dBFS and are mixed
  up in car_audio.gd.
- Two used loops had DC offset: `sfx/engine_mid_loop.wav` 4.68 % and `sfx/engine_high_loop.wav` 1.62 %
  (both played by car_audio.gd; engine_mid is the opponents' engine). DC wastes headroom and can thump when a player
  starts or stops. Fixed by subtracting the mean and renormalising to -1 dBFS peak; the manifest sha256/bytes were
  updated. After the fix all 73 files pass.
- Loop seams: all 10 manifest loops join without a click (largest seam jump 5.3x the median step, tyre_squeal_loop).
- `cc0/police_siren_wail.ogg` was decoded with Godot's own Vorbis decoder (`AudioStreamPlayback.mix_audio`, nothing
  installed; owner choice 2026-11-29) at 44.1 kHz: 1.50 s, peak -1.13 dBFS, RMS -10.11 dBFS, DC 0.030 %, 0 clipped
  samples, end-to-start jump 12.0x the median step (under the 20x click limit). Passes. The script is a one-off
  scratch probe, not part of tools/audio_levels.py.
- Bus layout (game/default_bus_layout.tres): MusicDuck compressor on Music sidechained to SFX, master limiter at -1 dB.
  Note: running `godot --import` re-saves this file and drops `ratio = 4.0`; do not commit that change.

## Table (after the fix)

| file | s | peak dBFS | RMS dBFS | DC % | clipped | lead s | trail s | loop seam | ok |
|---|---|---|---|---|---|---|---|---|---|
| engine/hy_b1_off.wav | 1.0 | -13.91 | -25.76 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b1_on.wav | 1.0 | -10.98 | -20.89 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b2_off.wav | 1.0 | -12.19 | -24.47 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b2_on.wav | 1.0 | -9.32 | -19.27 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b3_off.wav | 1.0 | -10.8 | -22.06 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b3_on.wav | 1.0 | -8.96 | -17.9 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b4_off.wav | 1.0 | -9.57 | -21.25 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b4_on.wav | 1.0 | -8.19 | -17.58 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b5_off.wav | 1.0 | -7.84 | -20.23 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b5_on.wav | 1.0 | -7.3 | -17.02 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b6_off.wav | 1.0 | -6.56 | -17.97 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/hy_b6_on.wav | 1.0 | -5.25 | -15.92 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b1_off.wav | 1.0 | -20.47 | -31.12 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b1_on.wav | 1.0 | -15.93 | -25.57 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b2_off.wav | 1.0 | -16.97 | -27.79 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b2_on.wav | 1.0 | -14.5 | -23.6 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b3_off.wav | 1.0 | -16.15 | -27.57 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b3_on.wav | 1.0 | -12.65 | -21.82 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b4_off.wav | 1.0 | -15.37 | -26.17 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b4_on.wav | 1.0 | -12.06 | -20.14 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b5_off.wav | 1.0 | -13.45 | -24.38 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b5_on.wav | 1.0 | -9.74 | -18.19 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b6_off.wav | 1.0 | -11.66 | -23.1 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/i4_b6_on.wav | 1.0 | -11.16 | -18.64 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b1_off.wav | 1.0 | -17.09 | -28.56 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b1_on.wav | 1.0 | -14.81 | -24.37 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b2_off.wav | 1.0 | -14.88 | -26.38 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b2_on.wav | 1.0 | -14.03 | -22.59 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b3_off.wav | 1.0 | -13.96 | -24.62 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b3_on.wav | 1.0 | -12.83 | -20.36 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b4_off.wav | 1.0 | -13.55 | -25.09 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b4_on.wav | 1.0 | -11.62 | -20.55 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b5_off.wav | 1.0 | -12.67 | -23.97 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b5_on.wav | 1.0 | -10.92 | -20.69 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b6_off.wav | 1.0 | -10.9 | -22.74 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v6_b6_on.wav | 1.0 | -9.98 | -20.17 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b1_off.wav | 1.0 | -19.3 | -29.31 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b1_on.wav | 1.0 | -14.49 | -22.1 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b2_off.wav | 1.0 | -17.13 | -26.9 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b2_on.wav | 1.0 | -13.65 | -21.34 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b3_off.wav | 1.0 | -16.32 | -26.79 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b3_on.wav | 1.0 | -13.19 | -21.7 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b4_off.wav | 1.0 | -15.01 | -24.9 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b4_on.wav | 1.0 | -12.25 | -20.87 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b5_off.wav | 1.0 | -14.04 | -25.15 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b5_on.wav | 1.0 | -11.49 | -19.88 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b6_off.wav | 1.0 | -12.98 | -24.11 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| engine/v8_b6_on.wav | 1.0 | -11.93 | -20.56 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| music/music_menu_loop.wav | 42.67 | -1.94 | -11.62 | 0.023 | 0 | 0.0 | 0.0 | 0.4 | yes |
| music/music_race_loop.wav (removed 2026-11-29, replaced by CC0 OGG tracks) | 60.0 | -1.94 | -9.87 | 0.038 | 0 | 0.0 | 0.0 | 1.5 | yes |
| sfx/backfire_1.wav | 0.3 | -1.01 | -15.43 | 0.204 | 0 | 0.0 | 0.002 |  | yes |
| sfx/backfire_2.wav | 0.35 | -1.01 | -17.15 | 0.181 | 0 | 0.0 | 0.004 |  | yes |
| sfx/backfire_3.wav | 0.4 | -1.01 | -17.11 | 0.164 | 0 | 0.0 | 0.008 |  | yes |
| sfx/blowoff.wav | 0.9 | -1.01 | -19.77 | 0.001 | 0 | 0.0 | 0.003 |  | yes |
| sfx/engine_high_loop.wav | 1.0 | -1.0 | -11.99 | 0.0 | 0 | 0.0 | 0.0 | 0.8 | yes |
| sfx/engine_low_loop.wav | 2.0 | -1.01 | -6.02 | 0.854 | 0 | 0.0 | 0.0 | 3.9 | yes |
| sfx/engine_mid_loop.wav | 1.0 | -1.0 | -9.2 | 0.0 | 0 | 0.0 | 0.0 | 1.4 | yes |
| sfx/impact_heavy.wav | 1.1 | -1.01 | -11.58 | 0.016 | 0 | 0.0 | 0.006 |  | yes |
| sfx/impact_light.wav | 0.45 | -1.01 | -13.27 | 0.211 | 0 | 0.0 | 0.014 |  | yes |
| sfx/nitro_ignite.wav | 1.1 | -1.01 | -14.02 | 0.04 | 0 | 0.0 | 0.001 |  | yes |
| sfx/nitro_loop.wav | 2.0 | -1.01 | -10.53 | 0.207 | 0 | 0.0 | 0.0 | 1.7 | yes |
| sfx/rain_loop.wav | 4.0 | -1.01 | -11.3 | 0.054 | 0 | 0.0 | 0.0 | 0.3 | yes |
| sfx/scrape_loop.wav | 1.5 | -1.01 | -10.6 | 0.011 | 0 | 0.0 | 0.0 | 1.5 | yes |
| sfx/turbo_whoosh.wav | 1.4 | -1.01 | -13.8 | 0.0 | 0 | 0.003 | 0.012 |  | yes |
| sfx/tyre_hiss_wet_loop.wav | 2.5 | -1.01 | -11.48 | 0.0 | 0 | 0.0 | 0.0 | 2.7 | yes |
| sfx/tyre_squeal_loop.wav | 1.5 | -1.01 | -8.16 | 0.0 | 0 | 0.0 | 0.0 | 5.3 | yes |
| ui/cash_tick.wav | 0.35 | -1.01 | -13.32 | 0.002 | 0 | 0.0 | 0.002 |  | yes |
| ui/countdown_beep.wav | 0.2 | -1.01 | -3.37 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| ui/countdown_go.wav | 0.8 | -1.01 | -15.09 | 0.0 | 0 | 0.0 | 0.003 |  | yes |
| ui/race_finish_sting.wav | 2.6 | -1.01 | -9.45 | 0.056 | 0 | 0.0 | 0.006 |  | yes |
| ui/ui_back.wav | 0.37 | -1.01 | -13.85 | 0.0 | 0 | 0.0 | 0.0 |  | yes |
| ui/ui_click.wav | 0.07 | -1.01 | -16.91 | 0.021 | 0 | 0.0 | 0.004 |  | yes |
| ui/ui_confirm.wav | 0.49 | -1.01 | -13.76 | 0.001 | 0 | 0.0 | 0.0 |  | yes |
