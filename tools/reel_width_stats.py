"""Hero car width share per speed band, from gameplay_reel reel_meta.json files.

gameplay_reel records car_width_share for every frame: the player's car (projected LOD0 vertices, wing and wheels
included) as a share of the frame width, from the camera that rendered the frame.
Usage: py -3.10 tools/reel_width_stats.py <reel_dir> [<reel_dir> ...]
Prints median / min / max of the share for the cruise band (150-200 km/h, no nitro), the slower band (100-150) and all
frames, one line per reel folder.
"""
import json
import os
import statistics
import sys

BANDS = (("cruise 150-200", 150.0, 200.0), ("slow 100-150", 100.0, 150.0), ("all", 0.0, 1000.0))


def main() -> int:
    for d in sys.argv[1:]:
        rows = json.load(open(os.path.join(d, "reel_meta.json")))["rows"]
        parts = []
        for name, lo, hi in BANDS:
            v = [r[5] for r in rows if lo <= r[1] < hi and not r[4]]
            if v:
                parts.append("%s: n=%d median %.3f (%.3f-%.3f)" % (name, len(v), statistics.median(v), min(v), max(v)))
        print("%s | %s" % (os.path.basename(d), " | ".join(parts)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
