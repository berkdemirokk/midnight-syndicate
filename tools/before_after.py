"""Side-by-side before/after sheets from two folders of harness captures (same shot names = same camera and preset).

Usage: py -3.10 tools/before_after.py <before_dir> <after_dir> <out_dir> [--before-label TEXT] [--after-label TEXT] [shot ...]
Default shots: the Ortakoy benchmark views. Each sheet is BEFORE | AFTER at half size, labelled, JPEG quality 88.
Labels name the build behind each side (branch and commit SHA); they default to plain BEFORE and AFTER, never a guessed branch.
"""
import os
import sys

from PIL import Image, ImageDraw

SHOTS = ["bench_day_hero", "bench_day_street", "bench_day_car34", "bench_day_mosque", "bench_day_gameplay",
         "bench_night_hero", "bench_night_street", "bench_night_gameplay"]


def sheet(before: str, after: str, out: str, label: str, before_label: str, after_label: str) -> None:
    a = Image.open(before).convert("RGB")
    b = Image.open(after).convert("RGB")
    w, h = a.width // 2, a.height // 2
    a = a.resize((w, h), Image.LANCZOS)
    b = b.resize((w, h), Image.LANCZOS)
    s = Image.new("RGB", (w * 2 + 8, h + 40), (12, 12, 16))
    s.paste(a, (0, 40))
    s.paste(b, (w + 8, 40))
    d = ImageDraw.Draw(s)
    d.text((10, 12), before_label + "  " + label, fill=(230, 230, 230))
    d.text((w + 18, 12), after_label + "  " + label, fill=(230, 230, 230))
    s.save(out, quality=88)


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    src, dst, out = sys.argv[1], sys.argv[2], sys.argv[3]
    args = sys.argv[4:]
    labels = {"--before-label": "BEFORE", "--after-label": "AFTER"}
    for flag in list(labels):
        if flag in args:
            i = args.index(flag)
            labels[flag] = args[i + 1]
            del args[i:i + 2]
    shots = args or SHOTS
    os.makedirs(out, exist_ok=True)
    n = 0
    for name in shots:
        p, q = os.path.join(src, name + ".png"), os.path.join(dst, name + ".png")
        if os.path.exists(p) and os.path.exists(q):
            sheet(p, q, os.path.join(out, name + ".jpg"), name, labels["--before-label"], labels["--after-label"])
            n += 1
        else:
            print("missing:", name)
    print(f"{n} sheets in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
