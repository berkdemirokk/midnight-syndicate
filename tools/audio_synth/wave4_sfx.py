#!/usr/bin/env python3
"""Wave 4 vehicle sounds the game drives by physics state: turbo whistle, gear clunk, tyre scrub, road roll, tyre squeal, air rush.

- turbo_whistle_loop: a whistle tone with a weak second harmonic, a little air and a slow flutter. CarAudio plays it
  at pitch 0.5..2.2 by boost, so the base tone (2400 Hz) sweeps about 1.2..5.3 kHz and the level follows boost.
- shift_clunk: gearbox engagement: a low thump plus a short metallic click and a ring of the driveline.
- tyre_scrub_loop: the grit of a tyre sliding: band-passed noise with a stick-slip flutter. It carries the drift range
  under the squeal.
- road_noise_loop: tyre and asphalt roll noise: low-passed noise with a soft hum. Level and pitch follow speed.

All are original synthesis (project-owned). Every loop holds a whole number of cycles of each tone and flutter, and
the noise is built circularly (FFT products), so the loops are seamless.

Run: py -3.10 tools/audio_synth/wave4_sfx.py   (writes game/assets/audio/sfx/*.wav, updates audio_manifest.json)
"""
import hashlib
import json
import os
import struct

import numpy as np

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
SFX = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio", "sfx"))
MANIFEST = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio", "audio_manifest.json"))
LOOP_S = 2
N = SR * LOOP_S
F = np.fft.rfftfreq(N, 1.0 / SR)


def lp(fc, order=2):
    return 1.0 / np.sqrt(1.0 + (F / fc) ** (2 * order))


def hp(fc, order=2):
    return 1.0 / np.sqrt(1.0 + (fc / np.maximum(F, 1e-3)) ** (2 * order))


def circ(x, h):
    return np.fft.irfft(np.fft.rfft(x) * h, n=len(x))


def norm_rms(x, rms):
    x = x - x.mean()
    return x * (rms / float(np.sqrt(np.mean(x * x))))


def write_wav(path, x, loop):
    pcm = np.clip(np.round(x * 32767.0), -32767, 32767).astype("<i2").tobytes()
    body = b"WAVE" + b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, SR, SR * 2, 2, 16)
    body += b"data" + struct.pack("<I", len(pcm)) + pcm
    if loop:
        smpl = struct.pack("<IIIIIIIII", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0)
        smpl += struct.pack("<IIIIII", 0, 0, 0, len(x) - 1, 0, 0)
        body += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", len(body)) + body)


def turbo_whistle(rng):
    t = np.arange(N) / SR
    flutter = 0.015 * np.sin(2 * np.pi * 3.0 * t) + 0.008 * np.sin(2 * np.pi * 7.0 * t + 1.0)  # 6 and 14 cycles in 2 s
    ph = 2 * np.pi * 2400.0 * t + 40.0 * flutter  # 2400 Hz is 4800 whole cycles: periodic
    tone = np.sin(ph) + 0.22 * np.sin(2 * ph + 0.6) + 0.06 * np.sin(3 * ph + 1.3)
    air = circ(rng.standard_normal(N), hp(1800.0) * lp(6500.0))
    air = air / np.std(air) * 0.10
    am = 1.0 + 0.10 * np.sin(2 * np.pi * 5.0 * t + 2.0)
    return norm_rms(tone * am + air, 0.12)


def shift_clunk(rng):
    """2026-12-15: a phone speaker does not play below about 250 Hz and 98 % of the old thud sat under 150 Hz. Now a short
    metallic thud: a sharp click, four decaying driveline partials between 420 and 2100 Hz and only a small low knock."""
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    knock = np.sin(2 * np.pi * (200.0 + 90.0 * np.exp(-t / 0.015)) * t) * np.exp(-t / 0.022) * 0.45
    h = np.fft.rfftfreq(n, 1.0 / SR)
    band = (1.0 / np.sqrt(1.0 + ((h - 2400.0) / 1500.0) ** 4)) * (1.0 / np.sqrt(1.0 + (900.0 / np.maximum(h, 1.0)) ** 4))
    click = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * band, n=n) * np.exp(-t / 0.005)
    click = click / (np.max(np.abs(click)) + 1e-9)
    ring = np.zeros(n)
    for f, a, tau, ph in ((430.0, 0.55, 0.045, 0.0), (760.0, 0.5, 0.035, 0.7), (1310.0, 0.4, 0.028, 1.9), (2100.0, 0.22, 0.018, 0.3)):
        ring += a * np.sin(2 * np.pi * f * t + ph) * np.exp(-t / tau)
    x = knock + 0.9 * click + ring
    x *= np.minimum(1.0, t / 0.0006)  # no click at the first sample
    x *= np.minimum(1.0, (n - 1 - np.arange(n)) / (0.02 * SR))
    return x / np.max(np.abs(x)) * 0.8


def tyre_scrub(rng):
    t = np.arange(N) / SR
    g = circ(rng.standard_normal(N), hp(450.0) * lp(3600.0, 2))
    stick = 0.55 + 0.45 * np.sin(2 * np.pi * 46.0 * t + 0.7 * np.sin(2 * np.pi * 3.0 * t))  # 92 cycles: stick-slip
    rough = circ(rng.standard_normal(N), lp(30.0, 2))
    rough = rough / np.std(rough)
    x = norm_rms(g * stick * (1.0 + 0.25 * np.tanh(rough)), 0.15)
    return np.tanh(x / 0.5) * 0.5  # grit has a high crest factor: soft-limit it under full scale


def road_noise(rng):
    t = np.arange(N) / SR
    n = circ(rng.standard_normal(N), lp(700.0, 2) * hp(35.0, 2))
    n += 0.5 * circ(rng.standard_normal(N), lp(2400.0, 1) * hp(900.0, 1)) * 0.5
    hum = 0.35 * np.sin(2 * np.pi * 168.0 * t) + 0.2 * np.sin(2 * np.pi * 224.0 * t + 1.0)
    breath = 1.0 + 0.12 * np.sin(2 * np.pi * 2.0 * t)
    return norm_rms((n / np.std(n) + hum) * breath, 0.14)


def tyre_squeal(rng):
    """The wheel voices' squeal, 1.5 s. 2026-12-15: rebuilt with the old recipe (three wobbling tones of whole cycles, grit)
    but a circular noise, so the join is not a step (the old loop had a join 4.6 times the local step and a 1.5 dB jump)."""
    n = int(1.5 * SR)
    i = np.arange(n)
    out = np.zeros(n)
    for cyc, mod, amp in ((1800, 9, 1.0), (2715, 15, 0.6), (3600, 21, 0.35)):
        out += amp * np.sin(2 * np.pi * cyc * i / n + 2.2 * np.sin(2 * np.pi * mod * i / n))
    out = np.tanh(out / np.max(np.abs(out)) * 3.0) / np.tanh(3.0)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    g = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * (1.0 / np.sqrt(1.0 + (1500.0 / np.maximum(f, 1e-3)) ** 4)) * (1.0 / np.sqrt(1.0 + (f / 5500.0) ** 4)), n=n)
    g = g / np.max(np.abs(g))
    x = (out * 0.9 + g * 0.35) * (0.75 + 0.25 * np.sin(2 * np.pi * 7 * i / n + 1.0))
    x = x / np.max(np.abs(x)) * 0.89
    # The loop is periodic, so any rotation joins cleanly; start it where the step at the join is an average one and the
    # level on both sides is the same (the tick of the old file was a join at a steep point of the waveform).
    d = np.abs(np.diff(x))
    med = float(np.median(d))
    best, best_s = 0, 1e9
    for k in range(1500, n - 1500, 7):
        before = np.sqrt(np.mean(x[k - 1500:k] ** 2))
        after = np.sqrt(np.mean(x[k:k + 1500] ** 2))
        score = abs(d[k - 1] - med) / med + 6.0 * abs(before - after) / (before + after)
        if score < best_s:
            best, best_s = k, score
    return np.roll(x, -best)


def air_loop(rng):
    """Air rush for CarAudio's air voice: 2 s of band-limited noise (600 Hz to 6 kHz, tilted down 3 dB per octave) with a
    slow gust of whole cycles. Built circularly, so it loops without a seam. A phone speaker plays this; the old wind
    file is a 300 to 600 Hz drone."""
    t = np.arange(N) / SR
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(N)) * hp(600.0, 2) * lp(6000.0, 2) / np.sqrt(np.maximum(F, 100.0) / 600.0), n=N)
    gust = 1.0 + 0.18 * np.sin(2 * np.pi * 1.0 * t + 0.4) + 0.08 * np.sin(2 * np.pi * 3.0 * t + 1.1)
    return norm_rms(x * gust, 0.14)


FILES = {
    "turbo_whistle_loop": (turbo_whistle, True, 101),
    "shift_clunk": (shift_clunk, False, 102),
    "tyre_scrub_loop": (tyre_scrub, True, 103),
    "road_noise_loop": (road_noise, True, 104),
    "tyre_squeal_loop": (tyre_squeal, True, 105),
    "air_loop": (air_loop, True, 106),
}


def main(files=FILES):
    with open(MANIFEST) as f:
        man = json.load(f)
    for name, (fn, loop, seed) in files.items():
        x = fn(np.random.default_rng(seed))
        peak = float(np.max(np.abs(x)))
        assert peak < 0.98, f"{name} peak {peak}"
        path = os.path.join(SFX, name + ".wav")
        write_wav(path, x, loop)
        raw = open(path, "rb").read()
        man["files"][name] = {
            "bytes": len(raw), "channels": 1, "frames": len(x), "loop": loop,
            "path": f"res://assets/audio/sfx/{name}.wav", "sample_rate": SR, "seconds": round(len(x) / SR, 2),
            "sha256": hashlib.sha256(raw).hexdigest(),
        }
        print(f"{name}: {len(raw)} bytes, peak {peak:.3f}, rms {float(np.sqrt(np.mean(x * x))):.3f}, seam {abs(float(x[0] - x[-1])):.4f}")
    with open(MANIFEST, "w") as f:
        json.dump(man, f, indent=1, sort_keys=True)
        f.write("\n")


if __name__ == "__main__":
    main()
