"""Taksim Ridge Loop, meydan stretch: the open city square (plan shared by the Blender builder and the layout patch).

Pure python (no bpy), deterministic. Everything is derived from the shipped centreline, so the road, centreline and road GLB
stay untouched. The square lies on the LEFT (outer) side of the road between the two kept corner blocks of the meydan
stretch (s 1889 and 2039 of the 2049 m lap); the road bends right all the way, so the left side is the outside of the bend
and opens like a fan.

  pt(s, lat)   Godot world point (x, y, z) at arc length s and lateral lat metres to the left of the centreline, y at the
               sidewalk top (the building line height)
  Lateral map (metres left of the centreline):
      5.25   kerb (road GLB)            9.05   building line (road GLB sidewalk ends)
      9.3    guard wall (bollards, rails, collider)
      9.05 - 11.5  promenade band       14.0   tram line axis (rails, parked car, catenary poles at 11.4)
      19.5   lamp standards             31.0   monument axis (rosette radius 13.8)
      49.0   tree planters              51.05  plaza edge, backdrop buildings (front on lat 53)
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
CENTRE = os.path.join(REPO, "game", "assets", "world", "istanbul_taksim", "istanbul_taksim_centerline.json")

# Feel pass 2026-12-08: road 12.6 m (was 10.5), so every lateral moves out WIDEN_M; the outbound S-bend adds 1.9 m of lap
# before the square (2051.2 m now), and the rebuilt layout's corner block moved: s values re-measured on that layout.
WIDEN_M = 1.05
PLAZA_S0, PLAZA_S1 = 1915.0, 2050.4    # from the kept corner block bld_tk_a3 (ends at 1914.0) to the first Cumhuriyet block (starts at s 0 = 2051.2)
LAT_IN = 9.05 + WIDEN_M
DEPTH = 42.0
LAT_OUT = LAT_IN + DEPTH
WALL_LAT = 9.3 + WIDEN_M
N_TILES = 6
GRID_M = 7.0                            # travertine inlay grid across the field (lines every GRID_M, 0.3 m wide)
BAND_LATS = [LAT_IN, 11.5 + WIDEN_M, 11.8 + WIDEN_M, LAT_OUT - 2.75, LAT_OUT - 2.45, LAT_OUT]   # strip edges across the apron
BAND_MATS = ["trav", "ash", "cobble", "ash", "trav"]                         # material of each strip
SIDEWALK_RISE = 0.15

TRAM_LAT = 13.0 + WIDEN_M
TRAM_S0, TRAM_S1 = 1949.5, 2003.5       # rails (chord of the road curve, 54 m)
TRAM_CAR_AT = 0.45                      # car centre as a fraction of the rail length
MON_S, MON_LAT = 2020.0, 28.0 + WIDEN_M
MON_YAW = 0.0
ROSETTE_R = 13.8
BACKDROP_LAT = LAT_IN + DEPTH + 2.0     # front of the backdrop buildings


def _load():
    d = json.load(open(CENTRE, encoding="utf-8"))
    return d["samples"], float(d["sample_spacing_m"]), float(d["lap_length"])


SAMPLES, SP, LAP = _load()


def frame(s):
    """(x, y, z, tx, tz) at arc length s, interpolated between samples."""
    s = s % LAP
    f = s / SP
    i = int(math.floor(f))
    u = f - i
    a, b = SAMPLES[i % len(SAMPLES)], SAMPLES[(i + 1) % len(SAMPLES)]
    p = [a["pos"][k] * (1 - u) + b["pos"][k] * u for k in range(3)]
    tx = a["tangent"][0] * (1 - u) + b["tangent"][0] * u
    tz = a["tangent"][2] * (1 - u) + b["tangent"][2] * u
    n = math.hypot(tx, tz)
    return p[0], p[1], p[2], tx / n, tz / n


def pt(s, lat):
    x, y, z, tx, tz = frame(s)
    lx, lz = tz, -tx          # left of the travel direction (right = (-tz, tx) in the centreline file)
    return (x + lx * lat, y + SIDEWALK_RISE, z + lz * lat)


def left_normal(s):
    _x, _y, _z, tx, tz = frame(s)
    return (tz, -tx)


def yaw_front(dx, dz):
    """Layout yaw whose front (local +Z) points along (dx, dz)."""
    return math.atan2(dx, dz)


def yaw_along(tx, tz):
    """Layout yaw whose local +X (the Blender X axis of the exported prop) points along (tx, tz)."""
    return math.atan2(-tz, tx)


def tile_ranges():
    step = (PLAZA_S1 - PLAZA_S0) / N_TILES
    return [(PLAZA_S0 + k * step, PLAZA_S0 + (k + 1) * step) for k in range(N_TILES)]


def tile_origin(k):
    a, b = tile_ranges()[k]
    return pt((a + b) / 2.0, LAT_IN + DEPTH / 2.0)


def tram_line():
    """Chord between the two rail ends: origin (midpoint), yaw, length."""
    a = pt(TRAM_S0, TRAM_LAT)
    b = pt(TRAM_S1, TRAM_LAT)
    mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2)
    dx, dz = b[0] - a[0], b[2] - a[2]
    length = math.hypot(dx, dz)
    return {"origin": mid, "yaw": yaw_along(dx / length, dz / length), "length": length, "dir": (dx / length, dz / length)}


def tram_car():
    t = tram_line()
    d = t["dir"]
    off = (TRAM_CAR_AT - 0.5) * t["length"]
    o = t["origin"]
    return {"origin": (o[0] + d[0] * off, o[1], o[2] + d[1] * off), "yaw": t["yaw"]}


def monument():
    return {"origin": pt(MON_S, MON_LAT), "yaw": MON_YAW}


def lamp_spots():
    """Lamp standards [(point, yaw)]: a row on lateral 19.5, behind the tram line (arms along the road), plus four on the
    monument's second ring (arms along the ring tangent)."""
    out = []
    s = PLAZA_S0 + 7.0
    while s < PLAZA_S1 - 4.0:
        _x, _y, _z, tx, tz = frame(s)
        q = pt(s, 19.5 + WIDEN_M)
        mo = monument()["origin"]
        if math.hypot(q[0] - mo[0], q[2] - mo[2]) > ROSETTE_R + 3.0:
            out.append((q, yaw_along(tx, tz)))
        s += 17.0
    m = monument()["origin"]
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        out.append(((m[0] + 11.3 * math.cos(a), m[1], m[2] + 11.3 * math.sin(a)), yaw_along(-math.sin(a), math.cos(a))))
    return out


def planter_spots():
    """Tree planters: a row on lateral 49 in front of the backdrop, and a pair at each end of the tram line."""
    out = []
    s = PLAZA_S0 + 6.0
    while s < PLAZA_S1 - 3.0:
        q = pt(s, 48.5 + WIDEN_M)
        mo = monument()["origin"]
        if math.hypot(q[0] - mo[0], q[2] - mo[2]) > ROSETTE_R + 4.0:
            out.append(q)
        s += 15.0
    t = tram_line()
    d = t["dir"]
    o = t["origin"]
    nl = (d[1], -d[0])
    for sgn in (-1.0, 1.0):
        e = (o[0] + d[0] * sgn * (t["length"] / 2 + 3.5) + nl[0] * 0.8, o[1], o[2] + d[1] * sgn * (t["length"] / 2 + 3.5) + nl[1] * 0.8)
        out.append(e)
    return out


def bench_spots():
    """Benches on the monument's outer ring facing it (centre, yaw so the front looks at the monument)."""
    m = monument()["origin"]
    out = []
    for k in range(6):
        a = k * math.pi / 3 + math.pi / 6
        c = (m[0] + 12.6 * math.cos(a), m[1], m[2] + 12.6 * math.sin(a))
        out.append((c, yaw_front(m[0] - c[0], m[2] - c[2])))
    return out


BACKDROP_ASSETS = ["bld_tk_b1", "bld_tk_a3", "bld_tk_c2", "bld_tk_a6", "bld_tk_c1", "bld_tk_a2", "bld_tk_b1", "bld_tk_a3", "bld_tk_c2",
                   "bld_tk_a6", "bld_tk_a2", "bld_tk_c1"]
BACKDROP2_ASSETS = ["bld_tk_c1", "bld_tk_b1", "bld_tk_c2", "bld_tk_a3", "bld_tk_b1", "bld_tk_c2", "bld_tk_a6", "bld_tk_c1", "bld_tk_a3",
                    "bld_tk_b1", "bld_tk_c2", "bld_tk_a2"]
BACKDROP2_LAT = BACKDROP_LAT + 24.0


def kiosk_spots():
    """Two small commercial kiosks (tea / simit): one by the tram line, one at the plaza end. [(point, yaw)] front to the road."""
    out = []
    for s, lat in ((1998.0, 12.2), (2041.0, 13.5)):
        lx, lz = left_normal(s)
        out.append((pt(s, lat), yaw_front(-lx, -lz)))
    return out


def backdrop(widths, lat=BACKDROP_LAT, assets=BACKDROP_ASSETS, gap=2.0, phase=0.0):
    """Backdrop block slots along the line at lateral lat: [(asset, s, position, yaw)]. widths: asset -> width.
    Blocks stand front-on to the square, a gap between them; phase shifts the start (metres of arc length)."""
    out = []
    pts = []
    s = PLAZA_S0
    while s <= PLAZA_S1 + 0.01:
        pts.append((s, pt(s, lat)))
        s += 0.5
    acc = [0.0]
    for (_s0, p0), (_s1, p1) in zip(pts[:-1], pts[1:]):
        acc.append(acc[-1] + math.hypot(p1[0] - p0[0], p1[2] - p0[2]))
    total = acc[-1]
    cur = phase
    k = 0
    while True:
        a = assets[k % len(assets)]
        w = widths[a]
        mid = cur + w / 2.0
        if cur + w > total:
            break
        j = max(i for i in range(len(acc)) if acc[i] <= mid)
        s_mid = pts[j][0]
        p = pt(s_mid, lat)
        lx, lz = left_normal(s_mid)
        out.append((a, s_mid, p, yaw_front(-lx, -lz)))
        cur += w + gap
        k += 1
    return out


if __name__ == "__main__":
    print("tiles", [(round(a, 1), round(b, 1)) for a, b in tile_ranges()])
    print("tram", tram_line())
    print("monument", monument())
    print("lamps", len(lamp_spots()), "planters", len(planter_spots()), "benches", len(bench_spots()))
