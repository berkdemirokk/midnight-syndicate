# The sound of the race, before and after (2026-12-14)

Measured from the real mix (`--capture=audio_mix`, same Ortakoy race, autopilot, starter car Kagero, V8), not listened to by anyone.
The recorder now logs the mixer's own clock: the old report was up to 3 s out of step, so its event and pitch numbers were partly noise. BEFORE is the old game measured with the new clock.

| race, 70 s | before | after |
|---|---|---|
| engine note against the rev counter: median error / frames within 60 cents | 62 cents / 50 % | 7 cents / 98 % |
| the same, car without gear ratios (four cylinders) / pursuit | not recorded / 118 cents, 43 % (old report) | 7 cents, 98 % / 6 cents, 99 % |
| engine above 350 Hz (what a phone speaker plays) | -30.1 dBFS | -25.6 dBFS |
| full throttle against lift-off: level / brightness (centroid) | +5.6 dB / 226 and 165 Hz | +5.4 dB / 599 and 366 Hz |
| nitro burning against the engine | -0.3 dB | +4.9 dB |
| light hit / heavy hit, best 100 ms, against the engine | -2.7 / +15.5 dB | +8.6 / +17.6 dB |
| wind and road at 100-130 / 160-190 km/h | -27.4 / -23.5 dBFS | -31.8 / -26.4 dBFS (grows 5.4 dB, was 3.9) |
| music against the engine | -8.3 dB, ducked 5 dB all race | -4.6 dB (recorded at -6.1, then that track +1.5 dB), ducked only for moments |
| loudness / true peak / clipped samples | -15.9 LUFS / -1.9 dBTP / 0 | -15.4 LUFS / -1.9 dBTP / 0 |

Around one event (dBFS in 50 ms windows, from the event): upshift, mean of 5, engine stem at -0.10, -0.05, 0, +0.05, +0.10, +0.15, +0.20, +0.25 s:
before -27.1 -29.7 -28.2 -27.3 -26.1 -25.9 -24.7 -22.5 (no clear shift), after -20.2 -19.6 -25.1 -25.7 -25.7 -23.9 -21.1 -20.5, with the exhaust crack at -14.7 in the gap.
Nitro, SFX stem at -0.05, +0.10, +0.25, +0.40, +0.55, +0.70, +1.0 s: before -15 -18 -21 -22 -22 -21 -25, after -30 -14 (hiss) -12 (burst) -16 -18 -20 -21.

Why: the V8 loops had under 3 % of their energy on the engine's orders, the rest was rumble that did not move with the rpm. `engine_tone.py` puts the recorded grain on exact order lines (V8, four, V6).
The 33 cars without gear ratios dropped to idle at every upshift, in the sound and on the rev counter; they now fall by the gear ratio.
Pops and impacts sat under 300 Hz, where a phone plays little: rebuilt in `race_events.py`. Voices per car are unchanged; menu -16.8 and garage -16.2 LUFS, code untouched.
Still weak: nobody has listened; the timbre is a hybrid of recording and synthesis; 4 engine families for 34 cars; loudness is 0.5 LU up.
