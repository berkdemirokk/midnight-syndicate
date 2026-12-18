#!/usr/bin/env python3
"""Layered engine loops, v2: 4 engine types x 6 RPM bands x (on-load, off-load) = 48 seamless 2.0 s loops.

v1 (2026-11-28) drew a fixed harmonic spectrum with random phases: every firing was identical and the noise had no
relation to the firings, which is why the engine read as a synth drone. v2 builds the sound from the firings:

- Every cylinder fires once per 720 degrees in its engine's firing order. Each firing is an exhaust pressure pulse
  (positive blow-down, then a smaller suction lobe) with its own amplitude: a fixed per-cylinder offset (no two
  cylinders are the same) plus cycle-to-cycle combustion variance. That gives the half-order rumble a real engine
  has and a periodic synth does not.
- Each firing also starts a short burst of combustion rasp (band-passed noise), so the noise breathes with the engine.
- Cylinders feed one or two exhaust banks. Each bank is a pipe (comb resonator at its own length), a muffler low-pass
  and a few body peaks. A crossplane V8 fires its banks unevenly (L R L L R R R L) into pipes of different length:
  the burble comes from that, not from a filter on top.
- Intake roar is noise modulated by the firing rhythm. The V6 carries a turbo whistle on load.
- Off-load (overrun): weak, ragged firings, a duller muffler, the odd crackle.
- Idle band: the firing times wander slowly (idle hunting), as an engine at idle does.

v3 (2026-12-04, wave 4) adds, on top of v2:
- Character from real exhausts: the high-frequency envelope of every loop is pulled toward 1/3-octave curves measured on
  CC0 / CC BY 4.0 recordings of a real V8, a real four and a sports car (engine_character.py, data/engine_character.json).
  Only the numbers are used; no recorded audio is shipped. Content below ~3x the firing frequency stays untouched.
- Load tone: on-load is brighter and harsher (more rasp and drive), off-load is hollow (darker muffler, boom resonance)
  with more crackle; the V8 gets a burble gate (irregular low-frequency gating of its exhaust), strongest off-load.
- The V6 turbo whistle is no longer baked into the loops: it is a separate loop the game plays by boost.

Everything is rendered on a circular 2.0 s buffer (pulse tails wrap, filters are circular FFT products, modulation is
periodic), and every band reference rpm is a multiple of 60, so the loop holds an exact whole number of 720 degree
cycles: seamless by construction and in tune at REF_RPM exactly.

Run: py -3.10 tools/audio_synth/engine_layers.py [--evidence <dir>]
Writes game/assets/audio/engine/<eng>_<band>_<load>.wav and prints a manifest JSON to stdout.
"""
import hashlib
import json
import math
import os
import struct
import sys

import numpy as np

SR = 44100
LOOP_S = 2
N = SR * LOOP_S
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio", "engine"))

REF_RPM = (1500, 2100, 2880, 4020, 5520, 7200)  # band centres (EngineLayers.REF_RPM); multiples of 60
BANDS = ("b1", "b2", "b3", "b4", "b5", "b6")
TARGET_RMS = 0.16  # EngineLayers.LOOP_RMS
LOADS = ("on", "off")
FREQS = np.fft.rfftfreq(N, 1.0 / SR)

CHAR_PATH = os.path.join(HERE, "data", "engine_character.json")
CHAR_STRENGTH = {"i4": 0.6, "v6": 0.5, "v8": 0.7, "hy": 0.5}
CHAR_LO = {"i4": -4.0, "v6": -8.0, "v8": -12.0, "hy": -3.0}  # how far an engine may be pulled down: the four keeps its rasp, the V12 its scream, the V8 goes dark and thick
CHAR_SOURCE = {"i4": ("i4",), "v6": ("v8", "sc"), "v8": ("v8",), "hy": ("sc",)}  # the V6 is the mean of the V8 and the sports car
_CHAR = None


def char_curve(eng, rpm_t):
    """Target 1/3-octave curve (dB re 125-500 Hz) for an engine family at rpm_t 0 (idle) .. 1 (top band)."""
    global _CHAR
    if _CHAR is None:
        with open(CHAR_PATH) as f:
            _CHAR = json.load(f)
    cs = [np.array(_CHAR["curves_db"][k]["idle"]) * (1 - rpm_t) + np.array(_CHAR["curves_db"][k]["rev"]) * rpm_t
          for k in CHAR_SOURCE[eng]]
    return np.array(_CHAR["centres_hz"]), np.mean(cs, axis=0)


def character(x, eng, rpm_t, fire_hz, on):
    """Pull the spectral envelope above 3x the firing frequency toward the measured real-exhaust curve."""
    centres, target = char_curve(eng, rpm_t)
    X = np.fft.rfft(x)
    p = np.abs(X) ** 2
    ref = p[(FREQS >= 125.0) & (FREQS < 500.0)].sum() + 1e-12
    cur = np.array([p[(FREQS >= c / 2 ** (1 / 6)) & (FREQS < c * 2 ** (1 / 6))].sum() + 1e-12 for c in centres])
    cur = 10.0 * np.log10(cur / ref)
    lo = max(CHAR_LO[eng], -5.0) if on else CHAR_LO[eng]  # on-load keeps more of its harsh top end
    corr = np.clip(target - cur, lo, 6.0) * CHAR_STRENGTH[eng]
    if not on:  # off-load is hollow: the top end falls away further, 2.5 dB per octave above 500 Hz, at most 9 dB
        corr -= np.clip(2.5 * np.log2(centres / 500.0), 0.0, 9.0)
    f0 = max(500.0, 3.0 * fire_hz)
    corr *= np.clip((np.log2(centres / f0) + 0.5) / 0.5, 0.0, 1.0)  # unchanged below f0, full a third of an octave above
    gain_db = np.interp(np.log(np.maximum(FREQS, 1.0)), np.log(centres), corr)
    return np.fft.irfft(X * 10 ** (gain_db / 20.0), n=N)


ENGINES = {
    # fire: crank angle of each firing (deg in 720); bank: exhaust bank of that firing; pipe: bank pipe lengths (m);
    # tau: pulse rise (ms) on-load; muffler: low-pass Hz at the top band; peaks: (Hz, Q, gain dB) body/exhaust peaks;
    # rasp: combustion noise share; intake: (centre Hz, width Hz, level); var: per-cylinder amplitude spread;
    # cv: combustion variance scale; crackle: overrun pop chance per firing at high rpm; drive: on-load saturation.
    "i4": dict(fire=(0, 180, 360, 540), bank=(0, 0, 0, 0), pipe=(1.9, 1.9), tau=0.30, muffler=3800.0,
               peaks=((170, 2.5, 5.0), (460, 3.0, 4.0), (1900, 2.0, 3.0)), rasp=0.45,
               intake=(1100, 700, 0.22), var=0.05, cv=0.8, crackle=0.012, drive=1.8),
    "v6": dict(fire=(0, 120, 240, 360, 480, 600), bank=(0, 1, 0, 1, 0, 1), pipe=(2.3, 2.45), tau=0.42,
               muffler=2600.0, peaks=((140, 2.0, 5.0), (380, 2.5, 3.5), (1250, 2.0, 2.0)), rasp=0.35,
               intake=(1400, 900, 0.30), var=0.04, cv=0.7, crackle=0.006, drive=1.5, turbo=True),
    "v8": dict(fire=(0, 90, 180, 270, 360, 450, 540, 630), bank=(0, 1, 0, 0, 1, 1, 1, 0), pipe=(2.6, 3.15),
               tau=0.45, muffler=2400.0, peaks=((95, 1.8, 6.0), (260, 2.2, 4.0), (720, 2.5, 2.5)), rasp=0.40,
               intake=(700, 450, 0.20), var=0.09, cv=1.1, crackle=0.025, drive=1.7, burble=0.55),
    "hy": dict(fire=tuple(range(0, 720, 60)), bank=(0, 1) * 6, pipe=(1.62, 1.65), tau=0.18, muffler=7000.0,
               peaks=((240, 2.0, 3.0), (1500, 1.6, 5.0), (3100, 2.0, 4.5)), rasp=0.30,
               intake=(2400, 1400, 0.35), var=0.015, cv=0.5, crackle=0.010, drive=1.4),
}


def band_cycles(band):
    c = REF_RPM[band] * LOOP_S / 120.0
    assert c == int(c), f"band {band}: {c} cycles in the loop is not whole: the loop would not be seamless"
    return int(c)


def pulse(t, tau):
    """Exhaust pressure pulse at t >= 0 (s): gamma-shaped blow-down minus a slower suction lobe, zero mean."""
    t = np.maximum(t, 0.0)
    a = (t / tau) ** 2 * np.exp(2.0 - 2.0 * t / tau)
    tb = 3.2 * tau
    b = (t / tb) ** 2 * np.exp(2.0 - 2.0 * t / tb)
    return a - (tau / tb) * b


def circ_filter(x, h):
    return np.fft.irfft(np.fft.rfft(x) * h, n=N)


def peak_gain(fc, q, db):
    g = 10 ** (db / 20.0) - 1.0
    bw = fc / q
    return 1.0 + g / (1.0 + ((FREQS - fc) / (bw * 0.5)) ** 2)


def lowpass(fc, order=2):
    return 1.0 / np.sqrt(1.0 + (FREQS / fc) ** (2 * order))


def highpass(fc, order=2):
    f = np.maximum(FREQS, 1e-3)
    return 1.0 / np.sqrt(1.0 + (fc / f) ** (2 * order))


def pipe(length_m, r):
    """Comb resonator of an open pipe: resonances at c / 2L, normalised to unity gain at its peaks' floor."""
    d = 2.0 * length_m / 343.0
    h = (1.0 - r) / np.abs(1.0 - r * np.exp(-2j * np.pi * FREQS * d))
    return h / h.max() * 2.0


def low_order_shape(x, rpm, cut_db=6.0, lift_db=6.0):
    """V8 high bands: cut the fixed body peaks over 400-750 Hz and lift the low engine orders (centre: order 2.5, never
    below 250 Hz).

    The loop is resampled by pitch_scale in the game, so whatever sits at a fixed frequency here moves with rpm and
    reads as a whine, while the low orders follow the rpm audibly. The lift stays at 250 Hz or above because a phone
    speaker plays nothing under about 150-200 Hz: a lift centred lower would only cost level on the phone. The cut is a
    flat -cut_db plateau (360-830 Hz, so -6 dB holds at both ends of 400-750) with soft skirts, and the lift is narrow
    (sigma 0.3 octave), so the two do not overlap and the lift cannot cancel the cut. Smooth in log frequency, so no
    line is notched against its neighbour."""
    lf = np.log2(np.maximum(FREQS, 1.0))
    edge = 0.12  # octaves of skirt on each side of the plateau
    plateau = (1.0 / (1.0 + np.exp(-(lf - math.log2(360.0)) / (edge / 4)))) * (1.0 / (1.0 + np.exp((lf - math.log2(830.0)) / (edge / 4))))
    cut = -cut_db * plateau
    lift = lift_db * np.exp(-0.5 * ((lf - math.log2(max(rpm / 60.0 * 2.5, 250.0))) / 0.3) ** 2)
    return np.fft.irfft(np.fft.rfft(x) * 10 ** ((cut + lift) / 20.0), n=N)


def build(eng, band, load, rng):
    e = ENGINES[eng]
    on = load == "on"
    rpm = REF_RPM[band]
    cyc = band_cycles(band)
    T = 120.0 / rpm
    nf = len(e["fire"])
    rpm_t = band / (len(REF_RPM) - 1)  # 0 at idle band, 1 at the top band

    cyl_amp = 1.0 + e["var"] * rng.standard_normal(nf)
    cyl_dt = 0.012 * T / nf * rng.standard_normal(nf)  # manufacturing: firings not exactly on the angle
    sigma_a = ((0.05 if on else 0.16) + (0.06 if band == 0 else 0.0)) * e["cv"]
    sigma_t = (0.004 if on else 0.009) * T / nf
    tau = e["tau"] * 1e-3 * (1.0 if on else 1.6) * (1.25 - 0.35 * rpm_t)
    win = int(min(T / nf * 3.0, 0.02) * SR) + 8
    tt = np.arange(win) / SR

    banks = [np.zeros(N), np.zeros(N)]
    env = np.zeros(N)  # firing envelope for rasp and intake
    pops = np.zeros(N)
    hunt_a = (0.02 * T) if band == 0 else 0.0
    for c in range(cyc):
        hunt = hunt_a * math.sin(2 * math.pi * 2 * c / cyc) + 0.5 * hunt_a * math.sin(2 * math.pi * 5 * c / cyc + 1.0)
        for k in range(nf):
            t0 = (c + e["fire"][k] / 720.0) * T + cyl_dt[k] + hunt + sigma_t * rng.standard_normal()
            a = cyl_amp[k] * max(0.05, 1.0 + sigma_a * rng.standard_normal())
            if not on:
                a *= 0.38
                if rng.random() < 0.05 * (1.0 - rpm_t):  # a lean overrun firing that barely happens
                    a *= 0.25
            s0 = int(math.floor(t0 * SR))
            frac = t0 * SR - s0
            idx = (s0 + np.arange(win)) % N
            banks[e["bank"][k]][idx] += a * pulse(tt - frac / SR, tau)
            env[idx] += a * np.exp(-(tt - frac / SR).clip(0) / 0.0018)
            if not on and rng.random() < e["crackle"] * 2.0 * (0.3 + rpm_t):
                pw = int(0.006 * SR)
                pidx = (s0 + int(0.3 * T / nf * SR) + np.arange(pw)) % N
                pops[pidx] += (1.5 + 2.0 * rng.random()) * rng.standard_normal(pw) * np.exp(-np.arange(pw) / (0.0012 * SR))

    # exhaust banks: pipe resonance, muffler and body peaks
    muff = e["muffler"] * (0.55 + 0.45 * rpm_t) * (1.15 if on else 0.5)  # on-load brighter, off-load hollow and dull
    body = np.ones_like(FREQS)
    for fc, q, db in e["peaks"]:
        body *= peak_gain(fc, q, db if on else db * 0.7)
    if not on:
        body *= peak_gain(e["peaks"][0][0] * 1.15, 1.4, 5.0)  # hollow boom of an unfired pipe
    exhaust = np.zeros(N)
    for bi in range(2):
        if not np.any(banks[bi]):
            continue
        h = pipe(e["pipe"][bi], 0.55 if on else 0.62) * lowpass(muff, 2) * body * highpass(28.0, 2)
        exhaust += circ_filter(banks[bi], h)
    bd = e.get("burble", 0.0) * (0.3 if on else 1.0)
    if bd > 0.0:
        # burble: the exhaust is gated irregularly at a few tens of hertz, as a V8 with uneven banks and a lifted throttle does
        g = circ_filter(rng.standard_normal(N), lowpass(14.0 + 10.0 * rpm_t, 2))
        g /= np.std(g) + 1e-9
        exhaust *= 1.0 + bd * np.tanh(1.3 * g)
        exhaust *= 1.0 / np.sqrt(1.0 + 0.5 * bd * bd)

    # combustion rasp: noise that starts with every firing
    white = rng.standard_normal(N)
    rasp_band = highpass(900.0, 2) * lowpass(5200.0 + 2500.0 * rpm_t, 2)
    rasp = circ_filter(white, rasp_band) * circ_filter(env, lowpass(400.0, 1))
    # intake roar: noise breathing at the firing rate, louder with rpm and load
    ic, iw, il = e["intake"]
    shape = 1.0 / np.sqrt(1.0 + ((FREQS - ic) / iw) ** 2) * highpass(150.0, 2)
    intake = circ_filter(rng.standard_normal(N), shape)
    breath = circ_filter(env, lowpass(80.0, 1))
    breath = breath / (np.mean(np.abs(breath)) + 1e-9)
    intake *= 0.6 + 0.4 * breath

    def rms(x):
        return float(np.sqrt(np.mean(x * x))) + 1e-12

    ex_r = rms(exhaust)
    mix = exhaust / ex_r
    mix += rasp / rms(rasp) * e["rasp"] * (0.35 + 0.65 * rpm_t) * (1.25 if on else 0.35)
    mix += intake / rms(intake) * il * (0.3 + 0.9 * rpm_t) * (1.0 if on else 0.35)
    if not on and np.any(pops):
        popf = circ_filter(pops, highpass(250.0, 2) * lowpass(2200.0, 2))  # a muffled pop in the pipe, not a click
        mix += popf / (np.max(np.abs(popf)) + 1e-9) * 2.2
    if on:
        d = e["drive"]
        m = mix / (np.max(np.abs(mix)) + 1e-9)
        mix = np.tanh(d * m) / math.tanh(d)
    mix = character(mix, eng, rpm_t, rpm / 120.0 * nf, on)
    if eng == "v8" and band >= 3:  # b4-b6: the band whines at 400-750 Hz and its low orders are too weak
        mix = low_order_shape(mix, rpm)
    # the saturation and the rasp put hiss up to Nyquist; a car heard from the chase camera has little above 9 kHz
    mix = circ_filter(mix, lowpass(7500.0 + 2500.0 * rpm_t, 2))
    mix -= mix.mean()
    return mix


def finish(x):
    """Level to TARGET_RMS; tame crest factor with a soft knee so the peak stays well under full scale."""
    y = x * (TARGET_RMS / float(np.sqrt(np.mean(x * x))))
    for _ in range(6):
        peak = float(np.max(np.abs(y)))
        if peak < 0.85:
            break
        k = 0.85 / peak
        y = np.tanh(y / 0.85 * 1.6) / math.tanh(1.6) * 0.85 * max(k, 0.9)
        y *= TARGET_RMS / float(np.sqrt(np.mean(y * y)))
    return y


def write_wav(path, x):
    pcm = np.clip(np.round(x * 32767.0), -32767, 32767).astype("<i2").tobytes()
    fmt = struct.pack("<HHIIHH", 1, 1, SR, SR * 2, 2, 16)
    body = b"WAVE" + b"fmt " + struct.pack("<I", 16) + fmt
    body += b"data" + struct.pack("<I", len(pcm)) + pcm
    smpl = struct.pack("<IIIIIIIII", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0)
    smpl += struct.pack("<IIIIII", 0, 0, 0, N - 1, 0, 0)
    body += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", len(body)) + body)


def seam_step(x):
    """Largest jump across the loop seam relative to the largest jump inside the loop (1.0 = no worse than inside)."""
    inside = float(np.max(np.abs(np.diff(x))))
    return abs(float(x[0] - x[-1])) / max(inside, 1e-9)


def evidence(out_dir, loops):
    """One sheet per engine: 0-1500 Hz magnitude spectrum per loop (0.5 Hz bins) and 60 ms of waveform."""
    from PIL import Image, ImageDraw
    os.makedirs(out_dir, exist_ok=True)
    W, H = 300, 110
    nb = len(REF_RPM)
    for eng in ENGINES:
        sheet = Image.new("RGB", (4 * (W + 10) + 10, nb * (H + 26) + 30), (20, 20, 24))
        d = ImageDraw.Draw(sheet)
        d.text((10, 8), f"{eng} v2: spectrum 0-1500 Hz (60 dB) and 60 ms waveform, on-load then off-load", fill=(230, 230, 230))
        for band in range(nb):
            for j, load in enumerate(LOADS):
                x = loops[(eng, band, load)]
                db = 20 * np.log10(np.abs(np.fft.rfft(x))[:3001] + 1e-9)
                db -= db.max()
                x0 = 10 + (2 * j) * (W + 10)
                y0 = 30 + band * (H + 26)
                d.rectangle([x0, y0, x0 + W, y0 + H], fill=(8, 8, 10))
                pts = [(x0 + k * W / 3000.0, y0 + H - float(np.clip(db[k] + 60.0, 0.0, 60.0)) / 60.0 * H) for k in range(0, 3001, 2)]
                d.line(pts, fill=(120, 220, 160), width=1)
                d.text((x0 + 4, y0 - 14), f"{BANDS[band]} {load} {REF_RPM[band]} rpm", fill=(230, 230, 230))
                x1 = x0 + W + 10
                d.rectangle([x1, y0, x1 + W, y0 + H], fill=(8, 8, 10))
                seg = x[: int(0.06 * SR)]
                pts = [(x1 + i * W / len(seg), y0 + H / 2 - float(seg[i]) * H / 2) for i in range(0, len(seg), 4)]
                d.line(pts, fill=(220, 180, 120), width=1)
        sheet.save(os.path.join(out_dir, f"spectrum_{eng}.jpg"), quality=85)


def main(argv):
    ev = argv[argv.index("--evidence") + 1] if "--evidence" in argv else None
    out = argv[argv.index("--out") + 1] if "--out" in argv else OUT
    loops = {}
    manifest = {}
    for ei, eng in enumerate(ENGINES):
        for band in range(len(REF_RPM)):
            for li, load in enumerate(LOADS):
                rng = np.random.default_rng(20261204 + ei * 100 + band * 10 + li)
                y = finish(build(eng, band, load, rng))
                # the loop is circular, so any start point is seamless; start where the wave is quiet and flat so the
                # file's first/last frames (and tools that look only at them) see the smallest step
                d = np.abs(np.roll(y, -1) - y) + 0.5 * np.abs(y)
                y = np.roll(y, -(int(np.argmin(d)) + 1))
                peak = float(np.max(np.abs(y)))
                assert peak < 0.98, f"clip risk {eng} {band} {load} peak {peak:.3f}"
                seam = seam_step(y)
                assert seam < 1.0, f"loop seam {eng} {band} {load}: jump {seam:.2f} of the largest inside step"
                loops[(eng, band, load)] = y
                name = f"{eng}_{BANDS[band]}_{load}"
                path = os.path.join(out, name + ".wav")
                write_wav(path, y)
                raw = open(path, "rb").read()
                manifest[name] = {
                    "path": f"res://assets/audio/engine/{name}.wav",
                    "engine": eng, "band": BANDS[band], "load": load, "ref_rpm": REF_RPM[band],
                    "cycles_in_loop": band_cycles(band), "seconds": LOOP_S,
                    "rms": round(float(np.sqrt(np.mean(y * y))), 4), "peak": round(peak, 4), "seam": round(seam, 3),
                    "bytes": len(raw), "sha256": hashlib.sha256(raw).hexdigest(),
                }
    if ev:
        evidence(ev, loops)
    json.dump(manifest, sys.stdout, indent=1)
    print()


if __name__ == "__main__":
    main(sys.argv[1:])

