### menu (32.7 s)

- Master: -16.8 LUFS (approx.), range 1.4 LU, sample peak -4.5 dBFS, true peak -4.2 dBTP, clipped samples 0, DC 0.016 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.7 | -4.5 | -3.4 | -3.1 | -13.0 | -31.2 | -44.6 |
| music_pre | -14.8 | -5.5 | -3.4 | -3.1 | -13.1 | -31.1 | -43.7 |
| music | -14.8 | -5.5 | -3.4 | -3.1 | -13.1 | -31.1 | -43.8 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -47.7 | -5.0 | -41.1 | -32.9 | -0.2 | -14.3 | -19.7 |

- Clock: file time = 1.0 x game time + 0.0 s (sync clicks).

### garage (16.7 s)

- Master: -16.3 LUFS (approx.), range 1.9 LU, sample peak -2.0 dBFS, true peak -2.0 dBTP, clipped samples 0, DC 0.029 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.4 | -2.0 | -2.8 | -4.2 | -10.8 | -19.0 | -34.4 |
| music_pre | -14.5 | -4.9 | -2.6 | -3.9 | -13.6 | -28.2 | -34.8 |
| music | -14.5 | -4.9 | -2.6 | -3.9 | -13.6 | -28.1 | -34.8 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -28.7 | -5.0 | -52.1 | -43.8 | -1.0 | -6.9 | -30.9 |

- Clock: file time = 1.0042 x game time + -0.041 s (sync clicks).

### race (76.2 s)

- Master: -14.2 LUFS (approx.), range 6.6 LU, sample peak -2.0 dBFS, true peak -1.8 dBTP, clipped samples 0, DC 0.023 %, left minus right 0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -17.1 | -2.0 | -12.0 | -7.1 | -1.9 | -10.3 | -29.1 |
| music_pre | -21.8 | -5.9 | -4.6 | -4.0 | -5.9 | -26.6 | -43.5 |
| music | -24.4 | -5.9 | -3.7 | -3.9 | -7.9 | -28.4 | -45.1 |
| sfx | -21.3 | -2.3 | -13.2 | -7.8 | -2.0 | -8.2 | -24.9 |
| engine | -20.1 | -6.2 | -29.0 | -7.6 | -1.2 | -11.5 | -47.4 |
| ui | -28.8 | -3.2 | -35.6 | -7.9 | -1.2 | -10.9 | -30.5 |

- Clock: file time = 0.9901 x game time + -0.019 s (sync clicks).

- Racing (GO+3 s on): engine stem -19.6 dBFS, SFX stem -19.8 dBFS, music after ducking and fader -30.0 dBFS: music is -10.4 dB against the engine.
- Music ducking (stem after the music bed minus before): 0.0 dB on the grid, -5.0 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 329, 'median_cents': 8.8, 'within_60_cents_pct': 99.7, 'corr': 1.0}. Upshifts: {'upshifts': 8, 'median_rpm_drop_pct': 29.8}.
- Engine pitch against the car's true rpm (rpm_true, 8 cylinders): {'frames': 337, 'median_cents': 5.2, 'within_60_cents_pct': 98.2, 'corr': 1.0}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro (burning) |  | -15.8 |  | -19.3 | 3.5 |
| light hit | -27.4 | -18.3 | 9.2 | -18.7 | 0.4 |
| heavy hit | -23.9 | -10.2 | 13.6 | -18.9 | 8.7 |
- Wind (SFX stem with the tyres gripping, no nitro, no event): -51.0 dBFS at 60-110 km/h, -24.7 dBFS above 170 km/h: it rises 26.3 dB with speed. Engine stem above 170 km/h: -19.6 dBFS.
- Tyres sliding (slip above 0.6, 650 frames): SFX stem -20.8 dBFS, -1.2 dB against the engine.
- Deepest music duck in any half second while racing: -5.1 dB; level swing over the race 0.1 dB.

### pursuit (35.5 s)

- Master: -14.8 LUFS (approx.), range 6.0 LU, sample peak -2.0 dBFS, true peak -2.0 dBTP, clipped samples 0, DC 0.008 %, left minus right 0.3 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -17.7 | -2.0 | -21.3 | -5.6 | -1.9 | -11.5 | -29.9 |
| music_pre | -22.4 | -10.0 | -13.8 | -4.1 | -2.7 | -15.7 | -25.2 |
| music | -27.4 | -15.0 | -13.8 | -4.1 | -2.7 | -15.7 | -25.2 |
| sfx | -26.0 | -4.0 | -14.8 | -9.2 | -2.0 | -6.7 | -23.8 |
| engine | -20.2 | -1.7 | -28.7 | -4.8 | -2.1 | -12.9 | -46.7 |
| ui | -23.6 | -4.9 | -34.4 | -6.8 | -1.3 | -13.5 | -29.7 |

- Clock: file time = 0.9892 x game time + -0.012 s (sync clicks).

- Racing (GO+3 s on): engine stem -20.1 dBFS, SFX stem -25.7 dBFS, music after ducking and fader -29.1 dBFS: music is -9.0 dB against the engine.
- Music ducking (stem after the music bed minus before): -5.0 dB on the grid, -5.0 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 149, 'median_cents': 5.3, 'within_60_cents_pct': 94.6, 'corr': 0.999}. Upshifts: {'upshifts': 3, 'median_rpm_drop_pct': 27.3}.
- Engine pitch against the car's true rpm (rpm_true, 8 cylinders): {'frames': 153, 'median_cents': 16.1, 'within_60_cents_pct': 90.8, 'corr': 0.998}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro (burning) |  | -15.7 |  | -20.0 | 4.3 |
- Wind (SFX stem with the tyres gripping, no nitro, no event): -34.6 dBFS at 60-110 km/h, -24.0 dBFS above 170 km/h: it rises 10.6 dB with speed. Engine stem above 170 km/h: -20.1 dBFS.
- Tyres sliding (slip above 0.6, 340 frames): SFX stem -24.2 dBFS, -4.1 dB against the engine.
- Deepest music duck in any half second while racing: -5.2 dB; level swing over the race 0.2 dB.

Race against menu loudness: 2.6 LU.

Failing checks: none
