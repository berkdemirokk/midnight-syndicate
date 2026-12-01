"""Objective level check of the game's WAV files (nobody has listened to them yet).

Usage: py -3.10 tools/audio_levels.py [--md out.md]
Per file: peak dBFS, RMS dBFS, DC offset (% of full scale), clipped samples (|x| >= 0.999), leading/trailing silence
(below -60 dBFS) and, for loops listed in game/assets/audio/audio_manifest.json, the seam jump between the last and the
first sample (a click when it is much larger than the typical sample-to-sample step). Exit 1 when any file clips,
has DC offset above 1 % or a loop seam click.
"""
import json
import pathlib
import sys
import wave

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
AUDIO = ROOT / "game" / "assets" / "audio"
SILENCE = 10 ** (-60 / 20)


def read(path: pathlib.Path) -> tuple:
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


def db(v: float) -> float:
    return 20 * np.log10(max(v, 1e-9))


def loops() -> set:
    try:
        m = json.loads((AUDIO / "audio_manifest.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return set()
    out = set()
    items = m if isinstance(m, list) else m.get("files", m.get("sounds", []))
    if isinstance(items, dict):
        items = [dict(v, path=v.get("path", k)) for k, v in items.items()]
    for it in items:
        if isinstance(it, dict) and it.get("loop"):
            out.add(pathlib.Path(str(it.get("path", it.get("file", "")))).name)
    return out


def check(path: pathlib.Path, loop_names: set) -> dict:
    x, rate = read(path)
    mono = np.abs(x).max(axis=1)
    loud = np.nonzero(mono > SILENCE)[0]
    lead = (loud[0] / rate) if loud.size else len(mono) / rate
    trail = ((len(mono) - 1 - loud[-1]) / rate) if loud.size else 0.0
    r = {
        "file": str(path.relative_to(AUDIO)).replace("\\", "/"),
        "seconds": round(len(x) / rate, 2),
        "peak_db": round(db(float(np.abs(x).max())), 2),
        "rms_db": round(db(float(np.sqrt(np.mean(x ** 2)))), 2),
        "dc_pct": round(float(np.abs(x.mean(axis=0)).max()) * 100, 3),
        "clipped": int((np.abs(x) >= 0.999).sum()),
        "lead_s": round(float(lead), 3),
        "trail_s": round(float(trail), 3),
        "loop": path.name in loop_names,
        "seam_ratio": None,
    }
    if r["loop"] and len(x) > 2:
        step = float(np.median(np.abs(np.diff(x, axis=0)))) + 1e-6
        r["seam_ratio"] = round(float(np.abs(x[0] - x[-1]).max()) / step, 1)
    r["ok"] = r["clipped"] == 0 and r["dc_pct"] <= 1.0 and (r["seam_ratio"] is None or r["seam_ratio"] <= 20.0)
    return r


def main() -> int:
    loop_names = loops()
    rows = [check(p, loop_names) for p in sorted(AUDIO.rglob("*.wav"))]
    skipped = sorted(str(p.relative_to(AUDIO)) for p in AUDIO.rglob("*.ogg"))
    head = "| file | s | peak dBFS | RMS dBFS | DC % | clipped | lead s | trail s | loop seam | ok |"
    lines = [head, "|---|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        lines.append(f"| {r['file']} | {r['seconds']} | {r['peak_db']} | {r['rms_db']} | {r['dc_pct']} | {r['clipped']} | "
                     f"{r['lead_s']} | {r['trail_s']} | {'' if r['seam_ratio'] is None else r['seam_ratio']} | "
                     f"{'yes' if r['ok'] else 'NO'} |")
    table = "\n".join(lines)
    if "--md" in sys.argv:
        pathlib.Path(sys.argv[sys.argv.index("--md") + 1]).write_text(table + "\n", encoding="utf-8")
    print(table)
    print(f"{len(rows)} wav checked, {sum(not r['ok'] for r in rows)} failing; not decoded (no ogg decoder): {skipped}")
    return 1 if any(not r["ok"] for r in rows) else 0


if __name__ == "__main__":
    sys.exit(main())
