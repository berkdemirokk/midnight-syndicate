#!/usr/bin/env python3
"""Offline listening demo of the layered engine: the same scripted drive for every engine family.

Plays the loops in game/assets/audio/engine/ (or --loops <dir>) through a port of EngineLayers.band_weights and
band_pitch (game/audio/engine_layers.gd), so the result is what the game's crossfade does with these loops.
Drive: 2 s idle, blip, full throttle through five gears with upshifts, lift-off overrun, three downshifts, idle.
Reports peak, RMS, clipped samples and the largest sample step (a click detector) per engine.

Run: py -3.10 tools/audio_synth/engine_sweep_demo.py <out_dir> [--loops <dir>] [--tag before]
Writes <out_dir>/<tag>_<eng>_sweep.wav (44.1 kHz mono) and <out_dir>/<tag>_report.json.
"""
import json
import math
import os
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
LOOP_DIR = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio", "engine"))
SR = 44100
REF_RPM = (1500.0, 2100.0, 2880.0, 4020.0, 5520.0, 7200.0)
PMAX = 1.25
IDLE_PITCH_MIN = 0.6
ENGINES = ("i4", "v6", "v8", "hy")
CTRL_DT = 1.0 / 60.0


def zone_lo(b):
    return 0.0 if b == 0 else REF_RPM[b] / PMAX


def zone_hi(b):
    return math.inf if b == len(REF_RPM) - 1 else REF_RPM[b] * PMAX


def _fade(lx, a, b, rising):
    t = min(max((lx - a) / (b - a), 0.0), 1.0)
    return math.sin(t * math.pi / 2) if rising else math.cos(t * math.pi / 2)


def band_weights(rpm, thr):
    lx = math.log(max(rpm, 1.0))
    out = []
    won, woff = math.sin(thr * math.pi / 2), math.cos(thr * math.pi / 2)
    for b in range(len(REF_RPM)):
        w = 1.0
        if b > 0:
            w *= _fade(lx, math.log(zone_lo(b)), math.log(zone_hi(b - 1)), True)
        if b < len(REF_RPM) - 1:
            w *= _fade(lx, math.log(zone_lo(b + 1)), math.log(zone_hi(b)), False)
        out.append((w * woff, w * won))
    return out


def band_pitch(rpm, b):
    lo = IDLE_PITCH_MIN if b == 0 else 1.0 / PMAX
    return min(max(rpm / REF_RPM[b], lo), PMAX)


def drive_profile():
    """(rpm, throttle) per control tick."""
    pts = []

    def hold(sec, rpm, thr):
        for _ in range(int(sec / CTRL_DT)):
            pts.append((rpm, thr))

    def ramp(sec, r0, r1, thr, curve=1.0):
        n = int(sec / CTRL_DT)
        for i in range(n):
            t = (i + 1) / n
            pts.append((r0 + (r1 - r0) * (t ** curve), thr))

    hold(2.0, 900.0, 0.0)
    ramp(0.25, 900.0, 4200.0, 1.0, 0.6)  # blip
    ramp(0.7, 4200.0, 900.0, 0.0, 0.5)
    hold(0.8, 900.0, 0.0)
    gear_drop = (0.62, 0.70, 0.76, 0.80)
    rpm = 1500.0
    for g in range(5):
        dur = 1.6 + 0.45 * g
        ramp(dur, rpm, 7300.0, 1.0, 0.85)
        if g < 4:
            rpm = 7300.0 * gear_drop[g]
            ramp(0.08, 7300.0, rpm, 0.15)
    ramp(2.4, 7300.0, 4300.0, 0.0, 1.0)  # lift-off overrun
    for r_hi in (5600.0, 6000.0, 6200.0):  # downshifts with blip
        ramp(0.12, pts[-1][0], r_hi, 0.6)
        ramp(0.9, r_hi, r_hi * 0.72, 0.0)
    ramp(1.5, pts[-1][0], 900.0, 0.0, 0.6)
    hold(1.5, 900.0, 0.0)
    return pts


def load_loop(d, eng, b, load):
    with wave.open(os.path.join(d, f"{eng}_b{b + 1}_{load}.wav"), "rb") as w:
        assert w.getframerate() == SR and w.getnchannels() == 1 and w.getsampwidth() == 2
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0


def render(d, eng, prof):
    loops = {(b, l): load_loop(d, eng, b, l) for b in range(len(REF_RPM)) for l in ("off", "on")}
    spt = int(round(SR * CTRL_DT))
    out = np.zeros(len(prof) * spt)
    pos = {k: 0.0 for k in loops}
    gprev = {k: 0.0 for k in loops}
    thr_s = 0.0
    for i, (rpm, thr) in enumerate(prof):
        thr_s += (thr - thr_s) * 0.35  # the game smooths throttle into the load crossfade
        wts = band_weights(rpm, thr_s)
        ramp = np.arange(spt) / spt
        for b in range(len(REF_RPM)):
            for li, l in enumerate(("off", "on")):
                g = wts[b][li]
                k = (b, l)
                if g < 1e-4 and gprev[k] < 1e-4:
                    gprev[k] = g
                    continue
                x = loops[k]
                n = len(x)
                p = band_pitch(rpm, b)
                idx = pos[k] + p * np.arange(spt)
                pos[k] = (pos[k] + p * spt) % n
                i0 = np.floor(idx).astype(np.int64) % n
                fr = idx - np.floor(idx)
                s = x[i0] * (1 - fr) + x[(i0 + 1) % n] * fr
                out[i * spt:(i + 1) * spt] += s * (gprev[k] + (g - gprev[k]) * ramp)
                gprev[k] = g
    return out * 0.9


SFX_DIR = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "audio", "sfx"))
OVERRUN_RATE = {"i4": 2.0, "v6": 1.2, "v8": 5.0, "hy": 2.5}


def load_sfx(name):
    with wave.open(os.path.join(SFX_DIR, name + ".wav"), "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def add_shot(out, x, at_s, gain):
    i = int(at_s * SR)
    if 0 <= i < len(out):
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n] * gain


def game_layers(out, eng, prof):
    """What CarAudio adds on top of the engine loops in wave 4: gear clunk and bark at each upshift, the turbo whistle and
    blow-off on the V6, and random overrun pops for a while after the lift (same rules and levels as game/audio/car_audio.gd)."""
    rng = np.random.default_rng(7)
    spt = int(round(SR * CTRL_DT))
    clunk = load_sfx("shift_clunk")
    whistle = load_sfx("turbo_whistle_loop")
    bov = load_sfx("blowoff")
    pops = [load_sfx(f"backfire_{i}") for i in (1, 2, 3)]

    def db(d):
        return 10 ** (d / 20.0)

    boost = 0.0
    wpos = 0.0
    thr_peak = 0.0
    cool_bov = 0.0
    on_power = False
    lift_age = -1.0
    last_rpm = prof[0][0]
    peak_rpm = last_rpm
    shift_cool = 0.0
    for i, (rpm, thr) in enumerate(prof):
        t = i * CTRL_DT
        rn = min(max((rpm - 900.0) / 6400.0, 0.0), 1.0)
        peak_rpm = max(rpm, peak_rpm - 3000.0 * CTRL_DT)  # decaying peak: the upshift is a fast fall from it
        shift_cool = max(0.0, shift_cool - CTRL_DT)
        if peak_rpm - rpm > 1100.0 and rpm > 3000.0 and thr > 0.1 and shift_cool <= 0.0:  # the upshift dip
            add_shot(out, clunk, t + 0.06, db(-9.0 - 3.0))
            if rng.random() < 0.8:
                add_shot(out, pops[int(rng.integers(0, 3))], t + 0.06, db(-11.0) * 0.8)
            shift_cool = 0.6
        last_rpm = rpm
        if eng == "v6":
            tgt = thr * smoothstep(0.18, 0.62, rn)
            boost += (tgt - boost) * (1.0 - math.exp(-(2.2 if tgt > boost else 2.8) * CTRL_DT))
            lvl = boost ** 1.6 * 0.5
            if lvl > 0.005:
                p = 0.5 + 1.4 * boost
                idx = wpos + p * np.arange(spt)
                wpos = (wpos + p * spt) % len(whistle)
                out[i * spt:(i + 1) * spt] += whistle[idx.astype(np.int64) % len(whistle)] * lvl
            thr_peak = max(thr, thr_peak - 2.5 * CTRL_DT)
            cool_bov = max(0.0, cool_bov - CTRL_DT)
            if thr < 0.15 and thr_peak > 0.7 and rn > 0.45 and cool_bov <= 0.0 and boost >= 0.3:
                add_shot(out, bov, t, db(-9.0 + 6.0 * (boost - 0.3) / 0.7))
                cool_bov = 1.0
                thr_peak = 0.0
        if thr > 0.6:
            on_power, lift_age = True, -1.0
        elif on_power and thr < 0.12:
            on_power, lift_age = False, 0.0
        elif lift_age >= 0.0:
            lift_age = -1.0 if thr > 0.25 or lift_age > 3.5 else lift_age + CTRL_DT
        if lift_age >= 0.0 and rn > 0.45:
            rate = OVERRUN_RATE[eng] * math.exp(-lift_age / 1.4) * (0.5 + 0.5 * rn)
            if rng.random() < rate * CTRL_DT:
                add_shot(out, pops[int(rng.integers(0, 3))], t + float(rng.uniform(0, 0.05)), db(float(rng.uniform(-13, -8))))
    return out


def write_wav(path, x):
    pcm = np.clip(x * 32767.0, -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def main(argv):
    out_dir = argv[0]
    d = argv[argv.index("--loops") + 1] if "--loops" in argv else LOOP_DIR
    tag = argv[argv.index("--tag") + 1] if "--tag" in argv else "sweep"
    os.makedirs(out_dir, exist_ok=True)
    prof = drive_profile()
    rep = {}
    for eng in ENGINES:
        x = render(d, eng, prof)
        if "--game-layers" in argv:
            x = game_layers(x, eng, prof)
        write_wav(os.path.join(out_dir, f"{tag}_{eng}_sweep.wav"), x)
        rep[eng] = {
            "duration_s": round(len(x) / SR, 2),
            "peak": round(float(np.max(np.abs(x))), 4),
            "rms": round(float(np.sqrt(np.mean(x * x))), 4),
            "clipped": int(np.sum(np.abs(x) >= 0.999)),
            "max_step": round(float(np.max(np.abs(np.diff(x)))), 4),
        }
    with open(os.path.join(out_dir, f"{tag}_report.json"), "w") as f:
        json.dump(rep, f, indent=1)
    print(json.dumps(rep, indent=1))


if __name__ == "__main__":
    main(sys.argv[1:])
