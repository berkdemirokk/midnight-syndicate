#!/usr/bin/env python3
"""Dolapdere corner pass on the shipped layout: the outside of the bend at s 705-765 m looked over bare ground to the horizon.

Run from the repo root:  py -3.10 assets_src/world/tracks/istanbul_dolapdere/place_corner.py

Puts kit blocks on rings behind the bend, facing it, wherever a sight line from the road still runs further than OPEN_M, with
no footprint touching another building or the road. Blocks nearer than NEAR_M keep all LODs, the rest are LOD2 boxes like
the other back rows. Deterministic; refuses to run twice. Updates the layout's ASSET_MANIFEST record.
"""
import hashlib
import json
import math
import os

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", ".."))
REL = "game/assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json"
LAYOUT = os.path.join(REPO, REL)
CENTRE = LAYOUT.replace("_layout.json", "_centerline.json")
PASS = "place_corner.py: blocks behind the bend at s 705-765"
EYES_S = (705.0, 765.0)
OPEN_M, NEAR_M, ROAD_CLEAR_M, GAP_M = 110.0, 34.0, 9.5, 0.4
CYCLE = ["bld_dd_g1", "bld_dd_h1", "bld_dd_g3", "bld_dd_h2"]


def corners(b, grow=0.0):
    s, c = math.sin(b["yaw"]), math.cos(b["yaw"])
    w, d = b["width_m"] / 2 + grow, b["depth_m"]
    return [(b["position"][0] + c * x + s * z, b["position"][2] - s * x + c * z)
            for x, z in ((-w, grow), (w, grow), (w, -d - grow), (-w, -d - grow))]


def overlap(p, q):
    for poly in (p, q):
        for i in range(4):
            ax, az = poly[(i + 1) % 4][1] - poly[i][1], poly[i][0] - poly[(i + 1) % 4][0]
            a = [x * ax + z * az for x, z in p]
            b = [x * ax + z * az for x, z in q]
            if max(a) <= min(b) or max(b) <= min(a):
                return False
    return True


def reach(eye, ang, polys):
    dx, dz = math.cos(ang), math.sin(ang)
    best = 1e9
    for p in polys:
        for i in range(4):
            (ax, az), (bx, bz) = p[i], p[(i + 1) % 4]
            ex, ez = bx - ax, bz - az
            den = dx * ez - dz * ex
            if abs(den) < 1e-9:
                continue
            t = ((ax - eye[0]) * ez - (az - eye[1]) * ex) / den
            u = ((ax - eye[0]) * dz - (az - eye[1]) * dx) / den
            if t > 0 and 0 <= u <= 1:
                best = min(best, t)
    return best


def main():
    raw = open(LAYOUT, "rb").read().decode("utf-8")
    lay = json.loads(raw)
    if PASS in lay["passes"]:
        raise SystemExit("already applied")
    road = json.load(open(CENTRE, encoding="utf-8"))["samples"]
    blocks = [i for i in lay["instances"] if i["kind"].startswith("building")]
    polys = [corners(b) for b in blocks]
    proto = {a: next(b for b in blocks if b["asset"] == a and b["kind"] == "building") for a in CYCLE}
    eyes = [s for s in road if EYES_S[0] <= s["offset_m"] <= EYES_S[1]]
    hub = eyes[len(eyes) // 2]
    out = []

    def open_rays(ps):
        n = []
        for e in eyes[::3]:
            o = (e["pos"][0], e["pos"][2])
            for deg in range(-120, -18, 3):
                if reach(o, math.radians(deg), ps) > OPEN_M:
                    n.append((o, math.radians(deg)))
        return n

    rays = open_rays(polys)
    print("open sight lines before:", len(rays))
    for r in (20, 24, 28, 34, 40, 48, 56, 66, 78):
        for deg in range(-122, -16, 3):
            a = math.radians(deg)
            src = proto[CYCLE[(len(out) * 3 + r) % len(CYCLE)]]
            b = dict(src)
            b["position"] = [round(hub["pos"][0] + r * math.cos(a), 3), round(hub["pos"][1] + 0.15, 3), round(hub["pos"][2] + r * math.sin(a), 3)]
            b["yaw"] = round(math.atan2(-math.cos(a), -math.sin(a)), 5)  # front (+Z local) looks back at the bend
            poly = corners(b, GAP_M)
            if any(overlap(poly, p) for p in polys):
                continue
            if any(overlap(poly, [(s["pos"][0] + x, s["pos"][2] + z) for x, z in ((-ROAD_CLEAR_M, -ROAD_CLEAR_M), (ROAD_CLEAR_M, -ROAD_CLEAR_M), (ROAD_CLEAR_M, ROAD_CLEAR_M), (-ROAD_CLEAR_M, ROAD_CLEAR_M))]) for s in road[::2]):
                continue
            hits = [q for q in rays if reach(q[0], q[1], [corners(b)]) < OPEN_M]
            if len(hits) < 3:
                continue
            b.update({"district": "viraj", "side": "left", "s_offset_m": hub["offset_m"], "row_back_m": float(r)})
            if r > NEAR_M:
                b.update({"kind": "building_lod2_only", "lod_policy": "LOD2_only", "tris_lod2": 10})
                b.pop("storeys", None)
            out.append(b)
            polys.append(corners(b))
            rays = [q for q in rays if q not in hits]
    print("open sight lines after:", len(rays), "blocks added:", [(b["asset"], b["kind"], b["row_back_m"], b["position"]) for b in out])
    lay["instances"] += out
    lay["passes"].append(PASS)
    text = json.dumps(lay, separators=None, ensure_ascii=False)
    open(LAYOUT, "wb").write(text.encode("utf-8"))
    mp = os.path.join(REPO, "ASSET_MANIFEST.json")
    m = open(mp, "rb").read().decode("utf-8")
    old, new = raw.encode("utf-8"), text.encode("utf-8")
    oh = hashlib.sha256(old).hexdigest()
    assert m.count(oh) == 1 and m.count('"bytes": %d,' % len(old)) >= 1, "manifest record"
    at = m.index(oh)
    head = m.rindex('"bytes": %d,' % len(old), 0, at)
    m = m[:head] + m[head:].replace('"bytes": %d,' % len(old), '"bytes": %d,' % len(new), 1).replace(oh, hashlib.sha256(new).hexdigest(), 1)
    open(mp, "wb").write(m.encode("utf-8"))


if __name__ == "__main__":
    main()
