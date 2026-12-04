#!/usr/bin/env python3
"""Before/after numbers for the wave 4 engine loops, against the real recordings' envelopes (data/engine_character.json).

Per family and load, over the six bands:
- lsd_db: log-spectral distance (RMS of dB differences, 1/3-octave, above 500 Hz and below 8 kHz) between the loop and the
  measured real-exhaust curve for that rpm (the same curve the synthesis is pulled toward: a check that the pull worked,
  not an independent test; the V12 and V6 curves are mixes of the sports car and V8 recordings).
- centroid_hz, hf_share_db (energy above 1.5 kHz relative to the total), peak, rms.
Also on_off_hf_gap_db: how much brighter the on-load loop is than the off-load loop (higher = clearer load difference),
and the centroid order of the families.

Run: py -3.10 tools/audio_synth/wave4_metrics.py <before_loop_dir> <after_loop_dir> <out.json> [<chart.png>]
"""
import json
import os
import sys
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REF_RPM = (1500, 2100, 2880, 4020, 5520, 7200)
FAM = {"i4": ("i4",), "v6": ("v8", "sc"), "v8": ("v8",), "hy": ("sc",)}


def load(p):
    with wave.open(p, "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0, w.getframerate()


def thirds(x, sr, centres):
    sp = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1.0 / sr)
    ref = sp[(f >= 125) & (f < 500)].sum() + 1e-12
    e = np.array([sp[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))].sum() + 1e-12 for c in centres])
    return 10 * np.log10(e / ref), sp, f


def analyse(d, ch):
    centres = np.array(ch["centres_hz"])
    sel = (centres > 500) & (centres < 8000)
    out = {}
    for eng, srcs in FAM.items():
        for load_ in ("on", "off"):
            rows = []
            for b in range(6):
                x, sr = load(os.path.join(d, f"{eng}_b{b + 1}_{load_}.wav"))
                t = b / 5.0
                tgt = np.mean([np.array(ch["curves_db"][s]["idle"]) * (1 - t) + np.array(ch["curves_db"][s]["rev"]) * t for s in srcs], axis=0)
                cur, sp, f = thirds(x, sr, centres)
                rows.append({
                    "lsd_db": float(np.sqrt(np.mean((cur[sel] - tgt[sel]) ** 2))),
                    "centroid_hz": float((f * sp).sum() / sp.sum()),
                    "hf_share_db": float(10 * np.log10(sp[f > 1500].sum() / sp.sum() + 1e-12)),
                    "peak": float(np.max(np.abs(x))), "rms": float(np.sqrt(np.mean(x * x))),
                })
            out[f"{eng}_{load_}"] = {k: round(float(np.mean([r[k] for r in rows])), 3) for k in rows[0]}
    for eng in FAM:
        out[f"{eng}_on_off_hf_gap_db"] = round(out[f"{eng}_on"]["hf_share_db"] - out[f"{eng}_off"]["hf_share_db"], 2)
    return out


def chart(path, before, after, ch):
    from PIL import Image, ImageDraw
    centres = np.array(ch["centres_hz"])
    W, H = 420, 220
    img = Image.new("RGB", (2 * W + 30, 2 * H + 50), (20, 20, 24))
    d = ImageDraw.Draw(img)
    for k, (eng, band, name) in enumerate((("v8", 3, "V8 on-load band 4"), ("i4", 3, "I4 on-load band 4"), ("hy", 5, "V12 on-load band 6"), ("v6", 3, "V6 on-load band 4"))):
        x0, y0 = 10 + (k % 2) * (W + 10), 30 + (k // 2) * (H + 24)
        d.rectangle([x0, y0, x0 + W, y0 + H], fill=(8, 8, 10))
        d.text((x0 + 4, y0 - 14), f"{name}: real (white), before (red), after (green); 1/3-octave dB re 125-500 Hz", fill=(230, 230, 230))
        t = band / 5.0
        tgt = np.mean([np.array(ch["curves_db"][s]["idle"]) * (1 - t) + np.array(ch["curves_db"][s]["rev"]) * t for s in FAM[eng]], axis=0)
        series = [(tgt, (255, 255, 255))]
        for dd, col in ((before, (230, 90, 90)), (after, (110, 230, 140))):
            x, sr = load(os.path.join(dd, f"{eng}_b{band + 1}_on.wav"))
            series.append((thirds(x, sr, centres)[0], col))
        for ys, col in series:
            pts = [(x0 + i * W / (len(centres) - 1), y0 + H - float(np.clip(v + 50.0, 0, 50)) / 50.0 * H) for i, v in enumerate(ys)]
            d.line(pts, fill=col, width=2)
    img.save(path)


def main(argv):
    ch = json.load(open(os.path.join(HERE, "data", "engine_character.json")))
    before, after = analyse(argv[0], ch), analyse(argv[1], ch)
    with open(argv[2], "w") as f:
        json.dump({"before": before, "after": after}, f, indent=1)
    if len(argv) > 3:
        chart(argv[3], argv[0], argv[1], ch)
    keys = [k for k in after if k.endswith("_on") or k.endswith("_off")]
    for k in keys:
        print(f"{k:8s} lsd {before[k]['lsd_db']:5.1f} -> {after[k]['lsd_db']:5.1f} dB   centroid {before[k]['centroid_hz']:6.0f} -> {after[k]['centroid_hz']:6.0f} Hz")
    for eng in FAM:
        print(eng, "on/off HF gap", before[f"{eng}_on_off_hf_gap_db"], "->", after[f"{eng}_on_off_hf_gap_db"])


if __name__ == "__main__":
    main(sys.argv[1:])
