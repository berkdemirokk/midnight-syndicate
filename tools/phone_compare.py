"""The phone loop: screen recordings from the iPhone in, numbers and one side-by-side sheet out.

Usage: py -3.10 tools/phone_compare.py build63=<video> carx=<video> nfs=<video> [--at build63=12.5,31] [--frames 6] [--out <folder>]
       py -3.10 tools/phone_compare.py --self-test

The first video is ours. Per video: real fps (a picture counts only when it changed, so a 30 fps game inside a 60 fps file
reads 30), the slowest second, pictures held longer than 50 and 100 ms, and how much the whole picture trembles up and down.
Seconds that stand still (menus, loading) are left out. --at picks the moments of a video by hand, for the same view in each game.

Recordings of other games are their studios' pictures: they stay in phone_recordings/ (git-ignored), to look at, never to
publish and never as material.
"""
import json
import os
import subprocess
import sys
import tempfile
import time

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "phone_recordings")
SMALL_W = 480  # px, the copy the numbers are read from
CELL_W = 860  # px, one picture on the sheet
MOVING_FPS = 6  # a second with fewer changed pictures is a menu or a loading screen
HELD_MS, STUCK_MS = 50.0, 100.0


def run(*cmd: str) -> bytes:
    return subprocess.run(cmd, check=True, stdout=subprocess.PIPE).stdout


def still(path: str, t: float, w: int = 0) -> Image.Image:
    vf = ["-vf", "scale=%d:-2" % w] if w else []
    raw = run("ffmpeg", "-v", "error", "-ss", "%.3f" % max(t, 0.0), "-i", path, "-frames:v", "1", *vf, "-f", "image2pipe", "-c:v", "png", "-")
    return Image.fromarray(cv2.cvtColor(cv2.imdecode(np.frombuffer(raw, np.uint8), cv2.IMREAD_COLOR), cv2.COLOR_BGR2RGB))


def read(path: str) -> dict:
    """Times and per-picture measures of one video."""
    times = sorted(float(x.split(",")[0]) for x in run("ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "packet=pts_time", "-of", "csv=p=0", path).decode().split() if x[:1].isdigit())
    transfer = run("ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=color_transfer", "-of", "csv=p=0", path).decode()
    if "2084" in transfer or "b67" in transfer:
        print("  note: HDR recording, its colours on the sheet are not what the phone showed")
    w, h = still(path, 0.0, SMALL_W).size
    pipe = subprocess.Popen(["ffmpeg", "-v", "error", "-i", path, "-map", "0:v:0", "-fps_mode", "passthrough", "-vf", "scale=%d:%d,format=gray" % (w, h), "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
    change, sharp, shift, prev = [], [], [], None
    part = (slice(0, int(h * 0.6)), slice(w // 4, w - w // 4))  # the far world: no road rushing by, no buttons
    window = cv2.createHanningWindow((part[1].stop - part[1].start, part[0].stop), cv2.CV_32F)
    while True:
        raw = pipe.stdout.read(w * h)
        if len(raw) < w * h:
            break
        img = np.frombuffer(raw, np.uint8).reshape(h, w).astype(np.float32)
        change.append(0.0 if prev is None else float(np.abs(img - prev).mean()))
        shift.append(0.0 if prev is None else cv2.phaseCorrelate(prev[part], img[part], window)[0][1] / h)
        sharp.append(float(cv2.Laplacian(img, cv2.CV_32F).var()))
        prev = img
    pipe.wait()
    n = min(len(times), len(change))
    return {"t": np.array(times[:n]) - times[0], "change": np.array(change[:n]), "shift": np.array(shift[:n]), "sharp": np.array(sharp[:n])}


def measure(v: dict) -> dict:
    t, change = v["t"], v["change"]
    new = change > max(0.3, 0.15 * float(np.percentile(change, 75)))  # below: the same picture again, with the encoder's noise
    secs = np.bincount(t[new].astype(int), minlength=int(t[-1]) + 1)[: max(int(t[-1]), 1)]  # the last, partial second is out
    moving = secs >= MOVING_FPS
    inner = moving & np.r_[True, moving[:-1]] & np.r_[moving[1:], True]  # a second next to a still one is only partly driven
    inner = inner if inner.any() else moving
    v["moving"] = moving
    if not moving.any():
        return {"fps": 0.0, "note": "nothing moves in this recording"}
    tn = t[new]
    gap = np.diff(tn) * 1000.0
    in_drive = np.r_[inner, False][np.minimum(tn[1:].astype(int), len(inner))]
    gap = gap[in_drive]
    dy = v["shift"][new]
    wobble = (dy[1:-1] - 0.5 * (dy[:-2] + dy[2:]))[np.r_[inner, False][np.minimum(tn[1:-1].astype(int), len(inner))]]
    return {"fps": round(float(secs[inner].mean()), 1), "slowest_second_fps": int(secs[inner].min()), "held_over_50_ms": int((gap > HELD_MS).sum()),
        "held_over_100_ms": int((gap > STUCK_MS).sum()), "longest_ms": round(float(gap.max()), 1) if gap.size else 0.0, "driven_s": int(inner.sum()),
        "tremble_permille_of_height": round(1000.0 * float(np.sqrt(np.median(wobble ** 2) / 0.455)), 2) if wobble.size else 0.0}


def moments(v: dict, n: int) -> list:
    """n moments spread over the driven part, each on the sharpest picture near it."""
    secs = np.flatnonzero(v["moving"])
    if not secs.size:
        return []
    out = []
    for k in range(n):
        want = secs[min(int((k + 0.5) / n * secs.size), secs.size - 1)] + 0.5
        near = np.flatnonzero(np.abs(v["t"] - want) < 0.4)
        out.append(float(v["t"][near[np.argmax(v["sharp"][near])]]) if near.size else float(want))
    return out


def look(img: Image.Image) -> list:
    """Darkest and brightest 5 %, middle (0-100) and mean saturation (0-100): the numbers behind 'flat' and 'glossy'."""
    a = np.asarray(img.convert("RGB").resize((480, 222)), np.float32)
    lum = a @ np.array([0.2126, 0.7152, 0.0722], np.float32) / 2.55
    hi = a.max(axis=2)
    sat = (hi - a.min(axis=2))[hi > 20] / hi[hi > 20]
    return [round(float(x), 1) for x in (*np.percentile(lum, [5, 50, 95]), 100.0 * sat.mean() if sat.size else 0.0)]


def main(args: list) -> int:
    videos, at, frames, out, i = [], {}, 6, "", 0
    while i < len(args):
        if args[i] in ("--at", "--frames", "--out"):
            if args[i] == "--at":
                name, ts = args[i + 1].split("=", 1)
                at[name] = [float(x) for x in ts.split(",")]
            elif args[i] == "--frames":
                frames = int(args[i + 1])
            else:
                out = args[i + 1]
            i += 2
            continue
        name, path = args[i].split("=", 1)
        videos.append((name, path))
        i += 1
    if not videos:
        print(__doc__)
        return 2
    out = out or os.path.join(ROOT, time.strftime("%Y-%m-%d_%H%M") + "_" + videos[0][0])
    os.makedirs(out, exist_ok=True)
    report, cells = {}, []
    for name, path in videos:
        print(name)
        v = read(path)
        m = measure(v)
        picks = at.get(name) or moments(v, frames)
        imgs = [still(path, t) for t in picks]
        for t, im in zip(picks, imgs):
            im.save(os.path.join(out, "%s_%05.1fs.jpg" % (name, t)), quality=95)
        m["look_dark_mid_bright_saturation"] = [round(float(x), 1) for x in np.mean([look(im) for im in imgs], axis=0)] if imgs else []
        report[name] = m
        cells.append((name, m, list(zip(picks, imgs))))
        print("  " + json.dumps(m))
    json.dump(report, open(os.path.join(out, "report.json"), "w", encoding="utf-8"), indent=1)
    rows = max(len(c[2]) for c in cells)
    heights = [max((round(CELL_W * c[2][r][1].height / c[2][r][1].width) for c in cells if r < len(c[2])), default=0) for r in range(rows)]
    sheet = Image.new("RGB", (len(cells) * (CELL_W + 8), 64 + sum(heights) + 8 * rows), (12, 12, 16))
    d = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=26)
    for c, (name, m, shots) in enumerate(cells):
        x, y = c * (CELL_W + 8), 64
        d.text((x + 8, 14), "%s   %s fps   slowest %s   held >100 ms: %s   tremble %s" % (name, m["fps"], m.get("slowest_second_fps", "-"), m.get("held_over_100_ms", "-"), m.get("tremble_permille_of_height", "-")), fill=(235, 235, 235), font=font)
        for r, (_t, im) in enumerate(shots):
            sheet.paste(im.resize((CELL_W, round(CELL_W * im.height / im.width)), Image.LANCZOS), (x, y))
            y += heights[r] + 8
    sheet.save(os.path.join(out, "sheet.jpg"), quality=90)
    print("sheet: " + os.path.join(out, "sheet.jpg"))
    return 0


def self_test() -> int:
    """Two made-up recordings with known faults: 60 fps and calm; 30 fps in a 60 fps file, one picture held 200 ms, trembling."""
    rng = np.random.default_rng(1)
    big = cv2.GaussianBlur(rng.integers(0, 255, (500, 2600), np.uint8), (0, 0), 3)
    big = cv2.normalize(big, None, 0, 255, cv2.NORM_MINMAX)
    with tempfile.TemporaryDirectory() as tmp:
        def film(name: str, shown: list, tremble: float) -> str:
            path = os.path.join(tmp, name + ".mp4")
            p = subprocess.Popen(["ffmpeg", "-v", "error", "-f", "rawvideo", "-pix_fmt", "gray", "-s", "480x222", "-r", "60", "-i", "-", "-pix_fmt", "yuv420p", "-crf", "12", path], stdin=subprocess.PIPE)
            for k in shown:
                y = 100 + int(tremble * (k // 2 % 2))
                p.stdin.write(big[y:y + 222, 3 * k:3 * k + 480].tobytes())
            p.stdin.close()
            p.wait()
            return path
        calm = measure(read(film("calm", list(range(360)), 0)))
        half = [k - k % 2 for k in range(360)]
        bad = measure(read(film("bad", half[:180] + [half[180]] * 12 + half[192:], 3)))
    print(json.dumps({"calm": calm, "bad": bad}))
    assert abs(calm["fps"] - 60) <= 1 and calm["held_over_50_ms"] == 0 and calm["tremble_permille_of_height"] < 0.3, calm
    assert 27 <= bad["fps"] <= 31 and bad["held_over_100_ms"] == 1 and bad["longest_ms"] > 180 and bad["tremble_permille_of_height"] > 5, bad
    print("self-test: OK")
    return 0


if __name__ == "__main__":
    sys.exit(self_test() if "--self-test" in sys.argv else main(sys.argv[1:]))
