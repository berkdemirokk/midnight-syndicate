"""Hangs the festoon light strings (build_festoon.py) across Cumhuriyet Caddesi in the Taksim layout (idempotent; repo root):

  py -3.10 assets_src/world/tracks/istanbul_taksim/apply_festoons.py

Patches both the shipped layout and its source (layout_out), like apply_square.py. Every FESTOON_STEP_M along the avenue
where a first-row building stands on both sides within 9 m of s (the strings hook into the facades at 9.0 m), variants a/b
alternate; clear of the start line and the traffic lights. Category "tram": the overhead-line range of CityBuilder
(whole prop_far_end_m, also on Low, where the 75 m prop cut would hide the receding strings).
Also swaps the square's heritage tram (apply_square.py) for its red-livery copy prop_taksim_square_tram_red.glb (build_festoon.py):
run this after apply_square.py.
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
LAYOUTS = [os.path.join(HERE, "layout_out", "istanbul_taksim_layout.json"),
           os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "istanbul_taksim_layout.json")]
CENTRE = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "istanbul_taksim_centerline.json")
REPORT = os.path.join(REPO, "game", "assets", "world", "kits", "landmarks", "taksim_festoon_report.json")
S0, S1, FESTOON_STEP_M = 24.0, 830.0, 26.0
KEEP_CLEAR_M = 12.0


def main():
    cl = json.load(open(CENTRE, encoding="utf-8"))["samples"]
    rep = json.load(open(REPORT, encoding="utf-8"))["assets"]
    for path in LAYOUTS:
        lay = json.load(open(path, encoding="utf-8"))
        inst = [i for i in lay["instances"] if not str(i["asset"]).startswith("taksim_festoon_")]
        for i in inst:
            if i["asset"] == "taksim_square_tram":    # same asset id (the square tests count it), red file
                i.update(file=rep["tram_red"]["file"], tris_lod0=rep["tram_red"]["tris"])
        blds = [i for i in inst if i["kind"] == "building"]
        clear = [lay["racing"]["start_line"]["offset_m"]] + [i["s_offset_m"] for i in inst if i["asset"] == "traffic_light"]
        added = []
        s = S0
        k = 0
        while s <= S1:
            c = min(cl, key=lambda q: abs(q["offset_m"] - s))
            p, r = c["pos"], c["right"]
            sides = set()
            for b in blds:
                if abs(b["s_offset_m"] - s) < 9.0:
                    lat = (b["position"][0] - p[0]) * r[0] + (b["position"][2] - p[2]) * r[2]
                    if abs(abs(lat) - 10.1) < 0.3:  # building line (9.05 before the 12.6 m road)
                        sides.add(lat > 0)
            if len(sides) == 2 and all(abs(s - x) > KEEP_CLEAR_M for x in clear):
                v = "ab"[k % 2]
                k += 1
                added.append({"kind": "prop", "asset": "taksim_festoon_" + v, "file": rep[v]["file"],
                              "position": [round(p[0], 3), round(p[1], 3), round(p[2], 3)],
                              "yaw": round(math.atan2(-r[2], r[0]), 5), "district": "cumhuriyet", "side": "centre",
                              "s_offset_m": round(c["offset_m"], 2), "category": "tram", "tris_lod0": rep[v]["tris"],
                              "tris_lod1": None, "materials": 2, "festoon": True})
            s += FESTOON_STEP_M
        lay["instances"] = inst + added
        open(path, "w", encoding="utf-8", newline="").write(json.dumps(lay, separators=(",", ":"), ensure_ascii=False))
        print(path, "festoons", len(added))


if __name__ == "__main__":
    main()
