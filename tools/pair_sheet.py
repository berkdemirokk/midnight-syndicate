"""Side-by-side sheet of capture frames, one labelled row per pair.

Usage: py -3.10 tools/pair_sheet.py <out.jpg> <left.png>:<label> <right.png>:<label> [<left>:<label> <right>:<label> ...]
Frames are scaled to 960 px wide. Labels are drawn on a dark band above each frame.
"""
import sys

from PIL import Image, ImageDraw

W = 960
BAND = 34


def _split(arg: str) -> tuple:
    # "path.png:label" -> (path, label); the drive colon of "C:/x.png" is not a label separator
    i = arg.find(".png:")
    return (arg[: i + 4], arg[i + 5:]) if i >= 0 else (arg, "")


def main() -> int:
    args = sys.argv[1:]
    if len(args) < 3 or (len(args) - 1) % 2:
        print(__doc__)
        return 2
    out, items = args[0], [_split(a) for a in args[1:]]
    tiles = []
    for path, label in items:
        im = Image.open(path).convert("RGB")
        im = im.resize((W, round(im.height * W / im.width)))
        tile = Image.new("RGB", (W, im.height + BAND), (12, 12, 16))
        tile.paste(im, (0, BAND))
        ImageDraw.Draw(tile).text((10, 9), label, fill=(235, 235, 235))
        tiles.append(tile)
    h = max(t.height for t in tiles)
    rows = len(tiles) // 2
    sheet = Image.new("RGB", (W * 2 + 8, rows * (h + 8)), (0, 0, 0))
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % 2) * (W + 8), (i // 2) * (h + 8)))
    sheet.save(out, quality=90)
    print("wrote", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
