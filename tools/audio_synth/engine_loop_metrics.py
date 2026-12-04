#!/usr/bin/env python3
"""Numbers that separate a living engine loop from a synth drone, for a folder of engine loops.

Per loop:
- half_order_db: energy on the 720-degree cycle orders that are not firing harmonics, relative to the energy on the
  firing harmonics. A perfectly even engine model has none (-inf); real engines have uneven cylinders, so the
  half orders sit some 10-25 dB under the firing orders and give the rumble.
- firing_cv: spread (coefficient of variation) of the RMS of consecutive firing periods. A periodic drone is ~0.
- centroid_hz: spectral centroid (brightness).
- seam: jump across the loop seam relative to the largest jump inside the loop.

Run: py -3.10 tools/audio_synth/engine_loop_metrics.py <loop_dir> [<out.json>]
"""
import glob
import json
import os
import sys
import wave

import numpy as np

REF = {"b1": 1500, "b2": 2100, "b3": 2880, "b4": 4020, "b5": 5520, "b6": 7200}
CYL = {"i4": 4, "v6": 6, "v8": 8, "hy": 12}


def load(p):
    with wave.open(p, "rb") as w:
        sr = w.getframerate()
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0, sr


def metrics(x, sr, eng, band):
    rpm = REF[band]
    cyl = CYL[eng]
    n = len(x)
    spec = np.abs(np.fft.rfft(x)) ** 2
    df = sr / n
    f_cycle = rpm / 120.0
    fire_e = 0.0
    half_e = 0.0
    k = 1
    while k * f_cycle < 3000.0:
        b = int(round(k * f_cycle / df))
        e = float(spec[max(b - 1, 0):b + 2].sum())
        if k % cyl == 0:
            fire_e += e
        else:
            half_e += e
        k += 1
    per = sr * 120.0 / rpm / cyl
    m = int(n // per)
    rms = [float(np.sqrt(np.mean(x[int(i * per):int((i + 1) * per)] ** 2))) for i in range(m)]
    freqs = np.fft.rfftfreq(n, 1.0 / sr)
    inside = float(np.max(np.abs(np.diff(x))))
    return {
        "half_order_db": round(10 * np.log10(half_e / fire_e + 1e-12), 1),
        "firing_cv": round(float(np.std(rms) / (np.mean(rms) + 1e-12)), 3),
        "centroid_hz": int(float((freqs * spec).sum() / spec.sum())),
        "seam": round(abs(float(x[0] - x[-1])) / max(inside, 1e-9), 3),
        "seconds": round(n / sr, 2),
    }


def main(argv):
    d = argv[0]
    res = {}
    for p in sorted(glob.glob(os.path.join(d, "*_b?_*.wav"))):
        name = os.path.splitext(os.path.basename(p))[0]
        eng, band, load_ = name.split("_")
        x, sr = load(p)
        res[name] = metrics(x, sr, eng, band)
    summ = {}
    for eng in CYL:
        for ld in ("on", "off"):
            rows = [v for k, v in res.items() if k.startswith(eng + "_") and k.endswith("_" + ld)]
            if rows:
                summ[f"{eng}_{ld}"] = {key: round(float(np.median([r[key] for r in rows])), 3)
                                       for key in ("half_order_db", "firing_cv", "centroid_hz", "seam")}
    out = {"median_per_engine_load": summ, "loops": res}
    if len(argv) > 1:
        with open(argv[1], "w") as f:
            json.dump(out, f, indent=1)
    print(json.dumps(summ, indent=1))


if __name__ == "__main__":
    main(sys.argv[1:])
