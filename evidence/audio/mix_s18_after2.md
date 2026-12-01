### menu (32.7 s)

- Master: -16.8 LUFS (approx.), range 1.4 LU, sample peak -4.3 dBFS, true peak -4.2 dBTP, clipped samples 0, DC 0.016 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.7 | -4.3 | -3.4 | -3.1 | -13.0 | -31.2 | -44.6 |
| music_pre | -14.8 | -5.5 | -3.4 | -3.1 | -13.1 | -31.1 | -43.7 |
| music | -14.8 | -5.5 | -3.4 | -3.1 | -13.1 | -31.4 | -45.6 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -47.7 | -5.0 | -41.1 | -32.9 | -0.2 | -14.3 | -19.7 |

- Clock: file time = 1.0 x game time + 0.0 s (sync clicks).

### garage (16.7 s)

- Master: -16.3 LUFS (approx.), range 1.9 LU, sample peak -2.0 dBFS, true peak -2.0 dBTP, clipped samples 0, DC 0.029 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.4 | -2.0 | -2.8 | -4.2 | -10.7 | -19.0 | -34.4 |
| music_pre | -14.5 | -4.9 | -2.6 | -3.9 | -13.6 | -28.2 | -34.8 |
| music | -14.5 | -4.9 | -2.6 | -3.9 | -13.6 | -28.1 | -34.8 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -28.7 | -5.0 | -52.1 | -43.8 | -1.0 | -6.9 | -30.9 |

- Clock: file time = 1.0042 x game time + -0.046 s (sync clicks).

### race (78.5 s)

- Master: -14.1 LUFS (approx.), range 5.1 LU, sample peak -2.0 dBFS, true peak -1.9 dBTP, clipped samples 0, DC 0.022 %, left minus right 0.2 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -17.0 | -2.0 | -12.1 | -6.9 | -1.9 | -10.4 | -27.0 |
| music_pre | -21.5 | -5.9 | -4.2 | -4.1 | -7.2 | -16.1 | -19.1 |
| music | -24.3 | -5.9 | -3.5 | -3.9 | -9.0 | -18.3 | -21.5 |
| sfx | -21.3 | -1.1 | -14.0 | -8.2 | -1.8 | -8.5 | -25.1 |
| engine | -20.3 | -6.8 | -28.4 | -6.7 | -1.5 | -11.8 | -48.0 |
| ui | -28.9 | -3.1 | -35.6 | -7.9 | -1.2 | -10.9 | -30.5 |

- Clock: file time = 0.9896 x game time + -0.016 s (sync clicks).

- Racing (GO+3 s on): engine stem -19.8 dBFS, SFX stem -19.7 dBFS, music after ducking and fader -29.6 dBFS: music is -9.8 dB against the engine.
- Music ducking (stem after the music bed minus before): 0.0 dB on the grid, -5.0 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 333, 'median_cents': 6.9, 'within_60_cents_pct': 99.1, 'corr': 1.0}. Upshifts: {'upshifts': 13, 'median_rpm_drop_pct': 29.1}.
- Engine pitch against the car's true rpm (rpm_true, 8 cylinders): {'frames': 347, 'median_cents': 7.9, 'within_60_cents_pct': 96.3, 'corr': 0.999}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro (burning) |  | -15.9 |  | -19.3 | 3.4 |
| light hit | -39.9 | -15.8 | 24.1 | -21.1 | 5.3 |
| heavy hit | -15.7 | -9.0 | 6.7 | -20.5 | 11.5 |
- Wind (SFX stem with the tyres gripping, no nitro, no event): -46.0 dBFS at 60-110 km/h, -24.5 dBFS above 170 km/h: it rises 21.5 dB with speed. Engine stem above 170 km/h: -19.8 dBFS.
- Tyres sliding (slip above 0.6, 1065 frames): SFX stem -20.7 dBFS, -0.9 dB against the engine.
- Deepest music duck in any half second while racing: -5.1 dB; level swing over the race 0.1 dB.

### pursuit (35.4 s)

- Master: -14.6 LUFS (approx.), range 5.7 LU, sample peak -2.0 dBFS, true peak -2.0 dBTP, clipped samples 0, DC 0.008 %, left minus right 0.3 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -17.4 | -2.0 | -21.4 | -5.5 | -1.9 | -11.7 | -29.4 |
| music_pre | -22.3 | -9.9 | -14.3 | -4.1 | -2.7 | -16.2 | -21.6 |
| music | -27.3 | -14.9 | -14.3 | -4.1 | -2.7 | -16.3 | -21.6 |
| sfx | -26.0 | -3.8 | -14.7 | -9.2 | -2.0 | -6.7 | -23.8 |
| engine | -19.7 | -1.5 | -29.0 | -4.5 | -2.2 | -13.4 | -46.8 |
| ui | -23.6 | -4.9 | -34.4 | -6.8 | -1.3 | -13.5 | -29.7 |

- Clock: file time = 0.9885 x game time + -0.011 s (sync clicks).

- Racing (GO+3 s on): engine stem -19.7 dBFS, SFX stem -25.7 dBFS, music after ducking and fader -29.1 dBFS: music is -9.4 dB against the engine.
- Music ducking (stem after the music bed minus before): -5.0 dB on the grid, -5.0 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 153, 'median_cents': 4.5, 'within_60_cents_pct': 97.4, 'corr': 0.999}. Upshifts: {'upshifts': 3, 'median_rpm_drop_pct': 27.3}.
- Engine pitch against the car's true rpm (rpm_true, 8 cylinders): {'frames': 156, 'median_cents': 14.2, 'within_60_cents_pct': 95.5, 'corr': 0.999}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro (burning) |  | -15.6 |  | -18.5 | 2.9 |
- Wind (SFX stem with the tyres gripping, no nitro, no event): -34.4 dBFS at 60-110 km/h, -23.9 dBFS above 170 km/h: it rises 10.5 dB with speed. Engine stem above 170 km/h: -19.7 dBFS.
- Tyres sliding (slip above 0.6, 378 frames): SFX stem -24.0 dBFS, -4.3 dB against the engine.
- Deepest music duck in any half second while racing: -5.3 dB; level swing over the race 0.3 dB.

Race against menu loudness: 2.7 LU.

Failing checks: none
