"""Objective checks of the game's audio, because nobody can listen on the build machine.

  py -3.10 tools/audio_levels.py [--md out.md]            shipped files
  py -3.10 tools/audio_levels.py --mix evidence/audio/mix [--md out.md]   the recorded real mix

Shipped files: peak dBFS, RMS dBFS, approximate loudness (LUFS), DC offset (% of full scale), clipped samples
(|x| >= 0.999), leading/trailing silence (below -60 dBFS) and, for loops listed in
game/assets/audio/audio_manifest.json or flagged as loops in game/audio/audio_lib.gd, the seam: value jump and slope
jump between the last and the first sample against the typical step (a click when much larger), and the spectral
distance between the last and the first 46 ms. OGG files are decoded with ffmpeg when it is installed. Also the engine
families: are an inline-4, a V6, a V8 and the 12-cylinder measurably different. Exit 1 when a file clips, has DC offset
above 1 % or a loop seam click.

--mix: the WAVs and CSVs written by the capture scenario `audio_mix` (game/devtools/scenarios/audio_mix.gd): one
Master recording and one stem per bus for every segment. Loudness, loudness range, true peak, clipping, DC, silence
gaps, stereo balance, band balance per stem, engine fundamental against the logged rpm, music ducking, music against
engine, and every marked event (nitro, hits, slide) against the engine. Exit 1 when the Master clips or a check fails.

Loudness is approximate: the BS.1770 K-weighting is applied in the frequency domain, gating as in the standard.
"""
import csv
import glob
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import wave

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
AUDIO = ROOT / "game" / "assets" / "audio"
SILENCE = 10 ** (-60 / 20)
SEAM_MAX = 20.0  # seam value jump / median step
SLOPE_MAX = 40.0  # seam slope jump / median slope change
BANDS = (("sub", 20, 60), ("low", 60, 250), ("mid", 250, 2000), ("high", 2000, 8000), ("air", 8000, 20000))
CYLINDERS = {"i4": 4, "v6": 6, "v8": 8, "hy": 12}
BUS_GAIN_DB = {"music": 20 * np.log10(0.8)}  # stems are recorded before the bus fader (Settings.DEFAULT_VOLUMES)


def read(path) -> tuple:
    with wave.open(str(path), "rb") as w:
        n, ch, sw, rate = w.getnframes(), w.getnchannels(), w.getsampwidth(), w.getframerate()
        raw = w.readframes(n)
    if sw == 2:
        x = np.frombuffer(raw, "<i2").astype(np.float64) / 32768.0
    elif sw == 3:
        b = np.frombuffer(raw, np.uint8).reshape(-1, 3)
        v = (b[:, 0].astype(np.int32) | (b[:, 1].astype(np.int32) << 8) | (b[:, 2].astype(np.int32) << 16))
        x = np.where(v >= 1 << 23, v - (1 << 24), v).astype(np.float64) / float(1 << 23)
    elif sw == 1:
        x = (np.frombuffer(raw, np.uint8).astype(np.float64) - 128.0) / 128.0
    else:
        x = np.frombuffer(raw, "<i4").astype(np.float64) / float(1 << 31)
    return x.reshape(-1, ch), rate


def ffmpeg() -> str:
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    hits = glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg*\*\bin\ffmpeg.exe"))
    return hits[0] if hits else ""


def read_any(path: pathlib.Path):
    """(samples, rate) or None when the file is an OGG and ffmpeg is not installed."""
    if path.suffix.lower() == ".wav":
        return read(path)
    exe = ffmpeg()
    if not exe:
        return None
    with tempfile.TemporaryDirectory() as d:
        out = os.path.join(d, "x.wav")
        subprocess.run([exe, "-v", "error", "-y", "-i", str(path), "-c:a", "pcm_s16le", out], check=True)
        return read(out)


def db(v: float) -> float:
    return 20 * np.log10(max(float(v), 1e-9))


def rms(x) -> float:
    return float(np.sqrt(np.mean(np.square(x)))) if len(x) else 0.0


# --- loudness (approximate BS.1770) -------------------------------------------------

def _k_response(n: int, rate: int) -> np.ndarray:
    """|H(f)|^2 of the K-weighting (high shelf + RLB high pass) on the rfft bins of an n-sample signal."""
    w = np.exp(-2j * np.pi * np.fft.rfftfreq(n))
    k = np.tan(np.pi * 1681.9744509555319 / rate)
    vh = 10 ** (3.99984385397 / 20)
    vb = vh ** 0.499666774155
    q = 0.7071752369554193
    a0 = 1 + k / q + k * k
    shelf = ((vh + vb * k / q + k * k) / a0 + 2 * (k * k - vh) / a0 * w + (vh - vb * k / q + k * k) / a0 * w * w) / \
            (1 + 2 * (k * k - 1) / a0 * w + (1 - k / q + k * k) / a0 * w * w)
    k = np.tan(np.pi * 38.13547087613982 / rate)
    q = 0.5003270373253953
    a0 = 1 + k / q + k * k
    hp = (1 - 2 * w + w * w) / (1 + 2 * (k * k - 1) / a0 * w + (1 - k / q + k * k) / a0 * w * w)
    return np.abs(shelf * hp) ** 2


def k_weight(x: np.ndarray, rate: int) -> np.ndarray:
    h = np.sqrt(_k_response(len(x), rate))
    return np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * h, len(x)) for c in range(x.shape[1])], axis=1)


def _block_power(y: np.ndarray, rate: int, win_s: float, hop_s: float) -> np.ndarray:
    win, hop = int(win_s * rate), int(hop_s * rate)
    if len(y) < win:
        return np.array([float(np.sum(np.mean(np.square(y), axis=0)))]) if len(y) else np.array([])
    c = np.concatenate([np.zeros((1, y.shape[1])), np.cumsum(np.square(y), axis=0)])
    idx = np.arange(0, len(y) - win + 1, hop)
    return np.sum((c[idx + win] - c[idx]) / win, axis=1)


def loudness(x: np.ndarray, rate: int) -> tuple:
    """(integrated LUFS, loudness range LU), approximate."""
    y = k_weight(x, rate)
    p = _block_power(y, rate, 0.4, 0.1)
    lk = -0.691 + 10 * np.log10(np.maximum(p, 1e-12))
    kept = p[lk > -70.0]
    if not len(kept):
        return -70.0, 0.0
    rel = -0.691 + 10 * np.log10(np.mean(kept)) - 10.0
    kept = p[(lk > -70.0) & (lk > rel)]
    integrated = -0.691 + 10 * np.log10(np.mean(kept)) if len(kept) else -70.0
    st = -0.691 + 10 * np.log10(np.maximum(_block_power(y, rate, 3.0, 1.0), 1e-12))
    st = st[st > -70.0]
    if len(st) > 1:
        st = st[st > (-0.691 + 10 * np.log10(np.mean(10 ** ((st + 0.691) / 10))) - 20.0)]
    lra = float(np.percentile(st, 95) - np.percentile(st, 10)) if len(st) > 1 else 0.0
    return float(integrated), lra


def true_peak_db(x: np.ndarray) -> float:
    """Peak of the 4x band-limited interpolation, per channel, in blocks of 2^16 samples."""
    peak = 0.0
    for c in range(x.shape[1]):
        for i in range(0, len(x), 1 << 16):
            blk = x[max(0, i - 256):i + (1 << 16) + 256, c]
            up = np.fft.irfft(np.fft.rfft(blk), len(blk) * 4) * 4  # irfft zero-pads the spectrum: band-limited 4x
            peak = max(peak, float(np.abs(up[512:-512] if len(up) > 2048 else up).max()))
    return db(peak)


def band_levels(x: np.ndarray, rate: int) -> dict:
    mono = x.mean(axis=1)
    spec = np.abs(np.fft.rfft(mono)) ** 2
    f = np.fft.rfftfreq(len(mono), 1 / rate)
    total = float(spec.sum()) + 1e-20
    return {name: round(10 * np.log10(max(float(spec[(f >= lo) & (f < hi)].sum()) / total, 1e-12)), 1) for name, lo, hi in BANDS}


def gaps(x: np.ndarray, rate: int, min_s: float = 0.5) -> list:
    """Stretches of at least min_s below -60 dBFS inside the signal: [(start s, length s)]."""
    quiet = np.abs(x).max(axis=1) < SILENCE
    out, start = [], None
    for i in range(0, len(quiet), 441):
        q = bool(quiet[i:i + 441].all())
        if q and start is None:
            start = i
        if not q and start is not None:
            if (i - start) / rate >= min_s:
                out.append((round(start / rate, 2), round((i - start) / rate, 2)))
            start = None
    if start is not None and (len(quiet) - start) / rate >= min_s:
        out.append((round(start / rate, 2), round((len(quiet) - start) / rate, 2)))
    return out


# --- shipped files ---------------------------------------------------------------------

def loops() -> set:
    out = set()
    try:
        m = json.loads((AUDIO / "audio_manifest.json").read_text(encoding="utf-8"))
        items = m if isinstance(m, list) else m.get("files", m.get("sounds", []))
        if isinstance(items, dict):
            items = [dict(v, path=v.get("path", k)) for k, v in items.items()]
        for it in items:
            if isinstance(it, dict) and it.get("loop"):
                out.add(pathlib.Path(str(it.get("path", it.get("file", "")))).name)
    except (OSError, ValueError):
        pass
    lib = (ROOT / "game" / "audio" / "audio_lib.gd").read_text(encoding="utf-8")
    out.update(pathlib.Path(p).name for p in re.findall(r'\["([^"]+)", true\]', lib))  # the game's own loop flags
    return out


def seam(x: np.ndarray) -> tuple:
    """(value jump / median step, slope jump / median slope change, spectral distance dB of the two ends)."""
    d = np.diff(x, axis=0)
    step = float(np.median(np.abs(d))) + 1e-6
    jump = float(np.abs(x[0] - x[-1]).max()) / step
    dd = float(np.median(np.abs(np.diff(d, axis=0)))) + 1e-6
    slope = float(np.abs((x[1] - x[0]) - 2 * (x[0] - x[-1]) + (x[-1] - x[-2])).max()) / dd
    n = min(2048, len(x) // 4)
    win = np.hanning(n)
    a = np.abs(np.fft.rfft(x[:n].mean(axis=1) * win)) + 1e-9
    b = np.abs(np.fft.rfft(x[-n:].mean(axis=1) * win)) + 1e-9
    return round(jump, 1), round(slope, 1), round(float(np.mean(np.abs(20 * np.log10(a / b))[:n // 8])), 1)


def check(path: pathlib.Path, loop_names: set):
    got = read_any(path)
    if got is None:
        return None
    x, rate = got
    mono = np.abs(x).max(axis=1)
    loud = np.nonzero(mono > SILENCE)[0]
    r = {
        "file": str(path.relative_to(AUDIO)).replace("\\", "/"),
        "seconds": round(len(x) / rate, 2),
        "peak_db": round(db(np.abs(x).max()), 2),
        "rms_db": round(db(rms(x)), 2),
        "lufs": round(loudness(x, rate)[0], 1),
        "dc_pct": round(float(np.abs(x.mean(axis=0)).max()) * 100, 3),
        "clipped": int((np.abs(x) >= 0.999).sum()),
        "lead_s": round(float(loud[0] / rate if loud.size else len(mono) / rate), 3),
        "trail_s": round(float((len(mono) - 1 - loud[-1]) / rate if loud.size else 0.0), 3),
        "loop": path.name in loop_names,
        "seam": None,
    }
    if r["loop"] and len(x) > 8:
        r["seam"] = seam(x)
    # An OGG is lossy: its ends cannot meet to the sample, so only the WAV loops are held to the click limits.
    seam_ok = r["seam"] is None or path.suffix.lower() != ".wav" or (r["seam"][0] <= SEAM_MAX and r["seam"][1] <= SLOPE_MAX)
    r["ok"] = r["clipped"] == 0 and r["dc_pct"] <= 1.0 and seam_ok
    return r


def engine_families() -> list:
    """Per band and load: fundamental (Hz) of each family and the spectral distance between families (dB, third octaves)."""
    rows = []
    edges = 25.0 * 2 ** (np.arange(0, 28) / 3.0)
    for band in range(1, 7):
        spec = {}
        for eng in CYLINDERS:
            x, rate = read(AUDIO / "engine" / f"{eng}_b{band}_on.wav")
            mag = np.abs(np.fft.rfft(x[:, 0])) ** 2
            f = np.fft.rfftfreq(len(x), 1 / rate)
            oct3 = np.array([mag[(f >= lo) & (f < hi)].sum() for lo, hi in zip(edges[:-1], edges[1:])]) + 1e-12
            spec[eng] = (10 * np.log10(oct3 / oct3.sum()), float(f[1 + int(np.argmax(mag[1:2000]))]),
                         float((f * mag).sum() / mag.sum()))
        names = list(CYLINDERS)
        dist = {f"{a}-{b}": round(float(np.mean(np.abs(np.clip(spec[a][0], -60, 0) - np.clip(spec[b][0], -60, 0)))), 1)
                for i, a in enumerate(names) for b in names[i + 1:]}
        rows.append({"band": band, "strongest_hz": {e: round(spec[e][1]) for e in names},
                     "centroid_hz": {e: round(spec[e][2]) for e in names}, "distance_db": dist})
    return rows


def files_report() -> tuple:
    loop_names = loops()
    rows, skipped = [], []
    for p in sorted(list(AUDIO.rglob("*.wav")) + list(AUDIO.rglob("*.ogg"))):
        r = check(p, loop_names)
        if r is None:
            skipped.append(str(p.relative_to(AUDIO)))
        else:
            rows.append(r)
    lines = ["| file | s | peak dBFS | RMS dBFS | LUFS (approx.) | DC % | clipped | lead s | trail s | seam jump | seam slope | seam spectrum dB | ok |",
             "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        s = r["seam"] or ("", "", "")
        lines.append(f"| {r['file']} | {r['seconds']} | {r['peak_db']} | {r['rms_db']} | {r['lufs']} | {r['dc_pct']} | {r['clipped']} | "
                     f"{r['lead_s']} | {r['trail_s']} | {s[0]} | {s[1]} | {s[2]} | {'yes' if r['ok'] else 'NO'} |")
    fam = engine_families()
    lines += ["", "Engine families, on-load loops: strongest line (Hz) and mean third-octave distance between families (dB).", "",
              "| band | i4 Hz | v6 Hz | v8 Hz | hy Hz | " + " | ".join(fam[0]["distance_db"]) + " |", "|---|---|---|---|---|" + "---|" * len(fam[0]["distance_db"])]
    for r in fam:
        lines.append(f"| {r['band']} | " + " | ".join(str(r["strongest_hz"][e]) for e in CYLINDERS) + " | " +
                     " | ".join(str(v) for v in r["distance_db"].values()) + " |")
    failing = sum(not r["ok"] for r in rows)
    lines += ["", f"{len(rows)} files checked, {failing} failing" + (f"; not decoded (ffmpeg not installed): {skipped}" if skipped else "")]
    return "\n".join(lines), failing, rows, fam


# --- the recorded mix ---------------------------------------------------------------------

def _csv(path: pathlib.Path) -> list:
    if not path.exists():
        return []
    with open(path, newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def _stem(mix: pathlib.Path, seg: str, bus: str):
    p = mix / f"{seg}_{bus}.wav"
    return read(p) if p.exists() else (None, 0)


def _win(x, rate, t0, t1):
    return x[max(0, int(t0 * rate)):max(0, int(t1 * rate))] if x is not None else np.zeros((0, 2))


def _lvl(x, rate, t0, t1) -> float:
    return round(db(rms(_win(x, rate, t0, t1))), 1)


def engine_pitch(eng, rate, log: list, cylinders: int, col: str = "rpm_abs") -> dict:
    """Engine stem against the logged rpm column `col` (rpm_abs: the audio's own rpm, rpm_true: the car's rpm): for
    every 0.2 s frame the strongest firing-order line near the expected fundamental (rpm/60 * cylinders/2). Returns
    the median error in cents, the share of frames within 60 cents and the correlation of measured and expected pitch."""
    if eng is None or not log:
        return {}
    mono = eng.mean(axis=1)
    n = 8192
    got, want = [], []
    t = np.array([float(r["t"]) for r in log])
    rpm = np.array([float(r[col]) for r in log])
    for start in range(0, len(mono) - n, int(0.2 * rate)):
        tc = (start + n / 2) / rate
        i = int(np.searchsorted(t, tc))
        if i <= 2 or i >= len(t) - 2:
            continue
        r = rpm[i]
        if r < 900 or abs(rpm[min(i + 6, len(rpm) - 1)] - rpm[max(i - 6, 0)]) > 0.08 * r:  # skip idle and fast sweeps (the line smears)
            continue
        f0 = r / 60.0 * cylinders / 2.0
        seg = mono[start:start + n] * np.hanning(n)
        if rms(seg) < 1e-4:
            continue
        mag = np.abs(np.fft.rfft(seg, n * 4))
        f = np.fft.rfftfreq(n * 4, 1 / rate)
        best = None
        for h in (1.0, 0.5, 2.0):  # the firing line, or its half order / second harmonic when that is the strong one
            m = (f > f0 * h * 0.84) & (f < f0 * h * 1.19)
            if m.any():
                k = int(np.argmax(mag[m]))
                cand = (float(mag[m][k]), float(f[m][k]) / h)
                best = cand if best is None or cand[0] > best[0] else best
        got.append(best[1])
        want.append(f0)
    if len(got) < 5:
        return {"frames": len(got)}
    cents = 1200 * np.log2(np.array(got) / np.array(want))
    return {"frames": len(got), "median_cents": round(float(np.median(np.abs(cents))), 1),
            "within_60_cents_pct": round(float(np.mean(np.abs(cents) < 60) * 100), 1),
            "corr": round(float(np.corrcoef(np.log(got), np.log(want))[0, 1]), 3)}


def gear_steps(log: list) -> dict:
    """Upshifts in the log: how far the logged engine rpm falls within 0.4 s of each (the audible step)."""
    drops = []
    for i in range(1, len(log)):
        if int(log[i]["gear"]) > int(log[i - 1]["gear"]) and float(log[i]["speed_kmh"]) > 20:
            t0 = float(log[i]["t"])
            before = float(log[max(i - 3, 0)]["rpm_abs"])
            after = min(float(r["rpm_abs"]) for r in log[i:i + 40] if float(r["t"]) - t0 < 0.4)
            drops.append(1 - after / max(before, 1.0))
    return {"upshifts": len(drops), "median_rpm_drop_pct": round(float(np.median(drops)) * 100, 1) if drops else 0.0}


def time_map(ui, rate, marks: dict) -> tuple:
    """(a, b) with file time = a * game time + b, from the two sync clicks on the UI stem (the Dummy audio driver the
    capture runs on mixes slower than real time). (1, 0) when a click is not found."""
    def onset(t):
        w0 = max(0, int((t * 0.95 - 1.0) * rate))
        seg = np.abs(_win(ui, rate, t * 0.95 - 1.0, t + 0.5)).max(axis=1) if ui is not None else np.zeros(0)
        hits = np.nonzero(seg > 0.02)[0]
        if not len(hits):
            return None
        last_start = hits[np.nonzero(np.diff(np.concatenate([[-rate], hits])) > rate // 10)[0][-1]]  # start of the last burst
        return (w0 + int(last_start)) / rate
    if "sync_a" not in marks or "sync_b" not in marks:
        return 1.0, 0.0
    fa, fb = onset(marks["sync_a"]), onset(marks["sync_b"])
    if fa is None or fb is None or fb <= fa:
        return 1.0, 0.0
    a = (fb - fa) / (marks["sync_b"] - marks["sync_a"])
    return a, fa - a * marks["sync_a"]


def segment_report(mix: pathlib.Path, seg: str) -> tuple:
    out, fails = [], []
    master, rate = _stem(mix, seg, "master")
    if master is None:
        return [], [f"{seg}: no master recording"]
    lufs, lra = loudness(master, rate)
    tp = true_peak_db(master)
    clipped = int((np.abs(master) >= 0.999).sum())
    bal = db(rms(master[:, 0])) - db(rms(master[:, -1]))
    quiet = gaps(master, rate)
    out += [f"### {seg} ({round(len(master) / rate, 1)} s)", "",
            f"- Master: {round(lufs, 1)} LUFS (approx.), range {round(lra, 1)} LU, sample peak {round(db(np.abs(master).max()), 1)} dBFS, "
            f"true peak {round(tp, 1)} dBTP, clipped samples {clipped}, DC {round(float(np.abs(master.mean(axis=0)).max()) * 100, 3)} %, "
            f"left minus right {round(bal, 1)} dB, silent gaps of 0.5 s and more: {quiet or 'none'}"]
    if clipped:
        fails.append(f"{seg}: Master clips ({clipped} samples)")
    if tp > -1.0:
        fails.append(f"{seg}: true peak {round(tp, 1)} dBTP (limit -1)")
    stems = {}
    out += ["", "| stem | RMS dBFS | peak dBFS | " + " | ".join(b[0] for b in BANDS) + " |", "|---|---|---|" + "---|" * len(BANDS)]
    for bus in ("master", "music_pre", "music", "sfx", "engine", "ui"):
        x, r = _stem(mix, seg, bus)
        if x is None:
            continue
        stems[bus] = x
        if rms(x) < 1e-6:
            out.append(f"| {bus} | silent | | " + " | " * len(BANDS))
            continue
        bl = band_levels(x, r)
        out.append(f"| {bus} | {round(db(rms(x)), 1)} | {round(db(np.abs(x).max()), 1)} | " + " | ".join(str(bl[b[0]]) for b in BANDS) + " |")
    log = _csv(mix / f"{seg}.csv")
    marks = {r["event"]: float(r["t"]) for r in _csv(mix / f"{seg}_marks.csv")}
    ta, tb = time_map(stems.get("ui"), rate, marks)
    if log and "t_audio" in log[0]:
        # the mixer's own clock, logged every frame: the Dummy driver's lag is not linear, so the clicks are not enough
        gt = np.array([float(r["t"]) for r in log])
        at = np.maximum.accumulate(np.array([float(r["t_audio"]) for r in log]))
        marks = {k: float(np.interp(v, gt, at)) for k, v in marks.items()}
        for r, a in zip(log, at):
            r["t"] = a
        out += ["", f"- Clock: logged audio clock, {round(float((gt - at).max() - (gt - at).min()), 2)} s of mixer lag corrected."]
    else:
        out += ["", f"- Clock: file time = {round(ta, 4)} x game time + {round(tb, 3)} s (sync clicks)."]
        marks = {k: ta * v + tb for k, v in marks.items()}
        for r in log:
            r["t"] = ta * float(r["t"]) + tb
    eng, sfx, mus, pre = stems.get("engine"), stems.get("sfx"), stems.get("music"), stems.get("music_pre")
    if log and eng is not None and "go" in marks:
        go = marks["go"]
        end = marks.get("finish", len(master) / rate)
        racing = (go + 3.0, min(end, go + 40.0))
        e, m = _lvl(eng, rate, *racing), _lvl(mus, rate, *racing) + BUS_GAIN_DB["music"]
        out += ["", f"- Racing (GO+3 s on): engine stem {e} dBFS, SFX stem {_lvl(sfx, rate, *racing)} dBFS, music after ducking and fader {round(m, 1)} dBFS: "
                    f"music is {round(m - e, 1)} dB against the engine."]
        if m - e > -3.0:
            fails.append(f"{seg}: music is not under the engine at speed ({round(m - e, 1)} dB against it)")
        if _lvl(sfx, rate, *racing) - e > 3.0:
            fails.append(f"{seg}: the effects bed is {round(_lvl(sfx, rate, *racing) - e, 1)} dB above the engine over the race")
        if pre is not None and rms(_win(pre, rate, *racing)) > 1e-5:
            duck_race = _lvl(mus, rate, *racing) - _lvl(pre, rate, *racing)
            duck_grid = _lvl(mus, rate, max(go - 6.0, 0.0), max(go - 3.0, 0.5)) - _lvl(pre, rate, max(go - 6.0, 0.0), max(go - 3.0, 0.5))
            out.append(f"- Music ducking (stem after the music bed minus before): {round(duck_grid, 1)} dB on the grid, {round(duck_race, 1)} dB while racing.")
        cyl = 8  # the capture drives the default race car (Noctra Sable R, V8 loops: EngineLayers.engine_for_spec)
        ep = engine_pitch(eng, rate, log, cyl)
        gs = gear_steps(log)
        out.append(f"- Engine pitch against logged rpm ({cyl} cylinders): {ep}. Upshifts: {gs}.")
        if ep.get("frames", 0) >= 5 and (ep["within_60_cents_pct"] < 80.0 or ep["corr"] < 0.9):
            fails.append(f"{seg}: engine pitch does not follow rpm ({ep})")
        if "rpm_true" in log[0]:
            # the car's own rpm: includes the audio smoothing lag and the upshift dip, which the pitch is meant to follow
            et = engine_pitch(eng, rate, log, cyl, "rpm_true")
            out.append(f"- Engine pitch against the car's true rpm (rpm_true, {cyl} cylinders): {et}.")
        rows = []
        lt = np.array([float(r["t"]) for r in log])
        nitro_t = lt[np.array([int(r["nitro"]) for r in log]) == 1]
        if len(nitro_t) > 20 and sfx is not None:  # the frames the log says nitro burned, not the moment it was asked for
            on = db(rms(np.concatenate([_win(sfx, rate, a, a + 0.1) for a in nitro_t[::6]])))
            eng_on = db(rms(np.concatenate([_win(eng, rate, a, a + 0.1) for a in nitro_t[::6]])))
            rows.append(("nitro (burning)", "", round(on, 1), "", round(eng_on, 1), round(on - eng_on, 1)))
            if on - eng_on < -3.0:
                fails.append(f"{seg}: nitro is masked ({round(on - eng_on, 1)} dB against the engine)")
        for ev, name in (("touch_900", "touch (paint rub)"), ("hit_1500", "light hit"), ("hit_9000", "heavy hit"), ("hit_20000", "crash")):
            if ev not in marks or sfx is None:
                continue
            t = marks[ev]
            # a hit is a transient: its 50 ms peak level against the bed just before it and against the engine then
            frames = [db(rms(_win(sfx, rate, a, a + 0.05))) for a in np.arange(t - 0.05, t + 0.35, 0.025)]
            bed = float(np.median([db(rms(_win(sfx, rate, a, a + 0.05))) for a in np.arange(t - 1.2, t - 0.15, 0.05)]))
            hit, engine_then = max(frames), _lvl(eng, rate, t - 0.3, t + 0.3)
            rows.append((name, round(bed, 1), round(hit, 1), round(hit - bed, 1), engine_then, round(hit - engine_then, 1)))
            if not ev.startswith("touch") and (hit - bed < 6.0 or hit - engine_then < 0.0):  # a touch is meant to be quiet: reported, not gated
                fails.append(f"{seg}: {name} is masked (rises {round(hit - bed, 1)} dB over the bed, {round(hit - engine_then, 1)} dB against the engine)")
        if rows:
            out += ["", "| event | SFX stem before dBFS | during dBFS | rise dB | engine stem then dBFS | event minus engine dB |", "|---|---|---|---|---|---|"]
            out += [f"| {' | '.join(str(v) for v in r)} |" for r in rows]
        speed = np.array([float(r["speed_kmh"]) for r in log])
        t = np.array([float(r["t"]) for r in log])
        if sfx is not None and "slip" in log[0]:
            # Wind alone: frames with the tyres gripping, no nitro, away from the marked events and the one-shots (the
            # quietest half of the frames in each speed class, so a blow-off or backfire does not count as wind).
            calm = (np.array([float(r["slip"]) for r in log]) < 0.25) & (np.array([int(r["nitro"]) for r in log]) == 0)
            for ev_t in marks.values():
                calm &= np.abs(t - ev_t) > 2.5
            def bed(sel):  # noqa: E306
                lv = sorted(db(rms(_win(sfx, rate, a, a + 0.1))) for a in t[sel][::6])
                return round(float(np.mean(lv[:max(len(lv) // 2, 1)])), 1) if lv else None
            slow, fast = bed(calm & (speed > 60) & (speed < 110)), bed(calm & (speed > 170))
            if slow is not None and fast is not None:
                out.append(f"- Wind (SFX stem with the tyres gripping, no nitro, no event): {slow} dBFS at 60-110 km/h, {fast} dBFS above 170 km/h: "
                           f"it rises {round(fast - slow, 1)} dB with speed. Engine stem above 170 km/h: {bed(calm & (speed > 170)) is not None and _lvl(eng, rate, *racing)} dBFS.")
                if fast - slow < 3.0:
                    fails.append(f"{seg}: wind does not rise with speed ({slow} to {fast} dBFS)")
            slide = np.array([float(r["slip"]) for r in log]) > 0.6
            if slide.sum() > 20:
                lv = db(rms(np.concatenate([_win(sfx, rate, a, a + 0.1) for a in t[slide & (np.array([int(r["nitro"]) for r in log]) == 0)][::4]])))
                out.append(f"- Tyres sliding (slip above 0.6, {int(slide.sum())} frames): SFX stem {round(lv, 1)} dBFS, {round(lv - e, 1)} dB against the engine.")
                if lv - e > 6.0:
                    fails.append(f"{seg}: sliding tyres are {round(lv - e, 1)} dB above the engine")
        if pre is not None:
            # music stem minus the music before the bus effects, per half second: the bed (scripted gain) is what it measures
            duck_t = [_lvl(mus, rate, a, a + 0.5) - _lvl(pre, rate, a, a + 0.5) for a in np.arange(racing[0], racing[1], 0.5)]
            worst = min(duck_t, default=0.0)
            swing = (max(duck_t) - worst) if duck_t else 0.0
            out.append(f"- Deepest music duck in any half second while racing: {round(worst, 1)} dB; level swing over the race {round(swing, 1)} dB.")
            if worst < -6.0:
                fails.append(f"{seg}: the music is ducked {round(worst, 1)} dB while racing (limit -6)")
            if swing > 3.0:
                fails.append(f"{seg}: the music pumps (level swings {round(swing, 1)} dB while racing)")
    return out, fails


def mix_report(mix: pathlib.Path) -> tuple:
    lines, fails = [], []
    for seg in ("menu", "garage", "race", "pursuit"):
        seg_lines, seg_fails = segment_report(mix, seg)
        lines += seg_lines + [""]
        fails += seg_fails
    lufs = {}
    for seg in ("menu", "race", "pursuit"):
        x, r = _stem(mix, seg, "master")
        if x is not None:
            lufs[seg] = loudness(x, r)[0]
    if "menu" in lufs and "race" in lufs:
        gap = lufs["race"] - lufs["menu"]
        lines += [f"Race against menu loudness: {round(gap, 1)} LU.", ""]
        if abs(gap) > 4.0:
            fails.append(f"the race is {round(gap, 1)} LU away from the menu (limit 4)")
    lines += ["Failing checks: " + ("; ".join(fails) if fails else "none")]
    return "\n".join(lines), len(fails)


def main() -> int:
    if "--mix" in sys.argv:
        text, failing = mix_report(pathlib.Path(sys.argv[sys.argv.index("--mix") + 1]).resolve())
    else:
        text, failing, _rows, _fam = files_report()
    if "--md" in sys.argv:
        pathlib.Path(sys.argv[sys.argv.index("--md") + 1]).write_text(text + "\n", encoding="utf-8")
    print(text)
    return 1 if failing else 0


if __name__ == "__main__":
    sys.exit(main())
