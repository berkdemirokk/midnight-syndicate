#!/usr/bin/env python3
"""V8 / I4 engine loops built from real, commercially usable recordings.

Sources (raw mp3s are not committed, see assets_src/third_party/audio_cc0/freesound-engine-references/source.json):
- v8: "v8 engine rev.wav" by overmedium, Freesound 651534, CC0 1.0
- i4: "412_revup_exh.wav" by Mihacappy, Freesound 871323, CC0 1.0
- sc: "Car Revving (Engine and Exhaust Mix)" by EvanBoyerman, Freesound 755999, CC BY 4.0 (credit if shipped)

Loop build (v2, 2026-12-06): every loop is exactly 2.0 s, the same length as the synthesised
loops, built on the circular FFT grid so it loops by construction (the old tool resampled the
window in time, so a 2.62x band came out 0.64 s long and had to be crossfaded by hand).

Per band:
1. Window: one 2 s window of the recording for the whole family, chosen so that its cut joins
   cleanly (the window is played as a circular loop) and so that the six bands need the least
   stretch from it. The old tool picked by strongest low peak and reused one window for bands
   4-6 at 1.46x, 2.01x and 2.62x.
2. Source rate: YIN period of the window. A recording's octave is ambiguous (the firing, the
   bank pattern and the crank order all show up), so the octave that needs the least stretch is
   chosen (preferring ~1.25x) and the stretch stays inside 0.5x..2x:
   f0_target = REF_RPM / 60 * firings_per_rev.
3. Formant-preserving stretch: the complex spectrum is stretched by the pitch factor (real
   harmonics move to the target firing rate), then corrected by E(f) / E(f / pitch) with E the
   cepstral envelope of the source: the exhaust formants stay where the real pipe put them
   instead of moving up with the pitch (this is what a raw resample does, and why the old high
   bands sounded like a small engine).
4. Harmonic lock: each 1/rev order line of the target is replaced by the source's own complex
   amplitude at the same order, so no harmonic is split between two bins (a split harmonic
   beats at the 0.5 Hz bin spacing over the loop).
5. Harmonic extension: firing harmonics above the recording's reach are re-synthesised from
   the firing frequency with phases extrapolated from the strongest low orders, so a band
   never runs out of high harmonics just because the recording topped out at 2750 rpm.
6. Character: the 1/3-octave envelope is pulled toward the curves measured on the real
   recordings (data/engine_character.json), as the synthesised loops are.
7. Level: RMS 0.16 (EngineLayers.LOOP_RMS_ALL), the loop starts at its flattest sample.
Off-load variants are the same loop through a muffled, hollow filter, as before.

The V6 family comes from the I4 recording (--family v6: 3 firings per rev, so 6 per 720 degrees,
like an even-fire V6), not from the V8: the V8's crossplane unevenness lands on the V6's half
orders (+13..+20 dB at bands 3-6), the wrong character for a V6 that fires evenly every 120
degrees. The I4 is even-fire like a V6, but its own imbalance orders would still read as V6 half
orders, so --half-order-db shapes the 720-degree orders that are not firing harmonics (a smooth
raised-cosine mask, firing harmonics untouched). At -12 dB the V6 goes from half-order -7..+10
to -13..+2 dB, its firing line stays 10..24 dB over its neighbourhood and firing cv is 0.26..0.52
(the synthesised V6 is 0.04..0.30). game/assets/audio/engine/v6_* stays as the fallback.

Run: py -3.10 tools/audio_synth/engine_real.py [--family v8] [--out <dir>] [--no-lock] [--no-extend] [--no-formant] [--half-order-db -12]
Writes <out>/<family>_b<1..6>_<on|off>.wav (44.1 kHz mono, 2.0 s) and <out>/<family>_manifest.json.
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

from engine_layers import low_order_shape

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
RAW = os.path.join(ROOT, "assets_src/third_party/audio_cc0/freesound-engine-references/raw")
CHAR_PATH = os.path.join(HERE, "data", "engine_character.json")
# family: (file, firings per revolution, character source family)
SRC = {"v8": ("v8_651534_hq.mp3", 4, "v8"), "i4": ("i4_871323.mp3", 2, "i4"), "sc": ("sc_755999.mp3", 6, "sc"),
       "v6": ("i4_871323.mp3", 3, "v6")}  # the V6 is derived from the CC0 I4 material: even-fire, like a V6 (see the module docstring)
OUT_DEFAULT = os.path.join(ROOT, "game/assets/audio/engine_real")
REF_RPM = (1500.0, 2100.0, 2880.0, 4020.0, 5520.0, 7200.0)
SR = 44100
LOOP_S = 2.0
N = int(SR * LOOP_S)
TARGET_RMS = 0.16
PITCH_MAX = 2.0
PITCH_MIN = 0.5
PITCH_PREFER = 1.25  # the stretch closest to this is chosen among the source's octaves
LOCK_HALFWIDTH_HZ = 2.5
TILT_HZ = 500.0  # rev tilt: high bands get brighter above this
TILT_DB_OCT = 3.0
TILT_MAX_DB = 9.0
CENTRES = np.array([round(50.0 * 2 ** (i / 3.0), 1) for i in range(0, 23)])
FREQS = np.fft.rfftfreq(N, 1.0 / SR)


def decode(path):
    tmp = os.path.join(tempfile.gettempdir(), "engine_real_tmp.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-ac", "1", "-ar", str(SR), tmp], check=True)
    with wave.open(tmp, "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0


def write_wav(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    pcm = np.clip(np.round(x * 32767.0), -32767, 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm)


def yin_f0(x, fmin=35.0, fmax=400.0, thresh=0.15):
    """YIN period of the segment (30..2000 Hz band), via FFT autocorrelation: the first CMND dip under thresh."""
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    y = np.fft.irfft(np.fft.rfft(x) * ((f >= 30.0) & (f <= 2000.0)), len(x))
    y = y - y.mean()
    n = len(y)
    # difference function d(tau) = sum (y[j] - y[j+tau])^2 over the full overlap, via autocorrelation
    ac = np.fft.irfft(np.abs(np.fft.rfft(y, 2 * n)) ** 2)[:n]
    sq = np.cumsum(y * y)
    tau = np.arange(n)
    e0 = sq[-1] - np.concatenate(([0.0], sq[:-1]))  # energy of the first n - tau samples
    d = e0 + (sq[-1] - sq[np.maximum(tau - 1, 0)]) - 2.0 * ac
    d = np.maximum(d, 0.0)
    cm = np.ones(n)
    cum = np.cumsum(d[1:])
    cm[1:] = d[1:] * np.arange(1, n) / np.maximum(cum, 1e-12)
    lo, hi = int(SR / fmax), min(n - 1, int(SR / fmin))
    for t in range(lo, hi):
        if cm[t] < thresh:
            while t + 1 < hi and cm[t + 1] < cm[t]:
                t += 1
            return float(SR / t)
    return float(SR / (lo + int(np.argmin(cm[lo:hi]))))


def envelope(mag, quef_ms=4.0):
    """Cepstral envelope of a magnitude spectrum: smooth over ~1/quef_ms Hz, wider than a firing harmonic."""
    n = 2 * (len(mag) - 1)
    cep = np.fft.irfft(np.log(np.maximum(mag, 1e-9)), n=n)
    q = np.arange(len(cep)) / SR
    lif = np.exp(-0.5 * (q / (quef_ms * 1e-3)) ** 2)
    return np.exp(np.fft.rfft(cep * lif, n=n).real)


def thirds(x):
    """1/3-octave levels in dB relative to 125-500 Hz (the measure engine_character.json stores)."""
    sp = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    e = np.array([sp[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))].sum() + 1e-12 for c in CENTRES])
    ref = sp[(f >= 125.0) & (f < 500.0)].sum() + 1e-12
    return 10.0 * np.log10(e / ref)


_CHAR = None


def char_curve(fam, rpm_t):
    global _CHAR
    if _CHAR is None:
        with open(CHAR_PATH) as f:
            _CHAR = json.load(f)
    if fam == "v6":  # no V6 reference locally: the V6 target is the mean of the V8 and the sports car, as engine_layers uses
        a, b = _CHAR["curves_db"]["v8"], _CHAR["curves_db"]["sc"]
        return np.mean([np.array(a["idle"]) * (1 - rpm_t) + np.array(a["rev"]) * rpm_t,
                        np.array(b["idle"]) * (1 - rpm_t) + np.array(b["rev"]) * rpm_t], axis=0)
    c = _CHAR["curves_db"][fam]
    return np.array(c["idle"]) * (1 - rpm_t) + np.array(c["rev"]) * rpm_t


def target_curve(fam, rpm_t):
    """Measured real-exhaust 1/3-octave curve plus the rpm rev tilt (brightness above TILT_HZ rising with rpm)."""
    c = char_curve(fam, rpm_t)
    return c + np.minimum(TILT_DB_OCT * rpm_t ** 1.5 * np.maximum(np.log2(CENTRES / TILT_HZ), 0.0), TILT_MAX_DB)


def character(x, fam, rpm_t, strength=0.7):
    """Pull the 1/3-octave envelope toward the measured real-exhaust curve (same idea as engine_layers.character),
    then tilt the high bands brighter: the measured curves come from low-rpm recordings, but a real engine's
    pulses get sharper (in relative terms) with rpm, so redline must not be as dark as idle."""
    cur = thirds(x)
    corr = np.clip(target_curve(fam, rpm_t) - cur, -12.0, 6.0) * strength
    gain_db = np.interp(np.log(np.maximum(FREQS, 1.0)), np.log(CENTRES), corr, left=corr[0], right=corr[-1])
    return np.fft.irfft(np.fft.rfft(x) * 10 ** (gain_db / 20.0), n=N)


def stretch(X, pitch, formant):
    """Stretch the complex spectrum by pitch; with formant, keep the source envelope at its own frequency."""
    E = envelope(np.abs(X))
    fsrc = FREQS / pitch
    Y = np.interp(fsrc, FREQS, X.real) + 1j * np.interp(fsrc, FREQS, X.imag)
    if formant:
        Y *= E / np.maximum(np.interp(fsrc, FREQS, E), 1e-9)
    return Y, E


def lock_orders(Y, X, f0_src, f0_t, E, orders):
    """At every order line k*f0_t/orders, replace the (split) stretched harmonic with the source's own complex sum."""
    fmax = SR / 2.0
    k = 1
    while k * f0_t / orders < fmax:
        fs = k * f0_src / orders
        if fs >= fmax:
            break
        i0 = int(np.searchsorted(FREQS, fs - LOCK_HALFWIDTH_HZ))
        i1 = max(i0 + 1, int(np.searchsorted(FREQS, fs + LOCK_HALFWIDTH_HZ)))
        z = X[i0:i1].sum()
        it = int(round(k * f0_t / orders / (SR / N)))
        if it >= len(Y):
            break
        Y[it] = abs(z) * E[it] / max(float(E[i0:i1].mean()), 1e-9) * np.exp(1j * np.angle(z))
        if it > 0:
            Y[it - 1] *= 0.5
        if it + 1 < len(Y):
            Y[it + 1] *= 0.5
        k += 1
    return Y


def extend_harmonics(Y, f0_t, fam, rpm_t):
    """Fill firing harmonics the recording never reached, phases continued from the strongest low ones."""
    fc = target_curve(fam, rpm_t)
    ref = np.sqrt(np.mean(np.abs(Y[(FREQS >= 125.0) & (FREQS < 500.0)]) ** 2)) + 1e-12
    target = ref * 10 ** (np.interp(np.log(np.maximum(FREQS, 1.0)), np.log(CENTRES), fc, left=fc[0], right=fc[-1]) / 20.0)
    kmax = int(min(4500.0, SR / 2.0) / f0_t)
    amp = np.array([abs(Y[int(round(k * f0_t / (SR / N)))]) for k in range(1, kmax + 1)])
    strong = np.argsort(amp)[::-1][:6]
    if len(strong) < 2:
        return Y, 0
    ks = strong + 1.0
    ph = np.unwrap(np.angle([Y[int(round(k * f0_t / (SR / N)))] for k in ks]))
    slope, ph0 = np.polyfit(ks, ph, 1)
    n_add = 0
    added = 0.0
    budget = ref * ref * 4.0  # the added harmonics together stay under a quarter of the band energy
    for k in range(1, kmax + 1):
        it = int(round(k * f0_t / (SR / N)))
        tgt = target[it] * 0.5
        if amp[k - 1] < tgt and added < budget:
            add = min((tgt - amp[k - 1]) * 0.8, np.sqrt(budget - added))
            Y[it] += add * np.exp(1j * (ph0 + slope * k))
            added += add * add
            n_add += 1
    return Y, n_add


def half_order_gain(x, f_fire, db):
    """Scale the 720-degree cycle orders that are not firing harmonics by db (0 = no change).

    A crossplane V8's uneven banks or a recording's own imbalance lands on these orders; an even-fire V6 wants
    them present but well under its firing harmonics. A four-stroke fires once per 2 rev / cylinders, so its
    firing harmonics are at multiples of f_fire; the mask is smooth in order space (raised cosine per firing
    period) so neighbouring lines are not notched against each other."""
    g = 10.0 ** (db / 20.0)
    m = np.mod(FREQS / max(f_fire, 1e-9), 1.0)  # 0 at every firing harmonic, 0.5 halfway between two of them
    w = 0.5 - 0.5 * np.cos(2.0 * np.pi * m)  # 0 at firing harmonics, 1 in between
    return np.fft.irfft(np.fft.rfft(x) * (1.0 - (1.0 - g) * w), n=N)


def hollow(x):
    """Off-load: muffled and hollow, a boom where the pipe is not being blown through."""
    X = np.fft.rfft(x)
    g = 1.0 / (1.0 + (FREQS / 520.0) ** 4)
    g *= 1.0 + 1.2 / (1.0 + ((FREQS - 110.0) / 55.0) ** 2)
    return np.fft.irfft(X * g, n=N)


def finish(x, target=TARGET_RMS):
    """Level to the RMS the game's gain table expects, taming the crest with a soft knee so the peak stays
    under 0.82 (the same idea as engine_layers.finish), then start at the flattest sample."""
    x = x - x.mean()
    y = x * (target / (np.sqrt(np.mean(x * x)) + 1e-12))
    for _ in range(8):
        peak = float(np.max(np.abs(y)))
        if peak <= 0.82:
            break
        y = np.tanh(y / 0.82 * 1.5) / np.tanh(1.5) * 0.82
        y *= target / (np.sqrt(np.mean(y * y)) + 1e-12)
    d = np.abs(np.roll(y, -1) - y) + 0.5 * np.abs(y)
    return np.roll(y, -(int(np.argmin(d)) + 1))


def reshape_existing(src, out, family):
    """Apply the high-band low_order_shape to loops already built (the raw recording is not committed, so the V8 cannot
    be rebuilt from it here). src and out must differ: the shape is not idempotent. Bands 1-3 are copied unchanged."""
    for b in range(6):
        for load, rms in (("on", TARGET_RMS), ("off", TARGET_RMS * 0.92)):
            name = f"{family}_b{b + 1}_{load}.wav"
            with wave.open(os.path.join(src, name), "rb") as w:
                x = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0
            if b >= 3:
                x = finish(low_order_shape(x, REF_RPM[b]), rms)  # the RMS is the game's gain contract (test_audio_measured)
            write_wav(os.path.join(out, name), x)
    print("RESHAPE_DONE", out)


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--family", default="v8", choices=sorted(SRC))
    ap.add_argument("--out", default=OUT_DEFAULT)
    ap.add_argument("--no-lock", action="store_true")
    ap.add_argument("--no-extend", action="store_true")
    ap.add_argument("--no-formant", action="store_true")
    ap.add_argument("--reshape-from", help="V8 only: reshape the loops in this dir (bands 4-6) into --out instead of rebuilding")
    ap.add_argument("--half-order-db", type=float, default=0.0,
                    help="gain (dB) on the 720-degree orders that are not firing harmonics, e.g. -8")
    a = ap.parse_args(argv)
    if a.reshape_from:
        return reshape_existing(a.reshape_from, a.out, a.family)
    fn, firings, char_fam = SRC[a.family]
    x = decode(os.path.join(RAW, fn))
    # candidate windows every 0.5 s: each band takes the window that suits its rpm with the least stretch, and the
    # cut must join cleanly (the window is played as a circular loop, so an arbitrary cut leaves a step at the seam)
    cand = []
    for i in range(0, max(1, len(x) - N), SR // 2):
        seg = x[i:i + N]
        rms = float(np.sqrt(np.mean(seg * seg)))
        if rms < 0.02:
            continue
        edge = float(max(abs(x[i] - x[i + N - 1]), abs(x[i + 1] - x[i + N]))) / rms
        fr = np.array([np.sqrt(np.mean(seg[j:j + 2048] ** 2)) for j in range(0, N - 2048, 2048)])
        cv = float(fr.std() / (fr.mean() + 1e-9))  # a steady window: the loop should not be a rev sweep
        cand.append((i / SR, rms, seg - seg.mean(), yin_f0(seg), edge, cv))
    if not cand:
        p = np.pad(x, (0, N - len(x)))
        cand = [(0.0, 1.0, p - np.mean(p), yin_f0(p), 0.0, 0.0)]
    loud = np.median([c[1] for c in cand])
    targets = [REF_RPM[b] / 60.0 * firings for b in range(6)]

    def band_score(f0, f0_t):
        best = -9.9
        for k in range(-3, 4):
            p = f0_t / (f0 * 2.0 ** k)
            if PITCH_MIN <= p <= PITCH_MAX:
                best = max(best, -abs(np.log2(p / PITCH_PREFER)) - 0.12 * abs(k))
        return best

    # one window for the whole family, so the bands blend; octave may still differ per band
    t0, rms, seg, f0_src, _, _ = max(cand, key=lambda c: sum(band_score(c[3], t) for t in targets)
                                 + 0.08 * np.log2(c[1] / loud) - 0.6 * min(c[4], 3.0) - 0.3 * min(c[5], 1.5))
    man = {"family": a.family, "source": fn, "window_s": round(t0, 2), "window_rms": round(rms, 3),
           "source_f0_hz": round(f0_src, 1), "formant_shift": 0.0 if a.no_formant else 1.0,
           "half_order_db": a.half_order_db, "bands": {}}
    for b in range(6):
        rpm_t = b / 5.0
        f0_t = targets[b]
        best = None
        for oct_ in range(-3, 4):
            p = f0_t / (f0_src * 2.0 ** oct_)
            if not PITCH_MIN <= p <= PITCH_MAX:
                continue
            score = -abs(np.log2(p / PITCH_PREFER)) - 0.12 * abs(oct_)
            if best is None or score > best[0]:
                best = (score, oct_, p)
        if best is None:  # no octave reaches this band inside the pitch limits: clamp the closest
            oct_ = 0
            p = float(np.clip(f0_t / f0_src, PITCH_MIN, PITCH_MAX))
        else:
            _, oct_, p = best
        pitch = p
        X = np.fft.rfft(seg)
        Y, E = stretch(X, pitch, not a.no_formant)
        if not a.no_lock:
            Y = lock_orders(Y, X, f0_src * 2.0 ** oct_, f0_t, E, firings)
        y = np.fft.irfft(Y, n=N)
        n_add = 0
        if not a.no_extend:
            y, n_add = extend_harmonics(np.fft.rfft(y), f0_t, char_fam, rpm_t)
            y = np.fft.irfft(y, n=N)
        y = character(y, char_fam, rpm_t)
        if a.family == "v8" and b >= 3:
            y = low_order_shape(y, REF_RPM[b])
        if a.half_order_db != 0.0:
            y = half_order_gain(y, REF_RPM[b] / 60.0 * firings, a.half_order_db)
        on = finish(y)
        off = finish(hollow(on), TARGET_RMS * 0.92)
        write_wav(os.path.join(a.out, f"{a.family}_b{b + 1}_on.wav"), on)
        write_wav(os.path.join(a.out, f"{a.family}_b{b + 1}_off.wav"), off)
        man["bands"][f"b{b + 1}"] = {
            "window_s": round(t0, 2), "window_rms": round(rms, 3), "source_f0_hz": round(f0_src, 1),
            "source_octave": oct_, "target_fire_hz": round(f0_t, 1), "pitch": round(pitch, 3),
            "formant_pitch": 1.0 if not a.no_formant else round(pitch, 3),
            "added_harmonics": n_add,
            "centroid_hz": int(np.sum(FREQS * np.abs(np.fft.rfft(on)) ** 2) / np.sum(np.abs(np.fft.rfft(on)) ** 2)),
        }
        print(f"B{b + 1}: t={t0:5.2f}s f0={f0_src:6.1f}Hz oct={oct_:+d} pitch={pitch:5.2f} "
              f"fire={f0_t:5.1f}Hz added={n_add:3d} centroid={man['bands'][f'b{b + 1}']['centroid_hz']}Hz")
    with open(os.path.join(a.out, f"{a.family}_manifest.json"), "w") as f:
        json.dump(man, f, indent=1)
    print("REAL_ENGINE_DONE", a.out)


if __name__ == "__main__":
    main(sys.argv[1:])
