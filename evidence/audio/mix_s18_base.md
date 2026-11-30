### menu (33.4 s)

- Master: -16.8 LUFS (approx.), range 1.2 LU, sample peak -3.0 dBFS, true peak -3.0 dBTP, clipped samples 0, DC 0.017 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.8 | -3.0 | -3.3 | -3.1 | -13.0 | -30.9 | -42.8 |
| music_pre | -14.9 | -5.5 | -3.4 | -3.1 | -13.0 | -31.1 | -43.7 |
| music | -14.9 | -5.5 | -3.4 | -3.1 | -13.0 | -31.1 | -43.7 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -47.8 | -5.0 | -41.1 | -32.9 | -0.2 | -14.3 | -19.7 |

- Clock: file time = 1.0 x game time + 0.0 s (sync clicks).

### garage (16.7 s)

- Master: -16.2 LUFS (approx.), range 2.2 LU, sample peak -2.0 dBFS, true peak -2.0 dBTP, clipped samples 0, DC 0.03 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.3 | -2.0 | -2.9 | -4.2 | -10.6 | -18.8 | -34.9 |
| music_pre | -14.6 | -4.9 | -2.6 | -3.9 | -13.5 | -28.4 | -35.3 |
| music | -14.6 | -4.9 | -2.6 | -3.9 | -13.6 | -28.4 | -35.3 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -28.7 | -5.0 | -52.1 | -43.8 | -1.0 | -6.9 | -30.9 |

- Clock: file time = 0.9988 x game time + 0.058 s (sync clicks).

### race (83.4 s)

- Master: -14.0 LUFS (approx.), range 5.7 LU, sample peak -2.0 dBFS, true peak -1.9 dBTP, clipped samples 0, DC 0.051 %, left minus right 0.2 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.8 | -2.0 | -10.7 | -6.4 | -2.3 | -10.5 | -27.3 |
| music_pre | -21.2 | -6.0 | -5.6 | -3.9 | -5.5 | -15.1 | -22.8 |
| music | -22.9 | -6.0 | -4.3 | -4.4 | -6.2 | -15.8 | -23.6 |
| sfx | -20.9 | 0.0 | -9.7 | -7.5 | -2.5 | -8.3 | -24.8 |
| engine | -19.9 | -1.8 | -29.2 | -6.1 | -1.6 | -12.2 | -46.8 |
| ui | -29.2 | -3.4 | -35.6 | -7.9 | -1.2 | -11.0 | -30.5 |

- Clock: file time = 0.9857 x game time + -0.016 s (sync clicks).

- Racing (GO+3 s on): engine stem -19.3 dBFS, SFX stem -18.9 dBFS, music after ducking and fader -27.4 dBFS: music is -8.1 dB against the engine.
- Music ducking (stem after the music bed minus before): 0.0 dB on the grid, -3.4 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 337, 'median_cents': 13.4, 'within_60_cents_pct': 97.3, 'corr': 1.0}. Upshifts: {'upshifts': 11, 'median_rpm_drop_pct': 26.3}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro (burning) |  | -16.0 |  | -19.4 | 3.4 |
| light hit | -32.1 | -21.3 | 10.8 | -17.0 | -4.3 |
| heavy hit | -26.5 | -10.4 | 16.1 | -17.4 | 7.0 |
- Wind (SFX stem with the tyres gripping, no nitro, no event): -51.7 dBFS at 60-110 km/h, -24.5 dBFS above 170 km/h: it rises 27.2 dB with speed. Engine stem above 170 km/h: -19.3 dBFS.
- Tyres sliding (slip above 0.6, 729 frames): SFX stem -18.1 dBFS, 1.2 dB against the engine.
- Deepest music duck in any half second while racing: -12.1 dB; level swing over the race 12.1 dB.

### pursuit (35.3 s)

- Master: -14.3 LUFS (approx.), range 5.0 LU, sample peak -2.0 dBFS, true peak -2.0 dBTP, clipped samples 0, DC 0.01 %, left minus right 0.3 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -17.1 | -2.0 | -20.8 | -5.2 | -2.1 | -11.7 | -29.2 |
| music_pre | -22.3 | -10.0 | -16.2 | -3.8 | -2.7 | -16.6 | -24.5 |
| music | -23.2 | -10.2 | -15.9 | -3.8 | -2.7 | -16.6 | -24.6 |
| sfx | -26.0 | -3.4 | -14.7 | -9.3 | -2.0 | -6.8 | -23.9 |
| engine | -20.0 | -1.5 | -28.5 | -4.4 | -2.3 | -13.2 | -46.9 |
| ui | -23.6 | -4.9 | -34.4 | -6.8 | -1.3 | -13.5 | -29.7 |

- Clock: file time = 0.9854 x game time + -0.011 s (sync clicks).

- Racing (GO+3 s on): engine stem -20.0 dBFS, SFX stem -25.7 dBFS, music after ducking and fader -24.9 dBFS: music is -4.9 dB against the engine.
- Music ducking (stem after the music bed minus before): 0.0 dB on the grid, -0.8 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 151, 'median_cents': 7.0, 'within_60_cents_pct': 98.0, 'corr': 0.999}. Upshifts: {'upshifts': 3, 'median_rpm_drop_pct': 24.5}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro (burning) |  | -15.7 |  | -19.4 | 3.7 |
- Wind (SFX stem with the tyres gripping, no nitro, no event): -34.2 dBFS at 60-110 km/h, -23.7 dBFS above 170 km/h: it rises 10.5 dB with speed. Engine stem above 170 km/h: -20.0 dBFS.
- Tyres sliding (slip above 0.6, 378 frames): SFX stem -23.9 dBFS, -3.9 dB against the engine.
- Deepest music duck in any half second while racing: -8.5 dB; level swing over the race 8.5 dB.

Race against menu loudness: 2.8 LU.

Failing checks: race: light hit is masked (rises 10.8 dB over the bed, -4.3 dB against the engine); race: the music is ducked -12.1 dB while racing (limit -6); race: the music pumps (level swings 12.1 dB while racing); pursuit: the music is ducked -8.5 dB while racing (limit -6); pursuit: the music pumps (level swings 8.5 dB while racing)
