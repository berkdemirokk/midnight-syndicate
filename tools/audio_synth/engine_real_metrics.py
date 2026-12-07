#!/usr/bin/env python3
"""Measure engine loops (real-recording or synthesised) against the rpm band they are played at.

For each <eng>_b<n>_<on|off>.wav in a directory:
- length, RMS, peak, DC,
- seam: |last - first| over the largest step inside (lower is better; 1.0 means the seam step equals the
  largest inner step, so it is a normal step of the waveform, not a jump),
- centroid, and the 1/3-octave envelope (dB re 125-500 Hz) so a family can be compared band to band,
- fire_db: power at the band's firing frequency over the strongest of a third of an octave either side
  (a loop whose firing line is not the strongest thing near it is off rpm or buried),
- half_order_db and firing_cv as engine_loop_metrics.py defines them.

Run: py -3.10 tools/audio_synth/engine_real_metrics.py <dir> [<dir2> ...] [--family v8] [--json out.json]
"""
import argparse
import glob
import json
import os
import sys
import wave

import numpy as np

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
from engine_loop_metrics import CYL, REF, load, metrics  # noqa: E402

CENTRES = np.array([round(50.0 * 2 ** (i / 3.0), 1) for i in range(0, 23)])


def thirds(x, sr):
    sp = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    f = np.fft.rfftfreq(len(x), 1.0 / sr)
    e = np.array([sp[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))].sum() + 1e-12 for c in CENTRES])
    ref = sp[(f >= 125.0) & (f < 500.0)].sum() + 1e-12
    return np.round(10.0 * np.log10(e / ref), 1)


def goertzel(x, freq, sr):
    k = 2.0 * np.cos(2 * np.pi * freq / sr)
    s1 = s2 = 0.0
    for v in x:
        s0 = v + k * s1 - s2
        s2, s1 = s1, s0
    return s1 * s1 + s2 * s2 - k * s1 * s2


def measure(path, eng, band):
    x, sr = load(path)
    m = metrics(x, sr, eng, band)
    raw = (np.clip(x, -1, 1) * 32767).astype("<i2")
    jump = abs(int(raw[0]) - int(raw[-1]))
    mean_d = float(np.mean(np.abs(np.diff(raw[:3000])))) + 1e-9
    f0 = REF[band] / 60.0 * CYL[eng] / 2.0
    line = goertzel(x, f0, sr)
    beside = max(goertzel(x, f0 * 1.26, sr), goertzel(x, f0 / 1.26, sr))
    return {
        "length_s": round(len(x) / sr, 3),
        "rms": round(float(np.sqrt(np.mean(x * x))), 4),
        "peak": round(float(np.max(np.abs(x))), 3),
        "dc": round(float(np.mean(x)), 5),
        "seam": m["seam"],
        "seam_vs_mean_step": round(jump / mean_d, 1),
        "centroid_hz": m["centroid_hz"],
        "fire_db": round(10 * np.log10(line / beside + 1e-12), 1),
        "half_order_db": float(m["half_order_db"]),
        "firing_cv": m["firing_cv"],
        "thirds_db": [float(v) for v in thirds(x, sr)],
    }


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("dirs", nargs="+")
    ap.add_argument("--family", default=None)
    ap.add_argument("--json", default=None)
    a = ap.parse_args(argv)
    res = {}
    for d in a.dirs:
        rows = {}
        for p in sorted(glob.glob(os.path.join(d, "*_b?_*.wav"))):
            name = os.path.splitext(os.path.basename(p))[0]
            eng, band, load_ = name.split("_")
            if a.family and eng != a.family:
                continue
            rows[name] = measure(p, eng, band)
        if rows:
            res[d] = rows
    for d, rows in res.items():
        print(f"## {d}")
        print("| loop | len s | rms | peak | seam | seam/mean | centroid | fire dB | half-order dB | fire cv |")
        print("|---|---|---|---|---|---|---|---|---|---|")
        for name, r in rows.items():
            print(f"| {name} | {r['length_s']} | {r['rms']} | {r['peak']} | {r['seam']} | {r['seam_vs_mean_step']} | "
                  f"{r['centroid_hz']} | {r['fire_db']} | {r['half_order_db']} | {r['firing_cv']} |")
        print()
    if a.json:
        with open(a.json, "w") as f:
            json.dump(res, f, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
