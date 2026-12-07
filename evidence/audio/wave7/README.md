# Wave 7 audio: V8 engine loops from a real recording (prototype)

The V8 engine loops are now derived from a real recording instead of synthesis:
`tools/audio_synth/engine_real.py` slices the CC0 "v8 engine rev.wav" by overmedium
(Freesound 651534, CC0 1.0; see `assets_src/third_party/audio_cc0/freesound-engine-references/source.json`)
at the 2 s window whose firing frequency is closest to each RPM band, pitch-corrects only by the residual,
crossfades the loop point and normalises to the RMS the gain table expects. The raw mp3 stays uncommitted
(gitignored), as the repo's licence policy requires.

## Measured loop character (tools/audio_synth/engine_loop_metrics.py)

| v8_on | centroid Hz | half-order dB (V8 burble) | firing cv (irregularity) |
|---|---|---|---|
| synthesised (before) | 458.5 | -8.25 | 0.162 |
| real recording (after) | 109.5 | +14.9 | 0.559 |

The real recording carries the low-frequency body and the half-order burble a V8 has; the synth was
bright and metronomic (that regularity is what reads as robotic).

## A/B sweep (engine_sweep_demo.py, same scripted drive)

- `before_v8_sweep.mp3` - current loops.
- `after_v8_sweep.mp3` - same drive with the real V8 loops (every other family unchanged, bit-identical).

Click detector (largest sample step) for the V8 sweep: 0.1665 -> 0.0433. Peak 0.679 -> 0.680, RMS 0.149 -> 0.140,
0 clipped samples in both.

## Runtime wiring

`AudioLib.REAL_OVERRIDES` prefers `assets/audio/engine_real/v8_*.wav` when present and falls back to the
synthesised `assets/audio/engine/v8_*.wav` automatically, so removing the prototype restores the old sound.

## Honest limits

- Not listened to by a person in this session: the metrics and the A/B files are evidence, not approval.
- Bands 4-6 pitch the recording up 1.46x-2.62x because it tops out around 2750 rpm; a multi-sample source
  would reduce that.
- Higher loop seam than the synth (0.042 vs 0.0 relative) from the crossfaded real material.
- Only the V8 family is prototyped. The i4/v6/hybrid loops are unchanged.
