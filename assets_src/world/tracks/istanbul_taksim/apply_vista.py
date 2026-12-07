"""Place the Taksim vista landmarks (build_vista.py) at the ends of the long straights. Idempotent: removes earlier
taksim_vista_* instances, then adds them to both layout copies (game + assets_src/.../layout_out, kept identical).

The lap has two long straight runs (about 800 m outbound heading -63 deg, about 730 m back heading 111-117 deg, angles of
(dx, dz) in Godot x/z). Each landmark stands beyond its run, off every road, so the street ends on a silhouette. The
street walls and the block closing each run hide anything low or off-axis, so each site was picked by ray-marching the
layout's building footprints from the chase camera (1.6 m) along the run, keeping the spot where most of the landmark
clears the roofs:
  clock  (480, -820), 66 m off the lap: 25-35 m of it (clock stage, belfry, roof) shows from s 240 to 780
  tower  (140, 160), 59 m off the lap: 10-24 m (gallery and cone) shows from s 1440 to 1800
The sites go to game/assets/world/istanbul_taksim/vista_sites.json (not the layout): taksim_dressing.gd draws them with
their own floodlight shader. Earlier taksim_vista_* layout props are removed. Prints the nearest track and building
distance as a check.
py -3.10 assets_src/world/tracks/istanbul_taksim/apply_vista.py
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
LAYOUTS = [os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "istanbul_taksim_layout.json"),
           os.path.join(HERE, "layout_out", "istanbul_taksim_layout.json")]
SITES = {
    "tower": {"xz": (140.0, 160.0), "tris": 1840},
    "clock": {"xz": (480.0, -820.0), "tris": 1950},
}


def main():
    data = json.load(open(LAYOUTS[0], encoding="utf-8"))
    line = data["racing"]["racing_line"]
    pts = [(p[0], p[-1]) for p in line]
    inst = [i for i in data["instances"] if not i["asset"].startswith("taksim_vista_")]
    builds = [i for i in inst if i["kind"].startswith("building")]
    sites = []
    for name, site in SITES.items():
        x, z = site["xz"]
        k = min(range(len(pts)), key=lambda j: math.dist(pts[j], (x, z)))
        near_track = math.dist(pts[k], (x, z))
        near_bld = min(math.dist((b["position"][0], b["position"][2]), (x, z)) for b in builds)
        # ground height: the nearest building foot (the lap's road is the only other height source)
        nb = min(builds, key=lambda b: math.dist((b["position"][0], b["position"][2]), (x, z)))
        y = nb["position"][1]
        # face the line of sight: front (+Z local) toward the nearest track point
        yaw = math.atan2(pts[k][0] - x, pts[k][1] - z)
        assert near_track > 40.0, "%s too close to the road (%.0f m)" % (name, near_track)
        print("[vista] %s at (%.0f, %.1f, %.0f) track %.0f m, building %.0f m" % (name, x, y, z, near_track, near_bld))
        sites.append({"name": name, "file": "res://assets/world/kits/istanbul/prop_taksim_vista_%s.glb" % name,
                      "position": [round(x, 3), round(y, 3), round(z, 3)], "yaw": round(yaw, 5), "tris": site["tris"]})
    with open(os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "vista_sites.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(sites, fh, indent=1)
    data["instances"] = inst
    text = json.dumps(data, separators=(",", ":"))
    for p in LAYOUTS:
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text)


if __name__ == "__main__":
    main()
