# Engine audio v2: listening guide for the owner (2026-12-04)

Nobody has listened to these yet. The checks below are numbers only. The owner's ears decide.

## Files to play (headphones, normal volume)

Each pair plays the same 25 s drive through the game's own band crossfade (`tools/audio_synth/engine_sweep_demo.py`).
`before_*` uses the loops the game shipped until now, `after_*` uses the new loops.

| Engine | Cars that use it | Before | After |
|---|---|---|---|
| v8 | the hero Tenko R (`noctra_sable`) and most mid cars | `before_v8_sweep.mp3` | `after_v8_sweep.mp3` |
| i4 | light and slow street cars | `before_i4_sweep.mp3` | `after_i4_sweep.mp3` |
| v6 (turbo) | middle class | `before_v6_sweep.mp3` | `after_v6_sweep.mp3` |
| hy (V12) | the fastest cars | `before_hy_sweep.mp3` | `after_hy_sweep.mp3` |

## Timeline of every file

| Time | What happens | What to listen for |
|---|---|---|
| 0.0-2.0 s | idle | v2: an uneven, breathing idle (the firings are not all the same). v1 was a steady hum. |
| 2.0-3.0 s | rev blip and fall | smooth rise, no stepping between layers |
| 3.8-17 s | full throttle, five gears, upshifts | v8: a rough burble low down that turns into a hard howl. Every gear should sound like the same engine. |
| 17-19.5 s | lift-off at high rpm | v2: a duller overrun with the odd crackle in the pipe, not a plain volume drop |
| 19.5-22.5 s | three downshifts with blips | each blip should sound like the same engine |
| 22.5-25 s | back to idle | |

## Questions for the owner

1. Does `after_v8` sound like a real engine to you, or still like a synthesizer?
2. Is any engine too buzzy or too noisy (hiss) at high rpm?
3. In the game: do the rival cars now sound like engines (they use their own engine family's loops now)?

The new loops reach the whole roster at once: every car already plays its family's loops. If the owner rejects them,
`git revert` of commit `a9954562` brings the old loops back. Nothing else depends on them.

## Measured (numbers, not a listening test)

`before_loop_metrics.json` and `after_loop_metrics.json`, median per engine, on-load:

| | half-order energy vs firing orders | firing-to-firing level spread |
|---|---|---|
| v8 before / after | -26.5 dB / -8.4 dB | 0.046 / 0.122 |
| i4 before / after | -25.7 dB / -10.9 dB | 0.033 / 0.059 |

- Half orders are the cylinder-to-cylinder differences that give an engine its rumble. A perfectly even model has
  none.
- Every loop is 2 s long and holds a whole number of engine cycles, so it is seamless by construction. The seam
  jump stays under 0.4 of the largest step inside the loop.
- Peak at most 0.85 at RMS 0.16. The sweep demos peak at 0.67 to 0.75, with 0 clipped samples.
- Game tests `test_audio`, `test_audio_layers`, `test_audio_engine`, `test_audio_measured`: 0 failed.
