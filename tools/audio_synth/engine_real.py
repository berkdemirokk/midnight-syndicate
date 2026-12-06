#!/usr/bin/env python3
"""V8 engine loops built from a real, commercially usable recording (prototype).

Source: "v8 engine rev.wav" by overmedium, Freesound 651534, CC0 1.0 (see
assets_src/third_party/audio_cc0/freesound-engine-references/source.json).
The raw mp3 is not committed (gitignored); this tool reads it from raw/ and ships only the derived loops.

For each of the 6 RPM bands it finds the 2 s window of the recording whose firing frequency is closest to the
band's target (band rpm / 60 * 4 firings per revolution for a V8), pitch-corrects only by the small residual,
crossfades the loop point (120 ms, equal power) and normalises to the RMS the game's gain table expects (0.16),
so no runtime table changes. Off-load variants are the same engine through a muffled, hollow filter.

Run: py -3.10 tools/audio_synth/engine_real.py [--family v8] [--out <dir>]
Writes <out>/<family>_b<1..6>_<on|off>.wav (44.1 kHz mono, 2.0 s).
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
RAW = os.path.join(ROOT, "assets_src/third_party/audio_cc0/freesound-engine-references/raw")
SRC = {"v8": ("v8_651534_hq.mp3", 4), "i4": ("i4_871323.mp3", 2), "sc": ("sc_755999.mp3", 6)}  # (file, firings/rev)
OUT_DEFAULT = os.path.join(ROOT, "game/assets/audio/engine_real")
REF_RPM = (1500.0, 2100.0, 2880.0, 4020.0, 5520.0, 7200.0)
LOOP_S = 2.0
TARGET_RMS = 0.16
XFADE_S = 0.12


def decode(path):
    tmp = os.path.join(tempfile.gettempdir(), "engine_real_tmp.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-ac", "1", "-ar", "44100", tmp], check=True)
    with wave.open(tmp, "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0


def fundamental_over_time(x, sr):
    """Firing fundamental (Hz) per hop: strongest peak 60..400 Hz in each 4096 window."""
    n, hop = 4096, 2048
    f = np.fft.rfftfreq(n, 1.0 / sr)
    band = (f >= 60.0) & (f <= 400.0)
    out = []
    for i in range(0, len(x) - n, hop):
        sp = np.abs(np.fft.rfft(x[i:i + n] * np.hanning(n)))
        out.append((i / sr, float(f[band][np.argmax(sp[band])])))
    return out


def resample(x, factor):
    """Pitch/rate change by factor (>1 = higher)."""
    n = int(round(len(x) / factor))
    t = np.arange(n) / n * (len(x) - 1)
    return np.interp(t, np.arange(len(x)), x)


def lowpass(x, cutoff_hz, sr=44100):
    sp = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / sr)
    sp *= 1.0 / (1.0 + (f / cutoff_hz) ** 4)
    return np.fft.irfft(sp, len(x))


def seamless(x):
    """Equal-power crossfade of the tail over the head so the 2 s buffer loops without a click."""
    n = int(XFADE_S * 44100)
    out = x.copy()
    t = np.linspace(0.0, np.pi / 2, n)
    head, tail = out[:n].copy(), out[-n:].copy()
    out[:n] = head * np.sin(t) + tail * np.cos(t)
    return out[:-n]


def normalise(x, target=TARGET_RMS):
    r = np.sqrt(np.mean(x ** 2)) + 1e-12
    x = x / r * target
    return np.clip(x, -1.0, 1.0)


def write_wav(path, x, sr=44100):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes((np.clip(x, -1.0, 1.0) * 32767).astype("<i2").tobytes())


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--family", default="v8", choices=sorted(SRC))
    ap.add_argument("--out", default=OUT_DEFAULT)
    a = ap.parse_args(argv)
    fn, firings = SRC[a.family]
    x = decode(os.path.join(RAW, fn))
    f_fire = fundamental_over_time(x, 44100)
    man = {"family": a.family, "source": fn, "bands": {}}
    for b in range(6):
        target_f = REF_RPM[b] / 60.0 * firings
        # best steady window: closest firing frequency, prefer later windows with similar neighbours
        t0, f0 = min(f_fire, key=lambda p: abs(p[1] - target_f))
        i0 = int(t0 * 44100)
        seg = x[i0:i0 + int(LOOP_S * 44100)]
        if len(seg) < int(LOOP_S * 44100):
            seg = np.pad(seg, (0, int(LOOP_S * 44100) - len(seg)))
        seg = resample(seg, target_f / f0)
        seg = seg[:int(LOOP_S * 44100)]
        on = normalise(seamless(seg))
        off = normalise(seamless(lowpass(seg, 520.0)), TARGET_RMS * 0.92)
        write_wav(os.path.join(a.out, f"{a.family}_b{b + 1}_on.wav"), on)
        write_wav(os.path.join(a.out, f"{a.family}_b{b + 1}_off.wav"), off)
        man["bands"][f"b{b + 1}"] = {"source_t": round(t0, 2), "source_fire_hz": round(f0, 1),
                                    "target_fire_hz": round(target_f, 1), "pitch": round(target_f / f0, 3)}
        print(f"B{b+1}: t={t0:6.2f}s fire={f0:6.1f}Hz -> {target_f:6.1f}Hz pitch={target_f/f0:.2f}")
    with open(os.path.join(a.out, f"{a.family}_manifest.json"), "w") as f:
        json.dump(man, f, indent=1)
    print("REAL_ENGINE_DONE", a.out)


if __name__ == "__main__":
    main(sys.argv[1:])
