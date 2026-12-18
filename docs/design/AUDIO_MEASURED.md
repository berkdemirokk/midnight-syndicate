# Audio mix, measured (before and after)

Measured with `tools/audio_levels.py --mix evidence/audio/mix` on the real capture of the `audio_mix` scenario
(`game/devtools/scenarios/audio_mix.gd`, headless, Dummy audio driver). Raw reports: `evidence/audio/mix_before.md`,
`evidence/audio/mix_after.md`. Shipped-loop tables: `evidence/audio/files_before.md`, `evidence/audio/files_after.md`.
CSV logs and event marks: `evidence/audio/mix/*.csv`. WAV recordings are not committed.

Machine: Windows 11 build machine, not an iPhone. Nothing here is a listening test.

The tables under "Session 18 re-measurement" are the current numbers. The older tables below are the earlier
measurement, kept for the record; where they disagree with the session 18 section, the session 18 section wins.

## Session 18 re-measurement (2026-11-30)

Same capture, same tool. Three runs on this machine: `base` is the code before this change (commit 80b90e9d), `after 1`
and `after 2` are the code after it. Reports: `evidence/audio/mix_s18_base.md`, `mix_s18_after1.md`, `mix_s18_after2.md`.
The base row values come from the current tool, which adds the swing and the -6 dB limit (see Measuring below).

What changed in the code:
- Music: the sidechain compressor on the Music bus (fed by SFX, ratio 2) is gone. A scripted gain (`MusicBed`, an
  AudioEffectAmplify on the Music bus) eases to -5 dB while a race or pursuit track plays and back to 0 dB for menu and
  garage, at 2.5 dB per second both ways. The -10 dB finish duck fires after the racing window and is unchanged.
- Engine: the rpm follow rate went from 14/s to 24/s (lag 71 ms -> 42 ms). The band pitch (rpm / REF_RPM, exact inside each
  band's zone) was checked and not changed.
- Measuring: the capture logs `rpm_true` (the car's own rpm, no smoothing, no upshift dip) and the tool reports pitch
  against it. The duck check fails below -6 dB (was -12) and a level swing above 3 dB fails the pump check.

Music duck while racing (music stem against the same stem before the bus effect, dB):

| measure | base | after 1 | after 2 |
|---|---|---|---|
| race: mean duck while racing | -3.4 | -5.0 | -5.0 |
| race: deepest half second, racing | -12.1 | -5.1 | -5.1 |
| race: level swing while racing | 12.1 | 0.1 | 0.1 |
| pursuit: mean duck while racing | -0.8 | -5.0 | -5.0 |
| pursuit: deepest half second, racing | -8.5 | -5.2 | -5.3 |
| pursuit: level swing while racing | 8.5 | 0.2 | 0.3 |

Music against engine while racing: race -8.1 -> -10.4 / -9.8 dB; pursuit -4.9 -> -9.0 / -9.4 dB (check: under -3 dB).
Race master loudness -14.0 -> -14.1 LUFS (approx.); race against menu 2.8 -> 2.6 / 2.7 LU (limit 4).

Engine pitch against logged rpm (`rpm_abs`, the audio's own rpm), 8 cylinders, median error in cents and share within 60 cents:

| segment | base | after 1 | after 2 |
|---|---|---|---|
| race | 13.4 / 97.3 % | 8.8 / 99.7 % | 6.9 / 99.1 % |
| pursuit | 7.0 / 98.0 % | 5.3 / 94.6 % | 4.5 / 97.4 % |

Engine pitch against the car's true rpm (`rpm_true`): base not logged.

| segment | after 1 | after 2 |
|---|---|---|
| race | 5.2 / 98.2 % | 7.9 / 96.3 % |
| pursuit | 16.1 / 90.8 % | 14.2 / 95.5 % |

Events (light and heavy hit, nitro, slide) move between runs by several dB, so they are not a basis for a change here. The
light hit was masked in base (-4.3 dB against the engine, a failing check) and was not in after 1 or after 2 (+3 and +5 dB).

Failing checks: base: race music pumps (-12.1 dB), race light hit masked. after 1: none. after 2: none.

Read this with care. The pitch error sits at 5 to 15 cents in every run. The base code gave 13.4 cents for race here, while
the earlier table gave 19.2 cents for what looks like the same code: the capture itself varies by several cents. Two runs
of the new code do not establish a change of that size. The pursuit median against the car's true rpm is above 10 cents
in both runs.

Where the remaining error comes from: in every run the audio trails the logged rpm by about 80 ms. Shifting the audio
time by 0.06 to 0.08 s brings the race median to about 5 cents (lag scan on the base capture; not repeated on the after
captures). It is either output delay in the capture (Dummy driver buffer) or device latency. It was not separated and
not measured on a phone. Compensating for it in the game would need that number from a phone.

## Master bus (earlier measurement)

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

- Music: the race bed is a flat -5 dB, not a sound-designed duck. Whether it sits right under the engine is a listening
  question (checklist item 4). The pump is gone by measurement (swing 0.1 to 0.3 dB), not by listening.
- Pitch: the audible pitch trails the logged rpm by about 80 ms in the capture. Not compensated. Needs a phone measurement
  before a latency compensation is added. Pursuit against the car's true rpm stays at 14 to 16 cents median.
- Pitch run-to-run variation (see Session 18) is about the size of the change; more runs are needed before claiming a
  pitch improvement from the smoothing change alone.
- Engine stem peak at 0.0 dBFS in the race recording (was -7.6), not re-checked in session 18. Master stays at -2.0 dBFS.
- No before value for wind or sliding-tyre bed against engine.
- Shipped engine loops are unchanged in this session.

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

## 2026-12-15, round 9 sound lane (engine, nitro, wind, tyres): before and after

Machine: Windows 11, RTX 5060 Ti, Dummy audio driver, `audio_mix --only=race` through the serial runner. Nobody listened; these are
measured levels and headless-test numbers. Raw files: scratchpad `r9/sound/before`, `after`, `after2` (mix WAVs, CSVs, `levels_*.txt`).
The autopilot race is not identical run to run (hits and nitro land a few hundred ms apart), so window levels move by about 0.5 dB
between runs of the same build; only the large differences below mean anything.

| item | before | after | how |
|---|---|---|---|
| A3 engine level, summed voice gain, rpm 0.1 over 0.9 | flat (no rpm term in `_update_layers`) | 0.632 (0.553 / 0.874) | `test_audio_feel` |
| A3 level at rpm 0.7 and up | 1.0 | 1.0 (`engine_level(0.9) == 1.0`) | same test; top engine stem above 170 km/h -21.5 -> -22.2 dBFS (run noise 0.5 dB) |
| A1 nitro roar above -20 dB | about 0.15 s after the tap | 0.033 s | headless; capture: first 5 ms window above -22 dB in the SFX stem 90 ms after the tap before, 45 ms after |
| A1 nitro event vs engine stem | +6.1 dB | +7.4 dB (after2), +5.7 (after) | capture, run to run noise |
| A1 engine surge, rpm 0.2 s after the tap | 0 | +196 rpm over a car without nitro | headless |
| A2 wind, loop gain at 60 / 100 / 120 / 200 km/h | -90 / -25.6 / -16.1 / -2.4 dB | -26.8 / -12.9 / -9.3 / -1.95 dB (+ air layer -36.7 / -25.2 / -22.0 / -17.1 dB) | headless |
| A4 pitch reached 100 ms after an rpm step (car and audio smoothers) | 0.75 (calculation) | 0.974 | headless, `ArcadeCar.RPM_DISP_RATE` 20 -> 32, `RPM_SMOOTH_RATE` 40 -> 60 |
| A5 shift_clunk energy above 250 Hz | 21 % | 81 % (peak 0.80, 0.16 s) | Goertzel on the source WAV |
| A6 limiter flutter, 33 cars without gear ratios | never | min 0.76, max 0.99 in the last gear at 95 % of top speed; none in gear 3 or at 50 % speed | headless |
| A7 tyre gain 4 frames after a slip step | 0.40 | 0.80 | headless |
| A7 squeal loop join step over the local median step | 4.6 | 0.77 | `test_audio_feel`, level jump across the join 1.5 dB -> 0.01 dB |
| A8 widest engine-pitch spread inside a family | 0 | 6.2 % (limit 12 %) | headless |

Mix checks of `audio_levels.py --mix`: Master -13.8 -> -13.6 LUFS, sample peak -2.0 dBFS, no clipping, both runs. Tyres sliding
+2.0 -> +3.0 dB against the engine (limit -4 to +1 in the lane brief is kept as a listening item: the unfiltered tyre voices are
brighter). The check "effects bed above engine by more than 3 dB over the race" went from 1.9 dB to 3.7 dB in `after2` (wind and air
now speak from city speeds, the engine is quieter below rpm 0.7). After that run the air layer was cut from 0.22 to 0.14 and the wind
exponent raised from 0.8 to 0.9 to pull it back; that last setting is covered by the headless tests only, it was not captured again.
The old failing check "music is not under the engine at speed" (-2.0 dB before, -1.2 dB after) is not touched by this lane.

## 2026-12-15, round 9 sound lane part 2 (contact sound): before and after

Source: `audio_mix` race segment on the Dummy driver, same car and track, one capture on the base (`27dc084d0`) and one on the new code;
the scenario now emits four contacts at race speed (touch 900 N*s at 1.0 m/s, hit 1500 at 2.5 m/s, crash 9000 at 9 m/s, crash 20000 at 13 m/s).
On the base the same four events were emitted as plain hits (no kind, so every one was the old light/heavy impact). Peak of the SFX stem in a
50 ms window, dBFS (the two captures differ a little from run to run: the autopilot is not identical, the touch row's bed was louder in the second run):

| event | before | after |
|---|---|---|
| touch 900 N*s | -13.7 (old light hit, engine ducked, music dipped) | -19.2 (quiet high tick, no duck, no dip), 12.0 dB under the 20000 crash (-7.2) |
| hit 1500 | -13.0 | -9.3 (same sample and level path; window jitter) |
| crash 9000 | -8.4 | -8.6 |
| crash 20000 | -7.3 | -7.2 |

Headless (`test_audio_contact`): a 20 m/s guard wall hit reports kind wall and 19.9 m/s (sum of the contact impulses over mass; the best single
contact was 13157 N*s, half of it, because a flat face reports two points); a car into a car reports kind car; the scrape loop is -2.9 dB at
150 km/h, -13.6 dB at 60 km/h and below -60 dB 83 ms after the wall; no tap one-shot over a loud scrape; touch -11.5 dB with no duck, hit -2.5 dB
with duck 0.62, crash -0.4 dB with duck 0.55, heavy sample and a 40 ms delayed low tail; every class starts its voice in the frame of the signal.
Not measured here: how it sounds on the phone speaker, the real scrape on a track wall (the capture cannot hold a wall contact), the haptics.

## Mix fix-up after the independent review (2026-12-15)

The first lane captures broke three recorded-mix guards (effects bed 3.2 and 3.7 dB over the engine, light hit masked at
5.5 dB, nitro +7.4 dB, tyres +3.0 dB). Constants trimmed, no shelf put back: AIR_GAIN 0.14 to 0.09, wind exponent 0.9 to 1.0,
tyre GAIN_SCALE 0.15 to 0.065, SCRUB_GAIN 0.38 to 0.24, ROAD_GAIN 0.42 to 0.36, SCRAPE_MAX 0.9 to 0.55, NITRO_GAIN 0.52 to 0.45,
ignite -3 dB and whoosh -17 dB, ENGINE_LEVEL_IDLE 0.62 to 0.70, race music trim -4 to -6 dB (the guard fails on the base, -2.0 dB).
Final captures (race segment): effects bed 1.4 / 1.9 dB over the engine at most, light hit rises 16 dB, nitro +4.4 to +4.8 dB,
music -3.5 / -3.6 dB under the engine. The "tyres sliding" line is not stable run to run (-1.8 to +3.2 dB): the frames with slip above
0.6 include incidental wall hits, scrapes and 200+ km/h wind of the autopilot, so it is read against the 6 dB guard, not the -4..+1 target.
