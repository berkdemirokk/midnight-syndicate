### menu (33.0 s)

- Master: -16.8 LUFS (approx.), range 1.4 LU, sample peak -4.3 dBFS, true peak -4.1 dBTP, clipped samples 0, DC 0.017 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.8 | -4.3 | -3.4 | -3.1 | -13.0 | -30.9 | -42.9 |
| music_pre | -14.8 | -5.5 | -3.4 | -3.1 | -13.0 | -31.1 | -43.7 |
| music | -14.8 | -5.5 | -3.4 | -3.1 | -13.1 | -31.1 | -43.7 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -47.7 | -5.0 | -41.1 | -32.9 | -0.2 | -14.3 | -19.7 |

- Clock: file time = 1.0 x game time + 0.0 s (sync clicks).

### garage (16.7 s)

- Master: -16.1 LUFS (approx.), range 2.0 LU, sample peak -2.1 dBFS, true peak -2.1 dBTP, clipped samples 0, DC 0.029 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -16.2 | -2.1 | -2.8 | -4.3 | -10.6 | -18.8 | -34.9 |
| music_pre | -14.6 | -4.9 | -2.6 | -3.9 | -13.6 | -28.5 | -35.4 |
| music | -14.5 | -4.9 | -2.6 | -4.0 | -13.6 | -28.5 | -35.3 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -28.8 | -5.0 | -52.1 | -43.8 | -1.0 | -6.9 | -30.9 |

- Clock: file time = 0.9983 x game time + 0.045 s (sync clicks).

### race (83.3 s)

- Master: -14.6 LUFS (approx.), range 4.4 LU, sample peak -2.0 dBFS, true peak -1.9 dBTP, clipped samples 0, DC 0.021 %, left minus right 0.1 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -17.3 | -2.0 | -10.7 | -6.5 | -2.1 | -11.1 | -27.6 |
| music_pre | -21.7 | -5.5 | -4.7 | -3.8 | -6.9 | -15.9 | -18.7 |
| music | -23.9 | -5.5 | -4.4 | -3.5 | -7.8 | -17.2 | -20.0 |
| sfx | -21.8 | 0.0 | -8.7 | -7.1 | -2.6 | -9.3 | -29.1 |
| engine | -19.7 | 0.0 | -29.4 | -6.3 | -1.5 | -12.1 | -35.6 |
| ui | -29.2 | -3.3 | -35.6 | -7.9 | -1.2 | -11.0 | -30.5 |

- Clock: file time = 0.9764 x game time + 0.062 s (sync clicks).

- Racing (GO+3 s on): engine stem -18.7 dBFS, SFX stem -20.2 dBFS, music after ducking and fader -29.1 dBFS: music is -10.4 dB against the engine.
- Music ducking (stem after the compressor minus before): -0.9 dB on the grid, -4.5 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 335, 'median_cents': 19.2, 'within_60_cents_pct': 84.8, 'corr': 0.998}. Upshifts: {'upshifts': 11, 'median_rpm_drop_pct': 26.0}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro | -24.2 | -22.9 | 1.3 | -22.1 | -0.8 |
| light hit | -18.0 | -16.7 | 1.3 | -19.7 | 3.0 |
| heavy hit | -16.5 | -12.8 | 3.7 | -18.1 | 5.3 |
| tyre slide | -41.3 | -20.1 | 21.2 | -18.1 | -2.0 |
- Wind (SFX stem with the tyres gripping, no nitro, no event): -48.4 dBFS at 60-110 km/h, -24.7 dBFS above 170 km/h: it rises 23.7 dB with speed. Engine stem above 170 km/h: -18.7 dBFS.
- Tyres sliding (slip above 0.6, 675 frames): SFX stem -20.1 dBFS, -1.4 dB against the engine.
- Deepest music duck in any half second while racing: -20.2 dB.

### pursuit (35.0 s)

- Master: -14.4 LUFS (approx.), range 4.7 LU, sample peak -2.0 dBFS, true peak -2.0 dBTP, clipped samples 0, DC 0.009 %, left minus right 0.2 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -17.2 | -2.0 | -21.2 | -5.4 | -2.0 | -12.0 | -29.4 |
| music_pre | -22.3 | -10.0 | -16.6 | -4.1 | -2.5 | -16.5 | -23.1 |
| music | -23.9 | -10.1 | -16.0 | -4.3 | -2.4 | -16.6 | -22.5 |
| sfx | -26.5 | -4.3 | -14.5 | -9.3 | -2.0 | -6.9 | -25.0 |
| engine | -19.8 | -1.8 | -28.7 | -4.7 | -2.1 | -13.2 | -47.3 |
| ui | -23.6 | -4.9 | -34.4 | -6.8 | -1.3 | -13.5 | -29.7 |

- Clock: file time = 0.98 x game time + 0.003 s (sync clicks).

- Racing (GO+3 s on): engine stem -19.8 dBFS, SFX stem -26.2 dBFS, music after ducking and fader -25.7 dBFS: music is -5.9 dB against the engine.
- Music ducking (stem after the compressor minus before): 0.2 dB on the grid, -1.6 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 150, 'median_cents': 13.5, 'within_60_cents_pct': 93.3, 'corr': 0.999}. Upshifts: {'upshifts': 3, 'median_rpm_drop_pct': 24.5}.
- Wind (SFX stem with the tyres gripping, no nitro, no event): -34.5 dBFS at 60-110 km/h, -24.0 dBFS above 170 km/h: it rises 10.5 dB with speed. Engine stem above 170 km/h: -19.8 dBFS.
- Tyres sliding (slip above 0.6, 373 frames): SFX stem -24.2 dBFS, -4.4 dB against the engine.
- Deepest music duck in any half second while racing: -13.1 dB.

Race against menu loudness: 2.2 LU.

Failing checks: race: the music pumps (ducked -20.2 dB by the effects bus); pursuit: the music pumps (ducked -13.1 dB by the effects bus)
