#!/usr/bin/env python3
"""World sounds the city around the player makes: two district beds, a civilian engine hum and a horn (2026-12-15).

- city_bed_water: 8 s loop for the Bosphorus districts: water lapping at a quay (band-passed noise swelling about once a
  second), a far wash of traffic across the water, a light wind, three gull cries placed inside the loop.
- city_bed_street: 8 s loop for dense streets: a low traffic wash plus a crowd murmur (five voices of noise shaped by
  vowel-like bands and a syllable rhythm).
- traffic_hum_loop: 1 s loop of a civilian four-cylinder at cruise (80 Hz base, whole cycles): the partials between 240 and
  900 Hz carry it, because a phone speaker plays nothing under about 250 Hz. WorldAudio plays it at a pitch by the car's speed.
- car_horn: 0.45 s two-tone horn, about 420 and 500 Hz, with the odd harmonics a real horn has.

Original synthesis, no downloads. Every loop is built circularly (FFT filters, whole cycles), so it loops without a seam.
22.05 kHz mono: the beds are heard under the engine, nothing above 8 kHz matters.

Run: py -3.10 tools/audio_synth/world_sfx.py   (writes game/assets/audio/sfx/*.wav, updates audio_manifest.json)
"""
import hashlib
import json
import os
import struct

import numpy as np

SR = 22050
HERE = os.path.dirname(os.path.abspath(__file__))
SFX = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio", "sfx"))
MANIFEST = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio", "audio_manifest.json"))
BED_S = 8


def freqs(n):
    return np.fft.rfftfreq(n, 1.0 / SR)


def lp(n, fc, order=2):
    return 1.0 / np.sqrt(1.0 + (freqs(n) / fc) ** (2 * order))


def hp(n, fc, order=2):
    return 1.0 / np.sqrt(1.0 + (fc / np.maximum(freqs(n), 1e-3)) ** (2 * order))


def band(n, fc, width, order=2):
    return 1.0 / np.sqrt(1.0 + ((freqs(n) - fc) / width) ** (2 * order))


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


def slow_env(rng, n, lo_hz, hi_hz, depth):
    """Smooth random gain around 1 that is periodic over n samples (low-passed circular noise)."""
    e = circ(rng.standard_normal(n), band(n, (lo_hz + hi_hz) * 0.5, (hi_hz - lo_hz) * 0.5))
    e = e / np.std(e)
    return np.clip(1.0 + depth * e, 0.05, None)


def gull(n, start, dur, f0, f1, amp, rng):
    """One cry: a falling, vibrato-ed tone with a second harmonic and an airy edge, fully inside the loop."""
    m = int(dur * SR)
    t = np.arange(m) / SR
    f = f0 + (f1 - f0) * (t / dur) ** 0.8 + 70.0 * np.sin(2 * np.pi * 28.0 * t)
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.45 * np.sin(2 * ph + 0.4) + 0.2 * np.sin(3 * ph)
    env = np.minimum(1.0, t / 0.04) * np.exp(-3.0 * t / dur) * np.minimum(1.0, (dur - t) / 0.06)
    cry = tone * env * (1.0 + 0.2 * rng.standard_normal(m) * 0.3)
    out = np.zeros(n)
    s = int(start * SR)
    out[s:s + m] = cry * amp
    return out


def city_bed_water(rng):
    n = BED_S * SR
    t = np.arange(n) / SR
    lap = circ(rng.standard_normal(n), band(n, 800.0, 700.0))
    lap = lap / np.std(lap) * slow_env(rng, n, 0.5, 1.4, 0.55)
    far = circ(rng.standard_normal(n), lp(n, 260.0, 2) * hp(n, 60.0, 2))
    far = far / np.std(far) * 0.7 * slow_env(rng, n, 0.1, 0.4, 0.35)
    wind = circ(rng.standard_normal(n), band(n, 1800.0, 1100.0))
    wind = wind / np.std(wind) * 0.22 * (1.0 + 0.4 * np.sin(2 * np.pi * 3.0 * t / BED_S + 1.0))
    # a few far cars across the water: a soft swell of mid noise, each inside the loop
    cars = np.zeros(n)
    for c, w in ((2.2, 0.7), (5.0, 0.8)):
        env = np.exp(-0.5 * ((t - c) / w) ** 2)
        cars += env * circ(rng.standard_normal(n), band(n, 650.0, 350.0)) / 3.0
    x = lap * 0.55 + far * 0.55 + wind + cars * 0.4
    x = x / np.std(x)
    gulls = gull(n, 1.2, 0.7, 2500.0, 1700.0, 0.55, rng) + gull(n, 3.9, 0.55, 2700.0, 2000.0, 0.4, rng) + gull(n, 6.1, 0.8, 2300.0, 1500.0, 0.5, rng)
    return norm_rms(x + gulls, 0.12)


def city_bed_street(rng):
    n = BED_S * SR
    wash = circ(rng.standard_normal(n), lp(n, 420.0, 2) * hp(n, 70.0, 2))
    wash = wash / np.std(wash) * slow_env(rng, n, 0.1, 0.5, 0.25)
    babble = np.zeros(n)
    for fc, w in ((500.0, 160.0), (900.0, 260.0), (1500.0, 380.0), (2400.0, 500.0)):
        for _ in range(2):
            v = circ(rng.standard_normal(n), band(n, fc * rng.uniform(0.85, 1.15), w))
            v = v / np.std(v)
            syll = np.clip(slow_env(rng, n, 2.0, 5.0, 0.9) - 0.4, 0.0, None)  # syllables with gaps between
            babble += v * syll * slow_env(rng, n, 0.15, 0.6, 0.4)
    hum = 0.25 * np.sin(2 * np.pi * 100.0 * np.arange(n) / SR) * (1.0 + 0.3 * np.sin(2 * np.pi * 2.0 * np.arange(n) / n * 4))
    x = wash * 0.5 + babble / np.std(babble) * 0.9 + hum
    return norm_rms(x, 0.12)


def traffic_hum(rng):
    n = SR  # 1 s: base 80 Hz is 80 whole cycles
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k in range(1, 15):
        w = (1.0 / k ** 0.7) * (0.35 if k <= 2 else 1.0) * (1.4 if 3 <= k <= 8 else 1.0)  # strong where a phone speaker plays
        out += w * np.sin(2 * np.pi * 80.0 * k * t + rng.uniform(0, 6.28)) * (1.0 + 0.12 * np.sin(2 * np.pi * (k % 5 + 1) * t + k))
    out *= 1.0 + 0.18 * np.sin(2 * np.pi * 40.0 * t)  # combustion pulse, 40 whole cycles
    rush = circ(rng.standard_normal(n), band(n, 700.0, 500.0))
    out = out / np.std(out) + 0.35 * rush / np.std(rush)
    return norm_rms(out, 0.15)


def car_horn(rng):
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f, a in ((420.0, 1.0), (500.0, 0.9)):
        for k, wk in ((1, 1.0), (3, 0.33), (5, 0.18), (7, 0.1)):
            x += a * wk * np.sin(2 * np.pi * f * k * t)
    x *= 1.0 + 0.08 * np.sin(2 * np.pi * 95.0 * t)  # the diaphragm buzz
    env = np.minimum(1.0, t / 0.01) * np.minimum(1.0, (0.45 - t) / 0.05)
    x = x * env
    return x / np.max(np.abs(x)) * 0.7


FILES = {
    "city_bed_water": (city_bed_water, True, 201),
    "city_bed_street": (city_bed_street, True, 202),
    "traffic_hum_loop": (traffic_hum, True, 203),
    "car_horn": (car_horn, False, 204),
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
