#!/usr/bin/env python3
"""Gives the recorded engine loops a note (2026-12-14).

The loops of engine_real.py have the grain of a real engine but no pitch of their own: in the V8 loops under 3 % of the
energy sits on the engine's orders, the rest is rumble at 60..150 Hz that stays where it is when the rpm changes. In the
game the note did not follow the rev counter, and a phone speaker (nothing under about 250 Hz) played almost no engine.

Every loop is rebuilt as
- the engine's orders (multiples of rpm / 120, the 720 degree cycle) as exact lines. Phases come from the firing model
  (assets/audio/engine, engine_layers.py); levels follow a slope close to the one measured on the real V8
  (data/engine_character.json), firing harmonics strongest, the half orders below them per family (a V8 burbles, a V6
  is smooth). The same order has the same level and colour in all six bands, so a crossfade does not change the car.
- the recorded loop on top: its grain above 300 Hz opens with every firing, its rumble stays 11 dB under the note.
- a cycle-to-cycle level wander, so the lines breathe like combustion instead of droning.
On load: bright, with combustion rasp and saturation. Off load: duller (4 dB per octave above 500 Hz), no rasp.

Run: py -3.10 tools/audio_synth/engine_tone.py --real <dir>
<dir> holds the engine_real.py loops, NOT the output of this script (it would stack). They are in git:
  git archive eb672fc9f game/assets/audio/engine_real | tar -x -C <dir>   then  --real <dir>/game/assets/audio/engine_real
Writes game/assets/audio/engine_real/<v8|i4|v6>_b<1..6>_<on|off>.wav (44.1 kHz mono, 2.0 s, seamless).
"""
import argparse
import os
import wave

import numpy as np

from engine_layers import ENGINES, FREQS, N, REF_RPM, SR, circ_filter, finish, highpass, lowpass, seam_step, write_wav

HERE = os.path.dirname(os.path.abspath(__file__))
AUDIO = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio"))
OFF_RMS = 0.92  # off-load loops sit this much under the on-load ones, as engine_real.py writes them
# dB of the orders that are not firing harmonics: {divisor of the order: level}, first match wins, 1 = every other order
ORDERS = {
    "v8": {8: 0.0, 4: -5.0, 2: -9.0, 1: -14.0},
    "i4": {4: 0.0, 2: -11.0, 1: -19.0},
    "v6": {6: 0.0, 3: -12.0, 1: -20.0},
}
WANDER = {"v8": 0.20, "i4": 0.13, "v6": 0.11}
SPREAD_DB = 2.0  # fixed per-order colour, so the line levels are not a ruler-straight synth slope


def load(path):
    with wave.open(path) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768.0
    assert len(x) == N, path
    return x


def slope(f, on):
    """Line level in dB over frequency (reference 150 Hz)."""
    o = np.log2(np.maximum(f, 1.0) / 150.0)
    o1, o2 = np.log2(500.0 / 150.0), np.log2(2500.0 / 150.0)
    s = (-3.0, -6.0, -11.0) if on else (-6.0, -10.0, -15.0)
    d = s[0] * np.clip(o, 0.0, o1) + s[1] * np.clip(o - o1, 0.0, o2 - o1) + s[2] * np.maximum(o - o2, 0.0)
    return d + 6.0 * np.minimum(o + 0.6, 0.0)  # below 100 Hz it falls away: a phone cannot play it


def unit(x):
    return x / (float(np.sqrt(np.mean(x * x))) + 1e-12)


def build(eng, band, on, real, synth, colour, rng):
    rpm = REF_RPM[band]
    nf = len(ENGINES[eng]["fire"])
    step = rpm // 60  # bins between two orders: rpm / 120 Hz on the 0.5 Hz grid
    S = np.fft.rfft(synth)
    X = np.zeros(len(FREQS), complex)
    for k in range(1, int(9000.0 / (rpm / 120.0)) + 1):
        level = next(v for d, v in ORDERS[eng].items() if k % d == 0)
        db = level + slope(k * rpm / 120.0, on) + colour[k % len(colour)]
        X[k * step] = 10 ** (db / 20.0) * np.exp(1j * np.angle(S[k * step]))
    tone = unit(np.fft.irfft(X, n=N))
    wander = unit(circ_filter(rng.standard_normal(N), lowpass(rpm / 240.0, 2)))
    tone *= 1.0 + WANDER[eng] * (1.0 if on else 1.4) * np.tanh(wander)

    env = np.zeros(N)  # opens with every firing
    t = np.arange(int(min(120.0 / rpm / nf * 3.0, 0.02) * SR)) / SR
    for c in range(rpm // 60):
        for a in ENGINES[eng]["fire"]:
            env[(int((c + a / 720.0) * 120.0 / rpm * SR) + np.arange(len(t))) % N] += np.exp(-t / 0.0022)
    gate = 0.35 + 0.65 * env / env.max()
    grain = unit(circ_filter(real, highpass(300.0, 2)) * gate)
    rumble = unit(circ_filter(real, lowpass(300.0, 2) * highpass(45.0, 2)))
    hi = band / 5.0
    out = tone + rumble * 10 ** (-11.0 / 20.0) + grain * 10 ** ((-10.0 if on else -14.0) / 20.0)
    if on:
        rasp = unit(circ_filter(rng.standard_normal(N), highpass(900.0, 2) * lowpass(4200.0, 2)) * gate)
        out += rasp * 10 ** ((-17.0 + 5.0 * hi) / 20.0)
        out = np.tanh(0.45 * unit(out)) / 0.45
    out = circ_filter(out, lowpass(8000.0, 2))
    return finish(out - out.mean()) * (1.0 if on else OFF_RMS)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--real", required=True)
    ap.add_argument("--out", default=os.path.join(AUDIO, "engine_real"))
    a = ap.parse_args()
    for ei, eng in enumerate(ORDERS):
        colour = np.random.default_rng(500 + ei).uniform(-SPREAD_DB, SPREAD_DB, 97)
        for band in range(len(REF_RPM)):
            for load_name in ("on", "off"):
                name = f"{eng}_b{band + 1}_{load_name}.wav"
                y = build(eng, band, load_name == "on", load(os.path.join(a.real, name)), load(os.path.join(AUDIO, "engine", name)),
                          colour, np.random.default_rng(20261214 + ei * 100 + band * 10 + (load_name == "on")))
                d = np.abs(np.roll(y, -1) - y) + 0.5 * np.abs(y)
                y = np.roll(y, -(int(np.argmin(d)) + 1))  # circular: start where the wave is quiet and flat
                peak = float(np.max(np.abs(y)))
                assert peak < 0.89 and seam_step(y) < 1.0, (name, peak, seam_step(y))
                write_wav(os.path.join(a.out, name), y)
                print(f"{name}: peak {peak:.3f}, rms {float(np.sqrt(np.mean(y * y))):.4f}")


if __name__ == "__main__":
    main()
