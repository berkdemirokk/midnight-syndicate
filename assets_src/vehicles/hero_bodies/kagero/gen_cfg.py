"""Writes kagero.json. Curves are written in metres from the nose tip (y) and stored as s = y / L, so the sheet can be
read straight off the numbers. The axles stay at the wheel positions; the body is shifted by y0 so the nose sits at
y = -2.25 and the tail at y = +2.06 (front overhang 0.93 m, rear 0.74 m, as the design sheet)."""
import json
import os

L = 4.31
NOSE = -2.25
Y0 = NOSE + L * 0.5


def S(pts):
    return [[round(y / L, 5), v] for y, v in pts]


stations_y = [0, 0.03, 0.08, 0.16, 0.28, 0.42, 0.58, 0.78, 1.0, 1.2, 1.4, 1.55, 1.7, 1.85, 2.0, 2.2, 2.45, 2.7, 2.95,
              3.2, 3.45, 3.7, 3.9, 4.05, 4.15, 4.22, 4.27, 4.31]
dense = [stations_y[0]]
for a, b in zip(stations_y, stations_y[1:]):
    if b - a >= 0.10:
        dense.append(round((a + b) / 2, 4))
    dense.append(b)
stations_y = dense
cfg = {
    "platform": "kagero", "length": L, "y0": Y0, "subd_levels": 2, "rake": 0.30, "end_radius": 0.012,
    "stations": [round(y / L, 5) for y in stations_y],
    "cabin": [round(y / L, 4) for y in (1.45, 1.95, 3.0, 3.95)],
    "wheels": [[0.83, -1.32, 0.33], [-0.83, -1.32, 0.33], [0.825, 1.32, 0.355], [-0.825, 1.32, 0.355]],
    "arch": {"radius_pad": 0.032, "width": 0.5},
    "curves": {
        "w": S([(0, .87), (.03, .90), (.12, .94), (.45, .975), (.93, .975), (1.3, .955), (1.6, .93), (2.0, .905),
                (2.5, .90), (2.9, .915), (3.3, .965), (3.6, 1.005), (3.9, 1.0), (4.12, .99), (4.25, .965), (4.31, .94)]),
        "z_mid": S([(0, .40), (.3, .46), (.9, .50), (2, .49), (3.57, .52), (4.31, .46)]),
        "zb": S([(0, .10), (.3, .11), (1.0, .125), (2.2, .13), (3.4, .125), (3.8, .16), (4.1, .27), (4.31, .33)]),
        "w_low": S([(0, .70), (.3, .78), (2, .80), (3.6, .82), (4.31, .72)]),
        "cove": S([(0, 0), (1.15, 0), (1.6, .035), (1.95, .05), (2.4, .04), (3.0, .01), (3.4, 0), (4.31, 0)]),
        "z_belt": S([(0, .56), (.06, .60), (.15, .65), (.3, .70), (.6, .77), (1.0, .84), (1.3, .885), (1.55, .91), (1.8, .90),
                     (2.2, .885), (3.0, .88), (3.3, .895), (3.6, .885), (3.85, .865), (4.05, .85), (4.17, .875), (4.26, .925), (4.31, .92)]),
        "tuck": S([(0, .03), (.5, .05), (1, .06), (2, .07), (3, .07), (3.6, .06), (4.31, .05)]),
        "crown": S([(0, .01), (.5, .02), (1.2, .025), (1.6, .03), (2.4, .03), (3.3, .05), (3.7, .08), (3.95, .06), (4.15, .03),
                    (4.31, .02)]),
        "w_gl": S([(1.5, .84), (2.2, .82), (3.0, .83), (3.5, .84), (3.9, .80)]),
        "w_roof": S([(0, .5), (1.5, .5), (2, .55), (2.4, .58), (3.0, .56), (3.5, .52), (4.31, .5)]),
        "z_top": S([(1.4, .94), (1.6, .995), (1.8, 1.09), (2.0, 1.20), (2.2, 1.285), (2.4, 1.33), (2.7, 1.315),
                    (2.9, 1.25), (3.3, 1.155), (3.6, 1.08), (3.8, 1.03), (4.0, .985), (4.31, .96)]),
    },
    "glazing": [  # (s0, s1, v0, v1[, d_front, d_rear, flip]): windows in cage (station, ring) space; slanted A / C edges
        [round(1.86 / L, 4), round(3.12 / L, 4), 0.366, 0.407],
        [round(1.86 / L, 4), round(3.12 / L, 4), 0.593, 0.634],
        [round(1.62 / L, 4), round(2.16 / L, 4), 0.42, 0.58],
        [round(3.50 / L, 4), round(3.97 / L, 4), 0.42, 0.58],
    ],
    "crease": {"7": 1.0, "2": 1.0, "8": 1.0, "4": 1.0},
    "tail_recess": [0.075, 3.95, 0.55], "tail_lean": 0.05,
    "cap_scales": [0.78, 0.58, 0.40, 0.24], "cap_bulge": [0.03, 0.01],
    "crease_cabin": {"9": 1.0},
    "crease_hoops": [[1, 1.0], [2, 1.0], [3, 0.6], [stations_y.index(4.22), 1.0]],
    "interior": {"y": [-0.62, 0.85], "floor_z": 0.25, "seat_y": 0.55},
    "wheel_parts": {"front": [0.83, 0.265, 0.125], "rear": [0.825, 0.305, 0.14]},
    "mirror": {"y": -0.62, "z": 0.93, "out": 0.06},
}
here = os.path.dirname(os.path.abspath(__file__))
json.dump(cfg, open(os.path.join(here, "kagero.json"), "w"), indent=1)
print("ok", Y0)
