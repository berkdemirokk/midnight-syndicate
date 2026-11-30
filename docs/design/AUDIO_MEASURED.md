# Audio mix, measured (before and after)

Measured with `tools/audio_levels.py --mix evidence/audio/mix` on the real capture of the `audio_mix` scenario
(`game/devtools/scenarios/audio_mix.gd`, headless, Dummy audio driver). Raw reports: `evidence/audio/mix_before.md`,
`evidence/audio/mix_after.md`. Shipped-loop tables: `evidence/audio/files_before.md`, `evidence/audio/files_after.md`.
CSV logs and event marks: `evidence/audio/mix/*.csv`. WAV recordings are not committed.

Machine: Windows 11 build machine, not an iPhone. Nothing here is a listening test.

## Master bus

| segment | LUFS (approx.) before -> after | sample peak dBFS before -> after | true peak dBTP before -> after | LRA LU before -> after |
|---|---|---|---|---|
| menu | -15.8 -> -16.8 | -1.0 -> -4.3 | -0.1 -> -4.1 | 1.2 -> 1.4 |
| garage | -14.3 -> -16.1 | -1.0 -> -2.1 | -0.5 -> -2.1 | 3.5 -> 2.0 |
| race | -10.5 -> -14.6 | -1.0 -> -2.0 | +0.8 -> -1.9 | 7.6 -> 4.4 |
| pursuit | -10.4 -> -14.4 | -1.0 -> -2.0 | +0.3 -> -2.0 | 7.6 -> 4.7 |

Race vs menu loudness: 5.3 LU -> 2.2 LU (limit 4). Clipped samples: 0 in every segment, before and after.

## Stems while racing (GO + 3 s on, RMS dBFS)

| measure | before | after |
|---|---|---|
| engine stem | -23.6 | -18.7 |
| effects (SFX) stem | -16.3 | -20.2 |
| music after ducking and fader | -23.8 | -29.1 |
| music against engine | -0.2 dB | -10.4 dB |
| effects bed over engine (failing-check text) | +7.3 dB | not listed in after check |
| deepest music duck, any half second | -23.8 dB | -20.2 dB |
| duck depth while racing (stem) | -5.6 dB | -4.5 dB |

Pursuit: engine -23.2 -> -19.8 dBFS; music against engine +2.4 dB -> -5.9 dB; deepest duck -18.3 -> -13.1 dB;
duck while racing -2.7 -> -1.6 dB.

Whole-race stems: engine -24.3 -> -19.7; SFX -17.8 -> -21.8; UI -21.5 -> -29.2; music -19.9 -> -23.9 dBFS.
Engine stem sample peak -7.6 -> 0.0 dBFS (see Left open).

## Events (event minus engine stem, dB)

| event | before | after |
|---|---|---|
| nitro ignition | +12.9 | -0.8 |
| light hit | -7.8 | +3.0 |
| heavy hit | +11.1 | +5.3 |
| tyre slide | +9.3 | -2.0 |

Tyres sliding after: SFX -20.1 dBFS, -1.4 dB against engine (race); -4.4 dB (pursuit).
Wind after (SFX, gripping, no event): -48.4 dBFS at 60-110 km/h, -24.7 dBFS above 170 km/h (race). No wind value was taken before.

## Engine pitch against logged rpm

| segment | median error cents before -> after | frames within 60 cents before -> after |
|---|---|---|
| race | 11.7 -> 19.2 | 96.6 % -> 84.8 % |
| pursuit | 14.2 -> 13.5 | 86.2 % -> 93.3 % |

Correlation 0.996 to 0.999 in both. The race figure got worse and its cause is not isolated.

## Shipped loops

The synth writes every engine loop at RMS 0.16. Before, loops ran -25.8 to -15.9 dBFS RMS (about 15 dB spread); after, all
are -15.92 dBFS RMS with peaks -3.5 to -8.4 dBFS. `TARGET_RMS` in `game/audio/engine_layers.gd` moved 0.10 -> 0.17.

## What a measurement can and cannot tell

Can: stem level relationships, loudness and peak on the recorded master, whether a numeric check passes, engine pitch
against logged rpm, loop seam clicks.

Cannot: whether the mix sounds good, fatiguing, or right on a phone speaker. LUFS is approximate (frequency-domain
K-weighting, standard gating). The capture runs on the Dummy driver, which runs slower than real time (file time
0.98 x game time); marks use sync clicks. Stems are recorded before the 0.8 music fader, which the analysis applies.

## Left open

- Music still pumps: duck 20.2 dB (race) and 13.1 dB (pursuit); both checks still fail. The MusicDuck compressor was
  softened (ratio 2:1, attack 20 ms, release 500 ms), not removed.
- Engine stem peaks at 0.0 dBFS in the race recording (was -7.6). Master stays at -2.0 dBFS; the stem itself is at full scale.
- Race pitch accuracy worse (19.2 cents median, 84.8 % within 60). Not fixed.
- No before value for wind or sliding-tyre bed against engine.

## Ten-minute listening checklist (owner)

Headphones first, then phone speaker. Use your normal in-game volume.

1. Menu loop, 30 s: comfortable level; no click at the loop restart.
2. Race start: countdown beeps not harsh, under the music; GO sting not the loudest moment.
3. Engine idle, then full throttle: engine audible over the music.
4. Race music: any breathing or pumping when the engine comes in? Note when.
5. Nitro on and off: ignition punchy, not piercing; blow-off at release audible.
6. Turbo whoosh and backfires: not louder than the engine.
7. Light scrape vs heavy wall hit: both heard; heavy one has the crunch.
8. Tyres sliding: squeal does not cover the engine; wet hiss in rain.
9. Above 170 km/h: wind present, not a hiss that swamps the engine.
10. Pursuit: siren vs engine and music; audible, not shouting.

For each item write: fine, too loud, too quiet, or pumping/harsh, and at what moment.
