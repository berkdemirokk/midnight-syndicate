### menu (32.5 s)

- Master: -15.8 LUFS (approx.), range 1.2 LU, sample peak -1.0 dBFS, true peak -0.1 dBTP, clipped samples 0, DC 0.021 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -15.7 | -1.0 | -3.4 | -3.1 | -12.9 | -31.2 | -44.6 |
| music_pre | -14.8 | -5.5 | -3.4 | -3.1 | -13.1 | -31.1 | -43.7 |
| music | -14.8 | -5.5 | -3.4 | -3.1 | -13.1 | -31.7 | -48.5 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -43.6 | -1.0 | -41.1 | -32.9 | -0.2 | -14.3 | -19.7 |

- Clock: file time = 1.0 x game time + 0.0 s (sync clicks).

### garage (16.6 s)

- Master: -14.3 LUFS (approx.), range 3.5 LU, sample peak -1.0 dBFS, true peak -0.5 dBTP, clipped samples 0, DC 0.033 %, left minus right -0.0 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -14.8 | -1.0 | -3.2 | -4.5 | -8.5 | -15.5 | -33.9 |
| music_pre | -14.5 | -4.9 | -2.6 | -3.9 | -13.6 | -28.1 | -34.8 |
| music | -14.5 | -4.9 | -2.6 | -3.9 | -13.7 | -28.2 | -34.8 |
| sfx | silent | |  |  |  |  |  | 
| engine | silent | |  |  |  |  |  | 
| ui | -24.7 | -1.0 | -52.1 | -43.8 | -1.0 | -6.9 | -30.9 |

- Clock: file time = 0.9925 x game time + 0.046 s (sync clicks).

### race (85.3 s)

- Master: -10.5 LUFS (approx.), range 7.6 LU, sample peak -1.0 dBFS, true peak 0.8 dBTP, clipped samples 0, DC 0.079 %, left minus right 0.1 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -13.8 | -1.0 | -10.8 | -6.8 | -2.5 | -9.2 | -15.7 |
| music_pre | -16.2 | -3.5 | -7.1 | -3.8 | -4.6 | -14.4 | -23.3 |
| music | -19.9 | -3.6 | -5.5 | -4.1 | -5.3 | -15.3 | -24.1 |
| sfx | -17.8 | 0.0 | -11.4 | -8.2 | -2.7 | -7.3 | -13.0 |
| engine | -24.3 | -7.6 | -29.5 | -5.2 | -2.0 | -11.9 | -44.2 |
| ui | -21.5 | 0.0 | -36.4 | -8.7 | -1.0 | -11.6 | -31.6 |

- Clock: file time = 0.9817 x game time + 0.079 s (sync clicks).

- Racing (GO+3 s on): engine stem -23.6 dBFS, SFX stem -16.3 dBFS, music after ducking and fader -23.8 dBFS: music is -0.2 dB against the engine.
- Music ducking (stem after the compressor minus before): 0.0 dB on the grid, -5.6 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 348, 'median_cents': 11.7, 'within_60_cents_pct': 96.6, 'corr': 0.999}. Upshifts: {'upshifts': 13, 'median_rpm_drop_pct': 26.5}.

| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |
|---|---|---|---|---|---|
| nitro | -21.8 | -13.1 | 8.7 | -26.0 | 12.9 |
| light hit | -44.5 | -31.5 | 13.0 | -23.7 | -7.8 |
| heavy hit | -33.1 | -15.8 | 17.3 | -26.9 | 11.1 |
| tyre slide | -26.3 | -14.2 | 12.1 | -23.5 | 9.3 |
- Deepest music duck in any half second while racing: -23.8 dB.

### pursuit (35.1 s)

- Master: -10.4 LUFS (approx.), range 7.6 LU, sample peak -1.0 dBFS, true peak 0.3 dBTP, clipped samples 0, DC 0.028 %, left minus right 0.2 dB, silent gaps of 0.5 s and more: none

| stem | RMS dBFS | peak dBFS | sub | low | mid | high | air |
|---|---|---|---|---|---|---|---|
| master | -13.5 | -1.0 | -19.2 | -6.6 | -1.7 | -11.1 | -19.9 |
| music_pre | -16.2 | -4.0 | -16.2 | -4.1 | -2.6 | -15.5 | -23.9 |
| music | -18.6 | -4.0 | -15.0 | -4.2 | -2.5 | -15.1 | -23.9 |
| sfx | -22.0 | -0.3 | -14.9 | -10.2 | -2.1 | -6.9 | -13.3 |
| engine | -23.3 | -2.4 | -29.6 | -3.5 | -2.9 | -13.8 | -43.8 |
| ui | -17.8 | -0.9 | -36.2 | -8.6 | -1.0 | -12.4 | -31.5 |

- Clock: file time = 0.98 x game time + -0.009 s (sync clicks).

- Racing (GO+3 s on): engine stem -23.2 dBFS, SFX stem -21.7 dBFS, music after ducking and fader -20.8 dBFS: music is 2.4 dB against the engine.
- Music ducking (stem after the compressor minus before): 0.0 dB on the grid, -2.7 dB while racing.
- Engine pitch against logged rpm (8 cylinders): {'frames': 152, 'median_cents': 14.2, 'within_60_cents_pct': 86.2, 'corr': 0.996}. Upshifts: {'upshifts': 3, 'median_rpm_drop_pct': 24.5}.
- Deepest music duck in any half second while racing: -18.3 dB.

Race against menu loudness: 5.3 LU.

Failing checks: menu: true peak -0.1 dBTP (limit -1); garage: true peak -0.5 dBTP (limit -1); race: true peak 0.8 dBTP (limit -1); race: music is not under the engine at speed (-0.2 dB against it); race: the effects bed is 7.3 dB above the engine over the race; race: the music pumps (ducked -23.8 dB by the effects bus); pursuit: true peak 0.3 dBTP (limit -1); pursuit: music is not under the engine at speed (2.4 dB against it); pursuit: the music pumps (ducked -18.3 dB by the effects bus); the race is 5.3 LU away from the menu (limit 4)
