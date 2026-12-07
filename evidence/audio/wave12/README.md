# Wave 12 audio: V6 engine loops from real material, integrated mix

Machine measurements only. Nothing here is a listening test; the A/B files exist so a
person can decide what the numbers cannot.

## 1. V6 engine loops

Source: "412_revup_exh.wav" by Mihacappy, Freesound 871323, CC0 1.0 (already used for the I4,
see `assets_src/third_party/audio_cc0/freesound-engine-references/source.json`). The V6 is
derived at 3 firings per revolution (6 per 720 degrees), the firing pattern of an even-fire V6.

The previous pass derived the V6 from the V8 and rejected it: the V8's crossplane unevenness
landed on the V6 half orders (+13..+20 dB at bands 3-6). That approach was not repeated. The
I4 is even-fire like a V6, so it is the better donor; its own imbalance orders are then shaped
down with a smooth order-selective mask on the 720-degree orders that are not firing harmonics
(`engine_real.py --half-order-db`, firing harmonics untouched).

Measured with `tools/audio_synth/engine_real_metrics.py` (12 loops per candidate, all six bands,
on and off). Median [min..max] over the 12 loops:

| candidate | firing line dB | half-order dB | firing cv | centroid Hz |
|---|---|---|---|---|
| synthesised V6 (shipped baseline) | 43.5 [29..50] | -12.2 [-21.2..+0.9] | 0.14 [0.04..0.30] | 310 [156..801] |
| I4-derived, no mask | 16.4 [7..22] | -0.1 [-6.7..+10.2] | 0.40 [0.26..0.53] | 291 [175..707] |
| I4-derived, no harmonic lock | 2.8 [-9.4..+11.9] | 4.9 [0..18] | 0.40 [0.27..0.56] | 294 [175..706] |
| I4-derived, no formant preservation | 17.3 [6..20] | -0.6 [-7.0..+11.9] | 0.39 [0.26..0.51] | 312 [178..800] |
| I4-derived, half-order mask -8 dB | 19.0 [10..25] | -4.3 [-11.2..+4.1] | 0.40 [0.27..0.52] | 280 [174..849] |
| **I4-derived, half-order mask -12 dB (shipped)** | **18.9 [10..24]** | **-5.6 [-12.6..+1.8]** | **0.42 [0.26..0.52]** | **287 [173..885]** |
| I4-derived, half-order mask -14 dB | 19.4 [10..23] | -6.0 [-13.0..+0.9] | 0.42 [0.29..0.52] | 290 [173..894] |
| synth, cylinder spread 0.10 / cv 1.1 | 43.8 [30..59] | -12.0 [-20.3..+1.1] | 0.14 [0.05..0.34] | 312 [156..802] |
| synth, cylinder spread 0.16 / cv 1.4 | 43.2 [26..53] | -11.6 [-19.3..+1.3] | 0.17 [0.06..0.42] | 314 [148..806] |
| synth, bank pipes 2.15 / 2.75 m | 38.8 [25..52] | -8.1 [-10.9..+0.8] | 0.17 [0.04..0.35] | 344 [168..868] |

For reference, the shipped real V8 measures half-order +13.7 median and firing cv 0.93; the
shipped real I4 half-order -4.3 and cv 0.43; the synthesised V6 sits at cv 0.14.

### Why the -12 dB candidate shipped

- **Firing line**: still dominant everywhere (10-24 dB over its neighbourhood, minimum 9.7).
  The synth's 29-50 dB is far above every real recording measured (V8 4.5-13.3, I4 -1.9-33.2).
- **Firing cv**: 0.42 median against the synth's 0.14 - the metric that separated "living
  engine" from "synth drone". The synth variants with more cylinder spread barely moved it
  (0.14 -> 0.17), so the firing model itself, not a parameter, is the limit.
- **Half-order**: -5.6 median, between the synth (-12.2) and the V8-derived burble (+13..+20).
  It is the weakest number: a perfectly even V6 would sit lower. -14 dB gets the worst loop to
  +0.9 dB; -12 was kept as the smaller intervention (the mask is a real EQ change, not a free win).
- **Character**: the on-load 1/3-octave curve is 5-9 dB from the measured V6 target (mean of the
  V8 and sports-car curves) where the synth is 10-18 dB away. The off-load loops are ~25 dB from
  that target for every real-derived family (the V8 and I4 shipped in wave 11 measure the same),
  because off-load is the fixed hollow filter, so this is not V6-specific.

Shipped as `game/assets/audio/engine_real/v6_b*_on|off.wav` with
`AudioLib.REAL_OVERRIDES` preferring them; the synthesised `engine/v6_*` stays as the fallback.
The mask amount is recorded in `engine_real/v6_manifest.json` ("half_order_db": -12).

### A/B files (same scripted drive as the game crossfade, plus the game one-shots)

- `before_v6_sweep.mp3` - synthesised V6 loops.
- `after_v6_sweep.mp3` - I4-derived -12 dB V6 loops.
- `v6_ab_bands.mp3` - band 1..6, 1 s synthesised then 1 s derived at each band's own rpm.

Sweep report (V6 only): peak 0.851 -> 0.878, RMS 0.150 -> 0.148, 0 clipped samples in both,
largest sample step 0.865 -> 0.816. That step is the same with the old loops and disappears
without the game one-shots (0.183): it is a one-shot transient, not the engine loop.

Raw numbers: `v6_metrics_*.json`, `v6_sweep_*_report.json`.

## 2. Integrated mix (car_audio.gd)

- **Engine family level consistency**: K-weighted loudness (BS.1770 approximation) of the 48
  loops the game plays: on-load family medians i4 -15.7, v6 -16.7, v8 -18.0, hy -15.5 LUFS,
  a 2.5 dB spread. A-weighting suggests 9 dB, but it over-penalises the V8's low-frequency
  rumble; no per-family trim was added.
- **Fallback path engine family (fixed)**: `_update_engine` never set `engine_index`, so a V6
  with `layered_engine=false` (or a missing loop) lost its turbo whistle/whoosh/blow-off and
  used the V8 overrun pop rate. It now reads the family from the spec, like the layered path.
- **Downshift blip and boost (fixed)**: the rev-match blip lifted the engine rpm but not the
  turbo boost target, so the whistle fell during a blip. The boost target now follows the
  blipped throttle.
- Reviewed and left alone (with numbers): wet tyre hiss at full wetness is 0.16 RMS, level
  with the full engine (0.156), and wind at top speed 0.119; the worst wet case puts the
  non-engine bed ~2.6 dB over the engine in power. It is a rain corner case and the hiss should
  be loud in rain, so it was not retuned without ears. Nitro at full gain is +3 dB over the
  engine by design. Opponent impacts stay silent (no one-shot voice is allocated to rivals).
  The `rain_loop` asset is registered but no script plays it.

## 3. What still needs an ear

- The V6 A/B: does the derived V6 sound like a V6, and is the -12 dB mask too smooth or still
  too rough? Band 6 off-load is the weakest loop (half-order +1.8 dB).
- Wet weather at speed: is the hiss over the engine?
- Turbo: the whine under boost, the blow-off level, and the new blip behaviour.
- Opposite: the synth V6 is still one `--half-order-db 0` run away if the derived set loses.
