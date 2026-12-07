"""Write the Taksim vista sites (game/assets/world/istanbul_taksim/vista_sites.json) read by taksim_dressing.gd.

  tower   (kept) the round watch tower beyond the return run, build_vista.py
  galata  the Galata-type tower (build_landmarks.py) on the axis of the Cumhuriyet / Istiklal straight seen from
          s 300, 720 m out, on high ground (foot at y 40, drawn at 1.25x: its hill drum and shaft foot hide behind the
          roofs at the hairpin and the arch, the gallery and cone stand over them; at y 24 and 1x only the cone tip
          showed over the arch). Replaces the square clock tower that stood on this axis.
  arch    the gateway arch (build_landmarks.py) spanning the road at s 764 near the end of the straight: placed at
          run time from the track ("s"), piers on the sidewalks, clear of the lamps (s 749.7, 777.7) and the festoon.
py -3.10 assets_src/world/taksim_vista/apply_sites.py
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
GAME = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim")
GALATA_D = 720.0
GALATA_Y = 40.0
GALATA_SCALE = 1.25
ARCH_S = 764.0


def main():
    sites_path = os.path.join(GAME, "vista_sites.json")
    sites = [s for s in json.load(open(sites_path, encoding="utf-8")) if s["name"] == "tower"]
    layout = json.load(open(os.path.join(GAME, "istanbul_taksim_layout.json"), encoding="utf-8"))
    line = layout["racing"]["racing_line"]
    rep = json.load(open(os.path.join(GAME, "vista", "landmarks_report.json"), encoding="utf-8"))["assets"]
    a, b = line[75], line[191]  # s 300 and s 764
    dx, dz = b[0] - a[0], b[-1] - a[-1]
    n = math.hypot(dx, dz)
    x, z = a[0] + dx / n * GALATA_D, a[-1] + dz / n * GALATA_D
    near = min(math.dist((p[0], p[-1]), (x, z)) for p in line)
    assert near > 100.0, "galata too close to the lap (%.0f m)" % near
    sites.append({"name": "galata", "file": "res://assets/world/istanbul_taksim/vista/taksim_galata.glb",
                  "position": [round(x, 3), GALATA_Y, round(z, 3)], "yaw": 0.0, "scale": GALATA_SCALE, "glow": 1.8, "tris": rep["galata"]["tris"]})
    sites.append({"name": "arch", "file": "res://assets/world/istanbul_taksim/vista/taksim_arch.glb",
                  "s": ARCH_S, "tris": rep["arch"]["tris"]})
    print("[sites] galata (%.0f, %.0f) %.0f m off the lap; arch s %.0f" % (x, z, near, ARCH_S))
    with open(sites_path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(sites, fh, indent=1)


if __name__ == "__main__":
    main()
