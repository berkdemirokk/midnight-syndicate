# Audio wave 4: listening guide for the owner (2026-12-04)

Nobody has listened to any of this yet. Everything below that is a number was measured by script; whether it sounds
like a real engine is for your ears to decide. Headphones, normal volume.

## What to play

| File | What it is |
|---|---|
| `ingame_30s.mp4` | 30 s of the real game with its real audio mix: Noctra Sable R (V8, the hero) on autopilot, Ortakoy coast at night, 5 rivals, street reverb, master limiter. Recorded with the engine's movie writer under the GPU lock. |
| `before_<eng>_sweep.mp3` / `after_<eng>_sweep.mp3` | The same 25 s scripted drive for each engine family. `before` = the v2 loops as they were on `main`. `after` = the v3 loops plus what the game adds on top (gear clunk, V6 turbo whistle and blow-off, overrun pops). Made by `tools/audio_synth/engine_sweep_demo.py --game-layers`. |

Families: `v8` (hero Tenko R `noctra_sable`, muscle cars), `i4` (light cars), `v6` (turbo, middle class), `hy` (V12, fastest cars).

## Timeline of every sweep file

| Time (s) | What happens | Listen for |
|---|---|---|
| 0-2 | idle | uneven idle (V8: lumpy). |
| 2-3 | rev blip, fall | no stepping between layers. |
| 3.8-17 | full throttle, five gears | upshifts at **5.4, 7.5, 10.1, 13.1 s**: a cut, a metallic clunk, a small bark. V6 only: a whistle that climbs in pitch as boost builds (about 0.5 s lag after each shift) and falls away on lift. |
| 16.5-19 | lift-off at high rpm | V6: blow-off hiss at 16.5 s. Others: random pops and crackle fading over 3 s, V8 the most (burble). Off-load tone should be hollower and duller than on-load. |
| 19-22 | three downshifts with blips (about 19.0, 20.0, 21.0 s) | each blip is the same engine, not a new sample. |
| 22.5-25 | back to idle | |

For the in-game clip nothing was instrumented per event: watch the gear and the rev bar and listen at each upshift and each lift
(the autopilot lifts for corners). Rival engines pass on the left and right (positional, with Doppler).

## What to listen for per family (the goal was "clearly distinct")

- **V8**: low, thick, lumpy; the darkest of the four; burble on lift-off (the exhaust is gated irregularly) with the most pops.
- **I4**: brighter and raspier than the V8, 2-4 kHz grit at high rpm, fewer pops.
- **V6 turbo**: between the two, plus a whistle that sweeps with boost and a blow-off on lift. No baked whistle in the loops any more.
- **V12**: smooth and highest-pitched, the brightest, no burble; a scream rather than a rumble.
- **Load**: on-load brighter and harsher, off-load hollow with crackle. Measured: the on/off high-frequency share gap
  went from 6.0-7.0 dB to 10.5-14.3 dB (`wave4_metrics.json`).

## Questions for the owner

1. Does `after_v8` sound like a real V8 now, or still like a synthesizer? Better or worse than `before_v8`?
2. Are the four families clearly different from one another (V8 burble, I4 rasp, V6 whistle, V12 scream)?
3. Does the V12 scream or the I4 rasp buzz or hiss too much?
4. Is the clunk on each upshift pleasant or too heavy/too loud? Is the V6 whistle too loud or too thin?
5. In the game clip: is the street reverb (a short dull room with one early slap, 10-15 % wet) good, too wet, or unwanted?
6. Do the road roll and the tyre grit (drift) add speed and grip, or are they noise? (They cannot be told apart in the clip
   without a drift; the autopilot rarely slides.)
7. Is the engine still the loudest sustained thing, with the music under it?

## Measured (numbers, not a listening test)

Engine character against real exhausts (`wave4_metrics.json`, `character_vs_real.png`: real white, before red, after green):

| | log-spectral distance to the real curve before -> after | on-load centroid before -> after |
|---|---|---|
| V8 on-load | 4.9 -> 3.8 dB | 568 -> 516 Hz |
| I4 on-load | 9.3 -> 7.7 dB | 728 -> 770 Hz |
| V6 on-load | 5.3 -> 4.4 dB | 552 -> 509 Hz |
| V12 on-load | 17.9 -> 17.1 dB | 1221 -> 1160 Hz |

The distance is to the curve the synthesis was pulled toward, so it checks that the pull worked, not that the result is right.
The V12 stays far from its reference on purpose (the reference is a generic sports car, not a V12; the V12 keeps its
brightness). Off-load loops move away from the references (they are on-load recordings) by design.

Load and voices (`audio_cpu.json`, 20 s scripted drive, player V6 plus 7 rivals, headless, Dummy driver, 60 fps):

- Voices playing: player car 10 at most (4 engine + whistle + wind + road + scrub + tyres), whole scene 23 at most, 17.5 on average.
- Process CPU (main thread plus audio thread): audio adds 0.41 s of CPU per 20 s (2.0 % of one core) without the reverb and
  0.84 s (4.2 %) with the street reverb on the SFX and Engine buses. Frame time is unchanged (mean 16.63 ms either way, paced at 60 fps).
  This is a desktop number; iOS has not been measured.
- Master: peak -2.1 dBFS in the 30 s in-game recording (the master limiter ceiling is -2 dB; 0.002 % of samples within 1 dB of
  the peak), RMS -17.6 dB, integrated -14.7 LUFS with music (`ingame_audio_stats.json`). Demo sweeps: peak 0.68-0.85 before the
  limiter, 0 clipped samples.
- Loops: all 48 are 2.0 s, seam step at most 0.011 of the largest inner step, peak under 0.98.

## What changed (short)

1. Selective recovery from the Codex branch (`894969b9..b0f86825`), taken in full: turbo launch arming with hysteresis and a
   launch window, no "gear change" on first bind to a moving car, tyre pitch normalised across the slip overlaps, and their five
   tests. Rejected: nothing (the diff was small and fit the newer code).
2. Engine loops v3: spectral envelope pulled toward real exhaust recordings (CC0 V8 and four, CC BY 4.0 sports car; only the
   measured envelopes are used, no recorded audio ships), stronger load difference, V8 burble gate, more off-load crackle.
3. `car_audio.gd`: turbo boost model with whistle and blow-off (V6 and specs with meta `turbo` only: the V8 hero no longer plays
   the whoosh and blow-off), upshift clunk, downshift clunk, family-specific overrun pops, road roll by speed, tyre scrub for the
   drift range, and a street reverb (`AudioLib.set_environment`, presets street/tunnel/open/off).

Not done, and why: the idea of a fixed per-family exhaust formant filter in the game. The loops already carry their resonance and
pitch moves at most +/-25 % inside a band; a bus EQ would also colour rivals of other families that share the Engine bus. If the
V8 or I4 still sounds pitch-shifted ("chipmunk") when you listen, baking more bands is the next step.

If you dislike it: `git revert` the wave 4 commit. Nothing outside `game/audio`, the audio assets and tests depends on it.

