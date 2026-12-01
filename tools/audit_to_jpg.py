"""Turns fresh car_audit PNGs into the committed JPGs (1280 px wide, q84) and puts the big PNGs back to the committed
version so a push stays small. Run from the repo root:  py -3.10 tools/audit_to_jpg.py <car_id> [...]"""
import os
import subprocess
import sys

from PIL import Image

D = "evidence/screens/car_audit"
for cid in sys.argv[1:]:
    for a in ("empty", "front34", "side", "rear34", "top"):
        p = "%s/%s_%s.png" % (D, cid, a)
        if not os.path.exists(p):
            continue
        im = Image.open(p).convert("RGB")
        im = im.resize((1280, round(im.height * 1280 / im.width)), Image.LANCZOS)
        im.save(p[:-4] + ".jpg", quality=84)
        subprocess.run(["git", "checkout", "--", p], check=False)
