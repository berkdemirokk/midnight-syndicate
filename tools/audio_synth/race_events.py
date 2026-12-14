#!/usr/bin/env python3
"""The race's event sounds, rebuilt for a phone speaker (2026-12-14).

The old impacts and exhaust pops (audio_synth.py) carried 87 to 95 % of their energy under 300 Hz, where an iPhone plays
almost nothing, and the nitro loop was an even hiss. Same ids and lengths, new sound:
- impact_light: a panel tap: click, inharmonic sheet-metal modes 300..3000 Hz, a short thump under it.
- impact_heavy: a crash: crunch of many small breaks, lower modes, the thump, debris falling away.
- backfire_1..3: exhaust pops: a hard crack, a pipe ring at 180..420 Hz, a short tail.
- shift_crack (new): the 70 ms exhaust crack of an upshift under load, drier and brighter than a pop.
- nitro_ignite: 130 ms of intake hiss rising in pitch, then the burst: a falling thump and a wide whoof.
- nitro_loop: a deep broadband roar with slow turbulence, resonances at 130, 310 and 760 Hz, little hiss. Seamless.
All original synthesis (project-owned).

Run: py -3.10 tools/audio_synth/race_events.py   (writes game/assets/audio/sfx/*.wav, updates audio_manifest.json)
Run it after tools/audio_synth.py: that script still writes the old versions of the same files.
"""
import numpy as np

import wave4_sfx as base
from wave4_sfx import SR


def filt(x, lo, hi, order=2):
    """Band-pass with smooth skirts (circular: one-shots fade to zero at both ends)."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1.0 / SR), 1e-3)
    h = 1.0 / np.sqrt((1.0 + (lo / f) ** (2 * order)) * (1.0 + (f / hi) ** (2 * order)))
    return np.fft.irfft(np.fft.rfft(x) * h, n=len(x))


def axis(seconds):
    return np.arange(int(seconds * SR)) / SR


def unit(x):
    return x / (np.max(np.abs(x)) + 1e-12)


def burst(rng, t, lo, hi, attack, decay, at=0.0):
    u = t - at
    e = np.where(u >= 0.0, np.minimum(u / attack, 1.0) * np.exp(-np.maximum(u, 0.0) / decay), 0.0)
    return unit(filt(rng.standard_normal(len(t)), lo, hi)) * e


def modes(rng, t, freqs, decay):
    """Struck sheet metal: inharmonic partials, the high ones die first."""
    x = np.zeros(len(t))
    for f in freqs:
        x += rng.uniform(0.5, 1.0) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / (decay * (600.0 / f) ** 0.5))
    return unit(x)


def thump(t, f0, f1, fall, decay):
    return np.sin(2 * np.pi * (f1 * t + (f0 - f1) * fall * (1 - np.exp(-t / fall)))) * np.exp(-t / decay)


def finish(x, drive, peak=0.88, out_ms=25.0):
    """Saturate for density (a phone speaker needs level, not crest), fade the ends, no DC."""
    y = np.tanh(drive * unit(x)) / np.tanh(drive)
    y = filt(y, 45.0, 12000.0, 1)
    n = int(out_ms * SR / 1000.0)
    y[-n:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(n) / n)
    y[:22] *= np.arange(22) / 22.0
    return unit(y) * peak


def impact_light(rng):
    t = axis(0.45)
    x = 1.0 * burst(rng, t, 900, 7000, 0.0008, 0.03) + 1.2 * modes(rng, t, (310, 520, 790, 1180, 1730, 2450, 3020), 0.10)
    x += 0.35 * thump(t, 190, 95, 0.02, 0.05) + 1.2 * burst(rng, t, 500, 3500, 0.002, 0.07, 0.008)
    return finish(x, 3.2)


def impact_heavy(rng):
    t = axis(1.1)
    x = 1.8 * burst(rng, t, 400, 6000, 0.001, 0.12) + 1.2 * modes(rng, t, (265, 410, 640, 930, 1370, 2050), 0.16)
    x += 0.55 * thump(t, 130, 48, 0.04, 0.14)
    for _ in range(26):  # breaking parts: dense at first, thinning out
        at = min(rng.exponential(0.14), 0.75)
        x += rng.uniform(0.25, 0.7) * np.exp(-at / 0.3) * burst(rng, t, rng.uniform(700, 1500), rng.uniform(2500, 7000), 0.0006, rng.uniform(0.006, 0.02), at)
    return finish(x, 3.0, out_ms=90.0)


def pop(seconds, ring, decay):
    def make(rng):
        t = axis(seconds)
        x = 1.0 * burst(rng, t, 500, 4500, 0.0006, decay * 0.35) + 0.8 * burst(rng, t, 180, 1400, 0.002, decay)
        x += 0.8 * modes(rng, t, (ring, ring * 1.9, ring * 2.9, ring * 4.1), decay) + 0.4 * thump(t, 160, 70, 0.02, 0.05)
        return finish(x, 2.4)
    return make


def shift_crack(rng):
    t = axis(0.16)
    x = 1.0 * burst(rng, t, 900, 6000, 0.0005, 0.014) + 1.2 * burst(rng, t, 300, 2200, 0.001, 0.035)
    x += 0.6 * modes(rng, t, (240, 455, 720, 1150), 0.03)
    return finish(x, 2.6)


def nitro_ignite(rng):
    t = axis(1.1)
    at = 0.13
    sweep = np.clip(t / at, 0.0, 1.0)
    hiss = filt(rng.standard_normal(len(t)), 2500, 6000) * (1 - sweep) + filt(rng.standard_normal(len(t)), 5000, 11000) * sweep
    x = 0.45 * unit(hiss) * np.minimum(t / 0.02, 1.0) * np.where(t < at, 1.0, np.exp(-(t - at) / 0.05))
    u = np.maximum(t - at, 0.0)
    x += 0.5 * np.where(t >= at, thump(u, 170, 52, 0.06, 0.20), 0.0)
    x += 1.8 * burst(rng, t, 220, 2200, 0.006, 0.28, at) + 0.8 * burst(rng, t, 1200, 6000, 0.003, 0.12, at)
    return finish(x, 2.6, out_ms=250.0)


def nitro_loop(rng):
    n, f = base.N, np.maximum(base.F, 1e-3)
    h = base.hp(70.0) * base.lp(5500.0, 1) / np.sqrt(1.0 + (f / 420.0) ** 1.5)  # about -4.5 dB per octave above 420 Hz
    for fc, q, g in ((130.0, 2.5, 1.6), (310.0, 3.0, 1.3), (760.0, 2.5, 1.2)):
        h = h * (1.0 + g / (1.0 + ((f - fc) / (fc / q * 0.5)) ** 2))
    x = base.circ(rng.standard_normal(n), h)
    turb = base.circ(rng.standard_normal(n), base.lp(16.0))
    x = x / np.std(x) * (1.0 + 0.22 * np.tanh(turb / np.std(turb)))
    y = base.norm_rms(np.tanh(0.7 * x), 0.30)  # the level of the old loop, so CarAudio's gains keep their meaning
    return np.roll(y, -(int(np.argmin(np.abs(np.roll(y, -1) - y) + 0.5 * np.abs(y))) + 1))


FILES = {
    "impact_light": (impact_light, False, 201),
    "impact_heavy": (impact_heavy, False, 202),
    "backfire_1": (pop(0.30, 180.0, 0.040), False, 203),
    "backfire_2": (pop(0.35, 230.0, 0.048), False, 204),
    "backfire_3": (pop(0.40, 205.0, 0.058), False, 205),
    "shift_crack": (shift_crack, False, 206),
    "nitro_ignite": (nitro_ignite, False, 207),
    "nitro_loop": (nitro_loop, True, 208),
}

if __name__ == "__main__":
    base.main(FILES)
