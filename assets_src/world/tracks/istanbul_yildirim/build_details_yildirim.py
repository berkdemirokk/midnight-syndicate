#!/usr/bin/env python3
"""Appends the Yildirim neighbourhood detail props (dolmus, bus shelters, school gate, mosque, market stalls, delivery vans)
to layout_out/istanbul_yildirim_layout.json. Plain Python, deterministic, idempotent: the first BASE_INSTANCES instances are
never touched, anything after them (an earlier run of this script) is dropped and rebuilt.

Run (repo root): python3 assets_src/world/tracks/istanbul_yildirim/build_details_yildirim.py [--check]
Inputs : layout_out/istanbul_yildirim_layout.json, road_out/istanbul_yildirim_centerline.json, details_out/catalog.json
Output : the layout JSON in place (compact separators, as written by build_layout.py).

Placement rules
- Pavement props (shelters, stalls, school gate, vans, dolmus) sit outside the road edge: every footprint corner and edge
  midpoint is at least road half width + CORRIDOR_MARGIN from the centreline, clear of first and second row building
  footprints, existing props (lamps, furniture, cones, lane props) and earlier new props.
- Front (+Z of the model) faces the road; vehicles point their nose along the traffic of their kerb (right kerb with the
  race direction, left kerb against it) with the long side to the road.
- Never s < 40 m, s > 1500 m, or s 280..330 m on the left (SHATO STEAK HOUSE, ~s 307).
- The mosque is a back position: a free 13 x 15 m plot at least 18 m from the centreline, found by a grid search, front to
  the nearest road point, standing on the terrain height (same soft nearest-road rule as build_layout.ground_y).
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
LAYOUT = os.path.join(HERE, "layout_out", "istanbul_yildirim_layout.json")
CENTRE = os.path.join(HERE, "road_out", "istanbul_yildirim_centerline.json")
CATALOG = os.path.join(HERE, "details_out", "catalog.json")
GLB_DIR_REL = "assets_src/world/tracks/istanbul_yildirim/details_out/"

BASE_INSTANCES = 1385            # instances in the layout before this pass (1384 before the 2026-12-08 three-lane rebuild) (they must stay byte-identical, in order)
HALF_W = 6.3                     # road width 12.6 m (three lanes since 2026-12-08; 10.5 m in the hairpin)
KERB = 0.15
WIDEN = HALF_W - 4.75             # the building line moved out with the road half width (was 4.75 m)
CORRIDOR_MARGIN = 0.45           # test limit is half width + 0.3
PAVE_Y = 0.15                    # pavement top above the centreline height (existing lamps and furniture sit at +0.150)
S_MIN, S_MAX = 40.0, 1500.0
SHATO_LEFT = (280.0, 330.0)

# (asset id, count / targets).  Targets are (side, s start); the search walks outward from s start.
PLAN = [
    # (asset, side, s_start)
    ("yd_dolmus", "right", 110.0),
    ("yd_dolmus", "left", 640.0),
    ("yd_dolmus", "right", 1175.0),
    ("yd_bus_shelter", "right", 470.0),
    ("yd_bus_shelter", "left", 1010.0),
    ("yd_school_gate", "right", 905.0),
    ("yd_delivery_van", "right", 215.0),
    ("yd_delivery_van_blue", "right", 885.0),
    ("yd_delivery_van", "left", 1330.0),
]
STALL_ROW = (["yd_market_stall_a", "yd_market_stall_b", "yd_market_stall_c", "yd_market_stall_a"], "right", 545.0)
STALL_PITCH = 2.95
MOSQUE_SEARCH_S = (700.0, 1100.0)

LAT_RANGE = {"yd_school_gate": (7.55 + WIDEN, 9.2 + WIDEN)}   # school wall near the facade line, set back from the kerb

ROAD_FACING = {"yd_bus_shelter", "yd_school_gate", "yd_market_stall_a", "yd_market_stall_b", "yd_market_stall_c"}
VEHICLES = {"yd_dolmus", "yd_delivery_van", "yd_delivery_van_blue"}

# existing props that block the pavement: category -> radius (m). Signs hang on facades, street_far are floor decals and
# street_wall are wall-mounted units: they do not block a prop standing on the pavement.
BLOCK_R = {"lamp": 0.5, "furniture": 0.9, "circuit": 0.6, "street": 0.5}


# ----------------------------------------------------------------------------- geometry (plain lists)
def sub(a, b):
    return (a[0] - b[0], a[1] - b[1])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1]


def seg_dist(p, a, b):
    ab = sub(b, a)
    t = max(0.0, min(1.0, dot(sub(p, a), ab) / max(dot(ab, ab), 1e-12)))
    q = (a[0] + ab[0] * t, a[1] + ab[1] * t)
    return math.hypot(p[0] - q[0], p[1] - q[1])


class Road:
    def __init__(self, c):
        S = c["samples"]
        self.n = len(S)
        self.off = [s["offset_m"] for s in S]
        self.P = [(s["pos"][0], s["pos"][2]) for s in S]
        self.Y = [s["pos"][1] for s in S]
        self.T = [(s["tangent"][0], s["tangent"][2]) for s in S]
        self.R = [(s["right"][0], s["right"][2]) for s in S]
        self.D = [s["district"] for s in S]
        self.length = c["lap_length"]
        self.sp = c["sample_spacing_m"]
        self.zebra = [z["offset_m"] for z in c["zebra_positions"]]

    def idx(self, s):
        return (s % self.length) / self.sp

    def lerp2(self, arr, s):
        f = self.idx(s)
        i = int(math.floor(f))
        t = f - i
        a, b = arr[i % self.n], arr[(i + 1) % self.n]
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

    def y_at(self, s):
        f = self.idx(s)
        i = int(math.floor(f))
        t = f - i
        return self.Y[i % self.n] * (1 - t) + self.Y[(i + 1) % self.n] * t

    def centre(self, s):
        return self.lerp2(self.P, s)

    def tangent(self, s):
        t = self.lerp2(self.T, s)
        n = math.hypot(*t)
        return (t[0] / n, t[1] / n)

    def left(self, s):
        r = self.lerp2(self.R, s)
        n = math.hypot(*r)
        return (-r[0] / n, -r[1] / n)

    def dist(self, p):
        """Plan distance to the closed centreline polyline."""
        best = 1e9
        for i in range(self.n):
            a = self.P[i]
            if abs(a[0] - p[0]) > 40 or abs(a[1] - p[1]) > 40:
                continue
            d = seg_dist(p, a, self.P[(i + 1) % self.n])
            if d < best:
                best = d
        return best

    def nearest_index(self, p):
        best, bi = 1e18, 0
        for i in range(self.n):
            d = (self.P[i][0] - p[0]) ** 2 + (self.P[i][1] - p[1]) ** 2
            if d < best:
                best, bi = d, i
        return bi

    def ground_y(self, p):
        """Terrain under a plan point: soft nearest road height minus 0.3 (build_layout.ground_y)."""
        d = [math.hypot(q[0] - p[0], q[1] - p[1]) for q in self.P]
        dm = min(d)
        wsum = ysum = 0.0
        for di, yi in zip(d, self.Y):
            w = math.exp(-(di - dm) / 15.0)
            wsum += w
            ysum += w * yi
        return ysum / wsum - 0.3


class Box:
    """Oriented rectangle in plan: centre, unit axis u (local X) and v (local Z), half sizes."""

    def __init__(self, c, u, v, hu, hv):
        self.c, self.u, self.v, self.hu, self.hv = c, u, v, hu, hv

    def corners(self, grow=0.0):
        hu, hv = self.hu + grow, self.hv + grow
        out = []
        for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            out.append((self.c[0] + self.u[0] * hu * su + self.v[0] * hv * sv, self.c[1] + self.u[1] * hu * su + self.v[1] * hv * sv))
        return out

    def sample_points(self, grow=0.0):
        hu, hv = self.hu + grow, self.hv + grow
        pts = []
        for su in (-1, -0.5, 0, 0.5, 1):
            for sv in (-1, -0.5, 0, 0.5, 1):
                pts.append((self.c[0] + self.u[0] * hu * su + self.v[0] * hv * sv, self.c[1] + self.u[1] * hu * su + self.v[1] * hv * sv))
        return pts

    def contains(self, p, margin=0.0):
        d = sub(p, self.c)
        return abs(dot(d, self.u)) <= self.hu + margin and abs(dot(d, self.v)) <= self.hv + margin

    def overlaps(self, o, margin=0.0):
        """Separating axis test between two oriented rectangles (grown by margin)."""
        for ax in (self.u, self.v, o.u, o.v):
            def proj(b):
                cs = b.corners(margin * 0.5)
                ds = [dot(q, ax) for q in cs]
                return min(ds), max(ds)
            a0, a1 = proj(self)
            b0, b1 = proj(o)
            if a1 < b0 or b1 < a0:
                return False
        return True

    def hit_circle(self, p, r):
        d = sub(p, self.c)
        x = max(abs(dot(d, self.u)) - self.hu, 0.0)
        y = max(abs(dot(d, self.v)) - self.hv, 0.0)
        return x * x + y * y < r * r


def building_boxes(inst):
    out = []
    for it in inst:
        if it["kind"] not in ("building", "building_lod2_only"):
            continue
        F = (it["position"][0], it["position"][2])
        f = (math.sin(it["yaw"]), math.cos(it["yaw"]))
        q = (f[1], -f[0])
        w, d = it["width_m"], it["depth_m"]
        c = (F[0] - f[0] * d / 2, F[1] - f[1] * d / 2)
        out.append(Box(c, q, f, w / 2, d / 2))
    return out


# ----------------------------------------------------------------------------- placement
def yaw_of(f):
    return math.atan2(f[0], f[1])


class Placer:
    def __init__(self, layout, road, catalog):
        self.layout, self.road, self.cat = layout, road, {i["id"]: i for i in catalog}
        inst = layout["instances"][:BASE_INSTANCES]
        self.base = inst
        self.bld = building_boxes(inst)
        self.props = [((i["position"][0], i["position"][2]), BLOCK_R[i["category"]]) for i in inst
                      if i["kind"] == "prop" and i.get("category") in BLOCK_R]
        self.placed = []          # Box of new props
        self.out = []
        self.districts = [(i["s_offset_m"], i["district"]) for i in inst if i["kind"] == "prop"]

    def district_at(self, s):
        return min(self.districts, key=lambda d: abs(d[0] - s))[1]

    def s_ok(self, s, side):
        if s < S_MIN or s > S_MAX:
            return False
        if side == "left" and SHATO_LEFT[0] <= s <= SHATO_LEFT[1]:
            return False
        return True

    def fits(self, box, margin=0.2):
        r = self.road
        for p in box.sample_points():
            if r.dist(p) < HALF_W + CORRIDOR_MARGIN:
                return False
        for b in self.bld:
            if (abs(b.c[0] - box.c[0]) < 40 and abs(b.c[1] - box.c[1]) < 40 and b.overlaps(box, margin)):
                return False
        for p, rad in self.props:
            if box.hit_circle(p, rad + 0.1):
                return False
        for o in self.placed:
            if o.overlaps(box, 0.1):
                return False
        return True

    def frame(self, asset, side, s):
        """(centre-line s, lateral axis unit vector pointing away from the road, front vector, along-road unit)"""
        r = self.road
        away = r.left(s) if side == "left" else tuple(-v for v in r.left(s))
        tan = r.tangent(s)
        return away, tan

    def make_box(self, asset, side, s, lat):
        r = self.road
        hx, hz = self.cat[asset]["footprint_half"]
        away, tan = self.frame(asset, side, s)
        c0 = r.centre(s)
        c = (c0[0] + away[0] * lat, c0[1] + away[1] * lat)
        if asset in ROAD_FACING:
            front = (-away[0], -away[1])                     # +Z towards the road
        else:
            front = tan if side == "right" else (-tan[0], -tan[1])  # nose with the traffic of that kerb
        # local X axis (right of the model for +Z front)
        u = (front[1], -front[0])
        return Box(c, u, front, hx, hz), front

    def straight(self, s, half_len):
        a = self.road.tangent(s - half_len)
        b = self.road.tangent(s + half_len)
        return dot(a, b) > math.cos(math.radians(5.0))

    def try_place(self, asset, side, s, lat_lo=None, lat_hi=8.3 + WIDEN):
        hx, hz = self.cat[asset]["footprint_half"]
        # distance from the model centre to the road-side edge of its footprint
        reach = hx if asset in VEHICLES else hz
        lat_hi_ = lat_hi
        if asset in LAT_RANGE:
            lat_lo, lat_hi_ = LAT_RANGE[asset]
        lat = HALF_W + KERB + 0.35 + reach if lat_lo is None else lat_lo
        along = hz if asset in VEHICLES else hx
        if not self.s_ok(s - along, side) or not self.s_ok(s + along, side):
            return None
        for z in self.road.zebra:
            if abs(z - s) < along + 4.0:
                return None
        if not self.straight(s, along):
            return None
        while lat <= (lat_hi_ if asset in LAT_RANGE else lat_hi - reach + 0.05):
            box, front = self.make_box(asset, side, s, lat)
            if self.fits(box):
                return box, front, lat
            lat += 0.15
        return None

    def commit(self, asset, side, s, box, front, y):
        c = self.cat[asset]
        self.placed.append(box)
        rec = {"kind": "prop", "asset": asset, "file": GLB_DIR_REL + c["file"],
               "position": [round(box.c[0], 3), round(y, 3), round(box.c[1], 3)],
               "yaw": round(yaw_of(front), 5), "district": self.district_at(s), "side": side,
               "s_offset_m": round(s, 2), "category": c["category"], "tris_lod0": c["tris"], "tris_lod1": c["lod1_tris"],
               "materials": len(c["materials"])}
        self.out.append(rec)
        return rec

    def place_search(self, asset, side, s0):
        for k in range(0, 160):
            for sgn in ((1,) if k == 0 else (1, -1)):
                s = s0 + sgn * k * 1.0
                r = self.try_place(asset, side, s)
                if r:
                    box, front, lat = r
                    return self.commit(asset, side, s, box, front, self.road.y_at(s) + PAVE_Y), lat
        raise SystemExit("no spot for %s %s near s=%.0f" % (asset, side, s0))

    def place_row(self, assets, side, s0):
        for k in range(0, 200):
            s_start = s0 + k * 1.5
            saved = (len(self.placed), len(self.out))
            ok = True
            lat_fix = None
            got = []
            for i, a in enumerate(assets):
                s = s_start + i * STALL_PITCH
                r = self.try_place(a, side, s, lat_lo=lat_fix)
                if not r:
                    ok = False
                    break
                box, front, lat = r
                if lat_fix is None:
                    lat_fix = lat
                elif abs(lat - lat_fix) > 1e-6:
                    ok = False
                    break
                self.placed.append(box)         # reserve so the row does not overlap itself
                got.append((a, s, box, front))
            del self.placed[saved[0]:]
            if ok:
                for a, s, box, front in got:
                    self.commit(a, side, s, box, front, self.road.y_at(s) + PAVE_Y)
                return [g[1] for g in got]
        raise SystemExit("no spot for the stall row")

    def place_mosque(self, asset="yd_mosque"):
        r = self.road
        hx, hz = self.cat[asset]["footprint_half"]
        best = None
        i0 = int(MOSQUE_SEARCH_S[0] / r.sp)
        i1 = int(MOSQUE_SEARCH_S[1] / r.sp)
        for side in ("left", "right"):
            for i in range(i0, i1, 3):
                s = r.off[i]
                if not self.s_ok(s, side):
                    continue
                away = r.left(s) if side == "left" else tuple(-v for v in r.left(s))
                c0 = r.centre(s)
                for lat in [x * 1.5 for x in range(12, 30)]:        # 18 .. 43 m
                    c = (c0[0] + away[0] * lat, c0[1] + away[1] * lat)
                    front = (-away[0], -away[1])
                    u = (front[1], -front[0])
                    box = Box(c, u, front, hx, hz)
                    # every sample point of the plot at least 18 m from the road, nothing built there
                    if min(r.dist(p) for p in box.sample_points()) < 18.0:
                        continue
                    if any(b.overlaps(box, 1.5) for b in self.bld if abs(b.c[0] - c[0]) < 60 and abs(b.c[1] - c[1]) < 60):
                        continue
                    if any(box.hit_circle(p, rad + 1.0) for p, rad in self.props):
                        continue
                    if any(o.overlaps(box, 1.0) for o in self.placed):
                        continue
                    score = r.dist(c) + 0.001 * s
                    if best is None or score < best[0]:
                        best = (score, side, s, lat, box, front)
                    break
        if best is None:
            raise SystemExit("no mosque plot")
        _, side, s, lat, box, front = best
        y = min(r.ground_y(p) for p in box.corners() + [box.c])
        return self.commit(asset, side, s, box, front, y)


def main():
    check = "--check" in sys.argv
    with open(LAYOUT, encoding="utf-8") as f:
        layout = json.load(f)
    with open(CENTRE, encoding="utf-8") as f:
        road = Road(json.load(f))
    with open(CATALOG, encoding="utf-8") as f:
        catalog = json.load(f)["items"]
    base = layout["instances"][:BASE_INSTANCES]
    assert len(base) == BASE_INSTANCES and all(i["kind"] in ("building", "building_lod2_only", "prop") for i in base)
    assert not any(i.get("asset", "").startswith("yd_") for i in base), "the first %d instances must not be new props" % BASE_INSTANCES
    # side convention check: 'left' instances sit at positive lateral on the left vector
    for it in base:
        if it["kind"] == "prop" and it["category"] == "lamp":
            p = (it["position"][0], it["position"][2])
            i = road.nearest_index(p)
            lat = dot(sub(p, road.P[i]), road.left(road.off[i]))
            assert (lat > 0) == (it["side"] == "left"), "side convention"
            break
    pl = Placer(layout, road, catalog)
    pl.place_mosque()
    rows = pl.place_row(*STALL_ROW)
    report = []
    for asset, side, s0 in PLAN:
        rec, lat = pl.place_search(asset, side, s0)
        report.append((asset, side, rec["s_offset_m"], round(lat, 2)))
    for rec in pl.out:
        print("%-22s %-5s s=%7.2f pos=(%9.3f %7.3f %9.3f) yaw=%8.5f %s" % (rec["asset"], rec["side"], rec["s_offset_m"],
              rec["position"][0], rec["position"][1], rec["position"][2], rec["yaw"], rec["district"]))
    if check:
        return
    layout["instances"] = base + pl.out
    text = json.dumps(layout, separators=(",", ":"), ensure_ascii=False)
    with open(LAYOUT, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    print("appended %d instances; layout now has %d" % (len(pl.out), len(layout["instances"])))


if __name__ == "__main__":
    main()
