# Downscale capture PNGs to q85 JPGs for review: py -3.10 evidence/lane_d/thumb.py <out.jpg> <png> [width]
import sys
from PIL import Image
w = int(sys.argv[3]) if len(sys.argv) > 3 else 1280
im = Image.open(sys.argv[2]).convert("RGB")
im.resize((w, w * im.height // im.width)).save(sys.argv[1], quality=85)
