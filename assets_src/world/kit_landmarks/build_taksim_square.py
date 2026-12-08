"""Taksim square kit (Blender 5.3, deterministic, procedural only, no downloads). Original design, no real monument,
operator or livery is copied.

Run from the repo root:
  /opt/blender/blender -b --factory-startup --python assets_src/world/kit_landmarks/build_taksim_square.py
  (Windows: "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python ...)

The meydan stretch of the Taksim Ridge Loop (s 1903..2033 of the 2049 m lap) gets an open city square on the left side of
the road: stone apron in six tiles that follow the road bend, a guard wall of stone bollards with an iron rail, one central
monument (the "Sun Column of Arden Bay": stepped rosette, relief plinth, fluted travertine column, brass sunburst crown), a
short heritage tram line (flush rails, catenary) with one vintage two-tone car, lamp standards, benches and tree planters.
The geometry plan is assets_src/world/tracks/istanbul_taksim/taksim_square_plan.py (shared with the layout patch).

Frame of every prop (Blender metres, Z up; glTF export turns Z into Godot Y and Blender Y into -Godot Z):
  origin at ground level (apron top = sidewalk top). apron tiles: world axes (yaw 0); monument: base centre; tram line and
  car: centre on the rail axis, +X along the travel direction, +Y to the left of it (plaza side), rail top at Z 0;
  lamp / planter: base centre; bench: base centre, seat faces Blender -Y (Godot +Z, the layout yaw's front).

Output (game/assets/world/kits/istanbul/, the folder CityBuilder._prop_path searches after kits/props):
  prop_taksim_square_<name>.glb and _lod1.glb   one surface per material name, baked vertex AO, world-metre UVs.
  "-convcolonly" objects in the LOD0 file are the colliders (apron tiles: the guard wall; monument; tram car; poles).
  game/assets/world/kits/landmarks/landmark_taksim_square_report.json   triangles per asset and LOD

Materials (all existing MaterialLibrary slots; the CC0-textured ones project in world metres, no UV needed in the engine):
  M_Stone_Travertine (marble_01)  M_Stone_Ashlar (sandstone blocks)  M_Cobble (granite setts)  M_Wood_Yali_Dark / M_Wood_Oxblood
  (planks)  M_Rail (worn steel)  M_Iron_Black  M_Brass  M_Metal_Dark  M_Cart_Teal  M_Awn_Cream  M_Car_Glass  M_Lamp_Warm
  (emissive)  M_Foliage  M_Soil
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(REPO, "assets_src", "world", "tracks", "istanbul_taksim"))
sys.path.insert(0, os.path.join(REPO, "assets_src", "pipeline"))
import bake_vertex_ao as ao  # noqa: E402
import build_landmark as bl  # noqa: E402
import taksim_square_plan as plan  # noqa: E402

OUT_DIR = os.path.join(REPO, "game", "assets", "world", "kits", "istanbul")
REPORT = os.path.join(REPO, "game", "assets", "world", "kits", "landmarks", "landmark_taksim_square_report.json")

MATS = ["M_Stone_Travertine", "M_Stone_Ashlar", "M_Cobble", "M_Iron_Black", "M_Brass", "M_Lamp_Warm", "M_Rail",
        "M_Wood_Yali_Dark", "M_Cart_Teal", "M_Awn_Cream", "M_Car_Glass", "M_Metal_Dark", "M_Foliage", "M_Soil",
        "M_Wood_Oxblood"]
TRAV, ASH, COB, IRON, BRASS, LAMP, RAIL, WOOD, TEAL, CREAM, GLASS, MDARK, FOL, SOIL, OXB = range(len(MATS))
MAT_COLOURS = [(0.9, 0.82, 0.68), (0.85, 0.78, 0.65), (0.42, 0.4, 0.37), (0.11, 0.12, 0.13), (0.72, 0.54, 0.23),
               (1.0, 0.76, 0.48), (0.5, 0.49, 0.47), (0.54, 0.42, 0.31), (0.06, 0.3, 0.34), (0.91, 0.87, 0.77),
               (0.06, 0.09, 0.11), (0.17, 0.18, 0.2), (0.06, 0.22, 0.08), (0.23, 0.18, 0.13), (0.55, 0.29, 0.24)]
GLOW = frozenset({"M_Lamp_Warm"})
V = Vector


def B(g, o):
    """Godot world point -> Blender local (origin o)."""
    return V((g[0] - o[0], -(g[2] - o[2]), g[1] - o[1]))


def Bdir(dx, dz):
    return V((dx, -dz, 0.0))


class P(bl.Part):
    """bl.Part plus the shapes this kit needs."""

    def hexa(self, c, mat, smooth=False):
        """Convex hexahedron from 8 corners: bottom 0-3, top 4-7 (each loop in order), faces oriented from the centre."""
        c = [V(p) for p in c]
        ctr = sum(c, V((0, 0, 0))) / 8.0
        for idx in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            pts = [c[i] for i in idx]
            self.poly(pts, mat, sum(pts, V((0, 0, 0))) / 4.0 - ctr, smooth)

    def bar(self, a, b, w, h, mat):
        """Oriented box from a to b, cross-section w (sideways) x h (up-ish)."""
        a, b = V(a), V(b)
        d = (b - a)
        d.normalize()
        side = d.cross(V((0, 0, 1)))
        if side.length < 1e-4:
            side = V((1, 0, 0))
        side.normalize()
        up = side.cross(d)
        up.normalize()
        s, u = side * (w / 2), up * (h / 2)
        self.hexa([a - s - u, a + s - u, a + s + u, a - s + u, b - s - u, b + s - u, b + s + u, b - s + u], mat)

    def prism_x(self, x0, x1, prof, mat):
        """Extrude a convex (y, z) profile (counter-clockwise seen from +X) along X."""
        n = len(prof)
        cy = sum(p[0] for p in prof) / n
        cz = sum(p[1] for p in prof) / n
        for i in range(n):
            j = (i + 1) % n
            (ya, za), (yb, zb) = prof[i], prof[j]
            self.poly([(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)], mat, (0.0, (ya + yb) / 2 - cy, (za + zb) / 2 - cz))
        self.poly([(x0, y, z) for y, z in prof], mat, (-1, 0, 0))
        self.poly([(x1, y, z) for y, z in prof], mat, (1, 0, 0))

    def cyl_y(self, cx, cz, r, y0, y1, n, mat):
        """Wheel: cylinder along Y."""
        ring0 = [V((cx + r * math.cos(2 * math.pi * k / n), y0, cz + r * math.sin(2 * math.pi * k / n))) for k in range(n)]
        ring1 = [V((p.x, y1, p.z)) for p in ring0]
        for k in range(n):
            k2 = (k + 1) % n
            self.poly([ring0[k], ring0[k2], ring1[k2], ring1[k]], mat, ((ring0[k].x + ring0[k2].x) / 2 - cx, 0.0, (ring0[k].z + ring0[k2].z) / 2 - cz), True)
        self.poly(ring0, mat, (0, -1, 0))
        self.poly(ring1, mat, (0, 1, 0))

    def ring_flat(self, r0, r1, z0, z1, n, mat, cx=0.0, cy=0.0, a0=0.0, arc=2 * math.pi):
        """Annulus slab r0..r1, z0..z1 (a ring, or a wedge when arc < 2 pi)."""
        full = arc >= 2 * math.pi - 1e-6
        steps = n if full else max(1, n)
        for k in range(steps):
            aa, ab = a0 + arc * k / n, a0 + arc * (k + 1) / n
            ca, sa, cb, sb = math.cos(aa), math.sin(aa), math.cos(ab), math.sin(ab)
            def q(r, z, c, s):
                return V((cx + r * c, cy + r * s, z))
            self.poly([q(r0, z1, ca, sa), q(r1, z1, ca, sa), q(r1, z1, cb, sb), q(r0, z1, cb, sb)], mat, (0, 0, 1))
            self.poly([q(r1, z0, ca, sa), q(r1, z1, ca, sa), q(r1, z1, cb, sb), q(r1, z0, cb, sb)], mat, (math.cos((aa + ab) / 2), math.sin((aa + ab) / 2), 0))
            if r0 > 0.0:
                self.poly([q(r0, z0, ca, sa), q(r0, z1, ca, sa), q(r0, z1, cb, sb), q(r0, z0, cb, sb)], mat, (-math.cos((aa + ab) / 2), -math.sin((aa + ab) / 2), 0))

    def ico(self, centre, r, mat, sub=1, squash=1.0):
        before = set(self.bm.faces)
        res = bmesh.ops.create_icosphere(self.bm, subdivisions=sub, radius=r, matrix=Matrix.Translation(V(centre)))
        for v in res["verts"]:
            v.co.z = centre[2] + (v.co.z - centre[2]) * squash
        for f in set(self.bm.faces) - before:
            f.material_index = mat
            f.smooth = True

    def torus(self, centre, e1, e2, R, r, segs, rsegs, mat):
        centre, e1, e2 = V(centre), V(e1), V(e2)
        nrm = e1.cross(e2)
        rows = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            rad = e1 * math.cos(a) + e2 * math.sin(a)
            c = centre + rad * R
            rows.append([(c + rad * (r * math.cos(2 * math.pi * j / rsegs)) + nrm * (r * math.sin(2 * math.pi * j / rsegs)), c) for j in range(rsegs)])
        for i in range(segs):
            i2 = (i + 1) % segs
            for j in range(rsegs):
                j2 = (j + 1) % rsegs
                quad = [rows[i][j][0], rows[i2][j][0], rows[i2][j2][0], rows[i][j2][0]]
                mid = sum(quad, V((0, 0, 0))) / 4.0
                self.poly(quad, mat, mid - (rows[i][j][1] + rows[i2][j][1]) / 2.0, True)

    def spike(self, base, direction, r0, length, mat, sides=4):
        base, d = V(base), V(direction).normalized()
        side = d.cross(V((0, 0, 1)))
        if side.length < 1e-3:
            side = V((1, 0, 0))
        side.normalize()
        up = side.cross(d).normalized()
        ring = [base + (side * math.cos(2 * math.pi * k / sides) + up * math.sin(2 * math.pi * k / sides)) * r0 for k in range(sides)]
        tip = base + d * length
        for k in range(sides):
            k2 = (k + 1) % sides
            self.poly([ring[k], ring[k2], tip], mat, (ring[k] + ring[k2]) / 2.0 - base)

    def disc_on(self, fr, r, cv, o0, o1, n, mat):
        """Raised disc on a wall frame: flat top at o1, side quads from o0."""
        pts0 = [fr.at(r * math.cos(2 * math.pi * k / n), cv + r * math.sin(2 * math.pi * k / n), o0) for k in range(n)]
        pts1 = [fr.at(r * math.cos(2 * math.pi * k / n), cv + r * math.sin(2 * math.pi * k / n), o1) for k in range(n)]
        self.poly(pts1, mat, fr.n3)
        c1 = fr.at(0.0, cv, o1)
        for k in range(n):
            k2 = (k + 1) % n
            self.poly([pts0[k], pts0[k2], pts1[k2], pts1[k]], mat, (pts1[k] + pts1[k2]) / 2.0 - c1)


# ---------------------------------------------------------------------------------------------------------------------
# apron tiles
# ---------------------------------------------------------------------------------------------------------------------

def tile_s_values(a, b, step):
    n = max(1, int(math.ceil((b - a) / step)))
    return [a + (b - a) * k / n for k in range(n + 1)]


def grid_lines():
    """Centres of the transverse inlay lines along s, and of the longitudinal ones along lateral."""
    ls, s = [], plan.PLAZA_S0 + plan.GRID_M * 0.5
    while s < plan.PLAZA_S1:
        ls.append(s)
        s += plan.GRID_M
    ll, lat = [], plan.BAND_LATS[2] + 3.5
    while lat < plan.BAND_LATS[3] - 1.0:
        ll.append(lat)
        lat += plan.GRID_M
    return ls, ll


def build_tile(p, k, detail):
    a, b = plan.tile_ranges()[k]
    o = plan.tile_origin(k)
    lines_s, lines_l = grid_lines()
    hw = 0.15
    ss = set(tile_s_values(a, b, 2.0 if detail == 0 else 4.0))
    s_in_line = []
    for c in lines_s:
        lo, hi = max(a, c - hw), min(b, c + hw)
        if lo < hi - 1e-6:
            ss.update((lo, hi))
            s_in_line.append((lo, hi))
    ss = sorted(ss)
    lats = list(plan.BAND_LATS[:3])
    lat_in_line = []
    for c in lines_l:
        lats += [c - hw, c + hw]
        lat_in_line.append((c - hw, c + hw))
    lats += list(plan.BAND_LATS[3:])
    mats = {"trav": TRAV, "ash": ASH, "cobble": COB}

    def band_mat(l0, l1):
        mid = (l0 + l1) / 2
        for j in range(len(plan.BAND_LATS) - 1):
            if plan.BAND_LATS[j] <= mid <= plan.BAND_LATS[j + 1]:
                return plan.BAND_MATS[j], j
        return "cobble", 2

    for s0, s1 in zip(ss[:-1], ss[1:]):
        sm = (s0 + s1) / 2
        on_s_line = any(lo - 1e-6 <= sm <= hi + 1e-6 for lo, hi in s_in_line)
        for l0, l1 in zip(lats[:-1], lats[1:]):
            name, j = band_mat(l0, l1)
            if name == "cobble" and detail == 0:
                lm = (l0 + l1) / 2
                if on_s_line or any(lo <= lm <= hi for lo, hi in lat_in_line):
                    name = "trav"
            elif name == "cobble" and detail == 1:
                pass
            m = mats[name]
            quad = [B(plan.pt(s0, l0), o), B(plan.pt(s0, l1), o), B(plan.pt(s1, l1), o), B(plan.pt(s1, l0), o)]
            p.poly(quad, m, (0, 0, 1))
        # outer edge skirt (kerb course) down to the ground
        e0, e1 = B(plan.pt(s0, plan.LAT_OUT), o), B(plan.pt(s1, plan.LAT_OUT), o)
        nx, nz = plan.left_normal(sm)
        p.poly([e0, e1, e1 - V((0, 0, 0.45)), e0 - V((0, 0, 0.45))], ASH, Bdir(nx, nz))
    # cut ends of the plaza (first and last tile): a stone skirt face
    for end, sgn in ((0, -1.0), (len(plan.tile_ranges()) - 1, 1.0)):
        if k != end:
            continue
        s = a if sgn < 0 else b
        _x, _y, _z, tx, tz = plan.frame(s)
        for j in range(len(plan.BAND_LATS) - 1):
            q0, q1 = B(plan.pt(s, plan.BAND_LATS[j]), o), B(plan.pt(s, plan.BAND_LATS[j + 1]), o)
            p.poly([q0, q1, q1 - V((0, 0, 0.45)), q0 - V((0, 0, 0.45))], ASH, Bdir(sgn * tx, sgn * tz))
    # guard wall: bollards with an iron rail
    length = b - a
    n_boll = max(2, int(round(length / 3.0)))
    nodes = [a] + [a + length * (i + 0.5) / n_boll for i in range(n_boll)] + [b]
    prof0 = [(0.19, 0.0), (0.19, 0.12), (0.15, 0.17), (0.15, 0.72), (0.18, 0.78), (0.18, 0.84), (0.1, 0.92), (0.0, 0.97)]
    prof1 = [(0.17, 0.0), (0.15, 0.8), (0.0, 0.93)]
    for s in nodes[1:-1]:
        c = B(plan.pt(s, plan.WALL_LAT), o)
        p.lathe(prof0 if detail == 0 else prof1, 8 if detail == 0 else 6, ASH, c.x, c.y)
    if detail == 0:
        for z in (0.74, 0.46):
            for s0, s1 in zip(nodes[:-1], nodes[1:]):
                p.bar(B(plan.pt(s0, plan.WALL_LAT), o) + V((0, 0, z)), B(plan.pt(s1, plan.WALL_LAT), o) + V((0, 0, z)), 0.05, 0.05, IRON)


def build_tile_colliders(k):
    """Convex wall segments along the guard wall: lateral 9.15..9.45, from 0.3 m under the apron to 1.55 m above it."""
    a, b = plan.tile_ranges()[k]
    o = plan.tile_origin(k)
    objs = []
    ss = tile_s_values(a, b, 2.0)
    for i, (s0, s1) in enumerate(zip(ss[:-1], ss[1:])):
        q = P(0)
        pts = []
        for s in (s0 - 0.12, s1 + 0.12):
            pts.append((B(plan.pt(s, 9.12 + plan.WIDEN_M), o), B(plan.pt(s, 9.48 + plan.WIDEN_M), o)))
        (i0, o0), (i1, o1) = pts
        zb, zt = V((0, 0, -0.3)), V((0, 0, 1.55))
        q.hexa([i0 + zb, o0 + zb, o1 + zb, i1 + zb, i0 + zt, o0 + zt, o1 + zt, i1 + zt], 0)
        objs.append(("tile%d_wall%02d-convcolonly" % (k, i), q))
    return objs


# ---------------------------------------------------------------------------------------------------------------------
# monument
# ---------------------------------------------------------------------------------------------------------------------

def icosa_dirs():
    t = (1 + math.sqrt(5)) / 2
    verts = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    verts = [V(v).normalized() for v in verts]
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
             (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    cent = [((verts[a] + verts[b] + verts[c]) / 3).normalized() for a, b, c in faces]
    return verts, cent


def fluted_shaft(p, z0, z1, r0, r1, flutes, rings, mat, depth=0.07, bulge=0.05):
    n = 2 * flutes if flutes else 14
    rows = []
    for i in range(rings):
        t = i / (rings - 1)
        z = z0 + (z1 - z0) * t
        r = r0 + (r1 - r0) * t + bulge * math.sin(math.pi * t)
        rows.append([V(((r - (depth if (flutes and kk % 2) else 0.0)) * math.cos(2 * math.pi * kk / n),
                        (r - (depth if (flutes and kk % 2) else 0.0)) * math.sin(2 * math.pi * kk / n), z)) for kk in range(n)])
    for i in range(rings - 1):
        for kk in range(n):
            k2 = (kk + 1) % n
            quad = [rows[i][kk], rows[i][k2], rows[i + 1][k2], rows[i + 1][kk]]
            mid = sum(quad, V((0, 0, 0))) / 4.0
            p.poly(quad, mat, (mid.x, mid.y, 0.0), True)


def build_monument(p, detail):
    d = detail
    seg = 40 if d == 0 else 20
    # stepped drum and the paving rosette
    p.lathe([(7.0, 0.0), (7.0, 0.18), (5.9, 0.18), (5.9, 0.36), (4.8, 0.36), (4.8, 0.54), (0.0, 0.54)], seg, TRAV)
    rseg = 64 if d == 0 else 32
    p.ring_flat(7.0, 7.45, 0.0, 0.035, rseg, ASH)
    p.ring_flat(8.0, 8.6, 0.0, 0.035, rseg, TRAV)
    p.ring_flat(11.0, 11.6, 0.0, 0.035, rseg, TRAV)
    p.ring_flat(13.2, 13.8, 0.0, 0.035, rseg, TRAV)
    spokes = 24 if d == 0 else 12
    for kk in range(spokes):
        for r0, r1, off in ((8.6, 11.0, 0.0), (11.6, 13.2, math.pi / spokes)):
            aa = 2 * math.pi * kk / spokes + off
            cb, sb = math.cos(aa), math.sin(aa)
            tt = V((-sb, cb, 0))
            w = 0.17
            ctr = lambda r, z: V((r * cb, r * sb, z))
            p.hexa([ctr(r0, 0.0) - tt * w, ctr(r1, 0.0) - tt * w, ctr(r1, 0.0) + tt * w, ctr(r0, 0.0) + tt * w,
                    ctr(r0, 0.035) - tt * w, ctr(r1, 0.035) - tt * w, ctr(r1, 0.035) + tt * w, ctr(r0, 0.035) + tt * w], TRAV)
    # base block, relief plinth
    p.box(-2.3, 2.3, -2.3, 2.3, 0.54, 1.0, ASH)
    p.box(-2.1, 2.1, -2.1, 2.1, 1.0, 1.12, TRAV)
    hd = 1.8
    p.box(-hd, hd, -hd, hd, 1.12, 4.4, TRAV)
    frames = [bl.Frame(0, hd, 1, 0, 0, 1, 1.0), bl.Frame(0, -hd, -1, 0, 0, -1, 1.0), bl.Frame(hd, 0, 0, 1, 1, 0, 1.0), bl.Frame(-hd, 0, 0, -1, -1, 0, 1.0)]
    for fr in frames:
        bw = 0.14
        for u0, u1, v0, v1 in ((-1.35, 1.35, 0.45, 0.45 + bw), (-1.35, 1.35, 3.05 - bw, 3.05), (-1.35, -1.35 + bw, 0.45, 3.05), (1.35 - bw, 1.35, 0.45, 3.05)):
            p.lbox(fr, u0, u1, v0, v1, 0.0, 0.12, ASH)
        if d == 0:
            p.disc_on(fr, 0.78, 1.85, 0.0, 0.08, 20, ASH)
            p.disc_on(fr, 0.55, 1.85, 0.08, 0.14, 16, TRAV)
            for kk, v0 in enumerate((0.65, 0.78, 0.91)):  # wave ridges below the medallion
                p.lbox(fr, -1.0, 1.0, v0, v0 + 0.07, 0.0, 0.09, ASH)
            for u in (-1.0, -0.5, 0.0, 0.5, 1.0):  # fluted drops under the cornice
                p.lbox(fr, u - 0.07, u + 0.07, 2.68, 2.9, 0.0, 0.07, ASH)
        else:
            p.disc_on(fr, 0.78, 1.85, 0.0, 0.1, 10, ASH)
    # cornice with dentils
    p.box(-2.05, 2.05, -2.05, 2.05, 4.4, 4.6, TRAV)
    p.box(-2.2, 2.2, -2.2, 2.2, 4.6, 4.75, ASH)
    p.box(-1.95, 1.95, -1.95, 1.95, 4.75, 5.3, TRAV)
    p.box(-2.05, 2.05, -2.05, 2.05, 5.3, 5.42, ASH)
    if d == 0:
        for fr in frames:
            for u in [-1.8 + 0.3 * i for i in range(13)]:
                p.lbox(fr, u - 0.09, u + 0.09, 4.2 - 1.0, 4.4 - 1.0, 0.0, 0.17, TRAV)
    # corner pillars with brass globes
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = 2.0 * sx, 2.0 * sy
            p.box(cx - 0.25, cx + 0.25, cy - 0.25, cy + 0.25, 1.12, 2.7, ASH)
            p.box(cx - 0.32, cx + 0.32, cy - 0.32, cy + 0.32, 2.7, 2.85, TRAV)
            p.lathe([(0.0, 2.85), (0.2, 2.9), (0.3, 3.1), (0.28, 3.3), (0.12, 3.46), (0.0, 3.5)], 10 if d == 0 else 6, BRASS, cx, cy)
    # column
    p.lathe([(1.55, 5.42), (1.55, 5.62), (1.3, 5.7), (1.36, 5.85), (1.12, 5.98), (1.0, 6.05)], 24 if d == 0 else 12, TRAV)
    fluted_shaft(p, 6.05, 22.0, 0.98, 0.8, 20 if d == 0 else 0, 7 if d == 0 else 4, TRAV)
    for zc in (10.0, 14.0, 18.0) if d == 0 else (14.0,):  # brass garland bands
        p.lathe([(0.99, zc - 0.12), (1.04, zc - 0.1), (1.04, zc + 0.1), (0.99, zc + 0.12)], 24 if d == 0 else 12, BRASS)
    # capital: echinus, two tiers of leaves, abacus
    p.lathe([(0.84, 22.0), (0.9, 22.12), (1.12, 22.4), (1.32, 22.78), (1.4, 22.96)], 24 if d == 0 else 12, TRAV)
    leaves = 8
    for tier, (zb, rb, lean) in enumerate(((22.05, 0.84, 0.32), (22.5, 1.08, 0.3))):
        for kk in range(leaves):
            a = 2 * math.pi * (kk + 0.5 * tier) / leaves
            e = V((math.cos(a), math.sin(a), 0.0))
            t = V((-math.sin(a), math.cos(a), 0.0))
            ht = 0.7 if tier == 0 else 0.55
            w0, w1 = 0.2, 0.3
            c = [e * rb - t * w0, e * rb + t * w0, e * (rb + 0.16) + t * w0, e * (rb + 0.16) - t * w0,
                 e * (rb + 0.08 + lean) - t * w1, e * (rb + 0.08 + lean) + t * w1, e * (rb + 0.2 + lean) + t * w1, e * (rb + 0.2 + lean) - t * w1]
            c = [V((q.x, q.y, zb)) for q in c[:4]] + [V((q.x, q.y, zb + ht)) for q in c[4:]]
            p.hexa(c, TRAV if tier == 0 else ASH)
            if d == 1:
                break
    p.box(-1.45, 1.45, -1.45, 1.45, 22.96, 23.3, TRAV)
    p.box(-1.2, 1.2, -1.2, 1.2, 23.3, 23.42, ASH)
    # crown: brass neck, sun sphere, 32 rays, orbit ring
    zc = 25.2
    p.lathe([(0.0, 23.42), (0.5, 23.45), (0.4, 23.7), (0.26, 24.0), (0.34, 24.2), (0.0, 24.3)], 12 if d == 0 else 8, BRASS)
    sph = [(0.0, zc - 0.8)] + [(0.8 * math.sin(math.pi * i / 8), zc - 0.8 * math.cos(math.pi * i / 8)) for i in range(1, 8)] + [(0.0, zc + 0.8)]
    p.lathe([(r, z) for r, z in sph], 16 if d == 0 else 8, BRASS)
    verts, cent = icosa_dirs()
    for dv in verts:
        p.spike(V((0, 0, zc)) + dv * 0.7, dv, 0.13, 1.7, BRASS, 4)
    if d == 0:
        for dv in cent:
            p.spike(V((0, 0, zc)) + dv * 0.7, dv, 0.09, 0.9, BRASS, 3)
    tilt = math.radians(25.0)
    e1 = V((math.cos(tilt), 0.0, math.sin(tilt)))
    e2 = V((0.0, 1.0, 0.0))
    p.torus((0, 0, zc), e1, e2, 2.25, 0.06, 40 if d == 0 else 20, 6 if d == 0 else 4, BRASS)


def monument_colliders():
    out = []
    q = P(0)
    q.box(-2.4, 2.4, -2.4, 2.4, 0.0, 6.0, 0)
    out.append(("monument_base-convcolonly", q))
    q = P(0)
    n = 8
    for kk in range(n):
        a0, a1 = 2 * math.pi * kk / n, 2 * math.pi * (kk + 1) / n
        r = 1.1
        q.poly([V((r * math.cos(a0), r * math.sin(a0), 6.0)), V((r * math.cos(a1), r * math.sin(a1), 6.0)), V((r * math.cos(a1), r * math.sin(a1), 23.0)), V((r * math.cos(a0), r * math.sin(a0), 23.0))], 0, (math.cos((a0 + a1) / 2), math.sin((a0 + a1) / 2), 0))
    q.poly([V((1.1 * math.cos(2 * math.pi * kk / n), 1.1 * math.sin(2 * math.pi * kk / n), 23.0)) for kk in range(n)], 0, (0, 0, 1))
    q.poly([V((1.1 * math.cos(2 * math.pi * kk / n), 1.1 * math.sin(2 * math.pi * kk / n), 6.0)) for kk in range(n)], 0, (0, 0, -1))
    out.append(("monument_shaft-convcolonly", q))
    return out


# ---------------------------------------------------------------------------------------------------------------------
# tram car
# ---------------------------------------------------------------------------------------------------------------------

def build_tram(p, detail):
    d = detail
    HL = 6.2      # half length
    hw = 1.2      # half width
    zf = 0.82     # floor
    # undercarriage, skirt
    p.box(-5.6, 5.6, -0.95, 0.95, 0.5, zf, MDARK)
    # lower body (teal), cream waist rail, belt line
    p.box(-HL, HL, -hw + 0.02, hw - 0.02, zf, 1.5, TEAL)
    p.box(-HL - 0.02, HL + 0.02, -hw, hw, 1.5, 1.64, CREAM)
    p.box(-HL, HL, -hw - 0.01, hw + 0.01, 1.0, 1.04, CREAM)      # lower beading
    if d == 0:
        p.box(-HL, HL, -hw - 0.01, hw + 0.01, 1.22, 1.25, CREAM)
        for sgn in (-1, 1):
            for x0 in (-5.4, -3.6, -1.1, 1.1, 3.6, 5.4):        # panel mouldings below the windows
                p.box(x0 - 0.8, x0 + 0.8, sgn * (hw + 0.012) - 0.012, sgn * (hw + 0.012) + 0.012, 1.08, 1.46, MDARK)
    # window band: dark glass core, cream pillars, top rail
    p.box(-HL + 0.05, HL - 0.05, -hw + 0.05, hw - 0.05, 1.64, 2.5, GLASS)
    p.box(-HL - 0.02, HL + 0.02, -hw, hw, 2.5, 2.66, CREAM)
    px = [-5.9 + 1.18 * i for i in range(11)] if d == 0 else [-5.9 + 2.36 * i for i in range(6)]
    for x in px:
        p.box(x - 0.06, x + 0.06, -hw - 0.025, hw + 0.025, 1.64, 2.5, CREAM)
    # warm interior lamp strips behind the glass (emissive at night)
    for sgn in (-1, 1):
        p.box(-5.4, 5.4, sgn * (hw - 0.07) - 0.02, sgn * (hw - 0.07) + 0.02, 2.3, 2.42, LAMP)
    # doors: two cream leaves per side with a glass pane and a brass hand rail, steps below
    for sgn in (-1, 1):
        for xc in (-2.4, 2.4):
            y = sgn * (hw + 0.035)
            p.box(xc - 0.62, xc + 0.62, y - 0.03, y + 0.03, 0.95, 2.5, CREAM)
            p.box(xc - 0.42, xc + 0.42, y + sgn * 0.03 - 0.005, y + sgn * 0.03 + 0.005, 1.75, 2.38, GLASS)
            if d == 0:
                for dx in (-0.7, 0.7):
                    p.box(xc + dx - 0.02, xc + dx + 0.02, sgn * (hw + 0.14) - 0.02, sgn * (hw + 0.14) + 0.02, 0.8, 1.95, BRASS)
                p.box(xc - 0.55, xc + 0.55, sgn * (hw + 0.2) - 0.2, sgn * (hw + 0.2) + 0.2, 0.52, 0.58, MDARK)
                p.box(xc - 0.55, xc + 0.55, sgn * (hw + 0.12) - 0.12, sgn * (hw + 0.12) + 0.12, 0.7, 0.76, MDARK)
    # ends: windscreen, mullions, headlamp, destination board, buffers, lifeguard fender
    for sgn in (-1, 1):
        x = sgn * HL
        p.poly([V((x + sgn * 0.005, -0.85, 1.7)), V((x + sgn * 0.005, 0.85, 1.7)), V((x + sgn * 0.005, 0.85, 2.42)), V((x + sgn * 0.005, -0.85, 2.42))], GLASS, (sgn, 0, 0))
        for y in (-0.85, -0.285, 0.285, 0.85):
            p.box(x - 0.04, x + 0.04 + sgn * 0.03, y - 0.05, y + 0.05, 1.66, 2.48, CREAM)
        p.box(x - 0.04, x + 0.04 + sgn * 0.03, -0.9, 0.9, 1.66, 1.74, CREAM)
        p.box(x - 0.04, x + sgn * 0.06, -0.62, 0.62, 2.7, 3.02, MDARK)
        p.box(x + sgn * 0.045, x + sgn * 0.065, -0.52, 0.52, 2.76, 2.96, LAMP)
        p.box(x, x + sgn * 0.12, -0.14, 0.14, 1.05, 1.33, MDARK)
        p.box(x + sgn * 0.12, x + sgn * 0.14, -0.1, 0.1, 1.1, 1.28, LAMP)
        for y in (-0.7, 0.7):
            p.box(x, x + sgn * 0.3, y - 0.12, y + 0.12, 0.5, 0.66, BRASS)
        p.box(x, x + sgn * 0.45, -0.95, 0.95, 0.36, 0.5, IRON)
        p.box(min(x, x - sgn * 0.6), max(x, x - sgn * 0.6), -0.95, 0.95, 0.5, zf, MDARK)   # headstock under the end wall
        if d == 0:
            for y in [-0.85 + 0.17 * i for i in range(11)]:
                p.box(x + sgn * 0.45, x + sgn * 0.5, y - 0.015, y + 0.015, 0.2, 0.5, IRON)
    # roof: main arc, clerestory monitor, trim
    def arc(half, z0, rise, n):
        return [(-half + 2 * half * i / n, z0 + rise * (1 - ((-half + 2 * half * i / n) / half) ** 2)) for i in range(n + 1)]
    top = arc(1.27, 2.66, 0.28, 8 if d == 0 else 4)
    prof = [(1.27, 2.66)] + [(y, z) for y, z in top[1:-1]][::-1] + [(-1.27, 2.66)]
    p.prism_x(-HL - 0.12, HL + 0.12, prof, WOOD)
    p.box(-HL - 0.12, HL + 0.12, -1.3, -1.25, 2.58, 2.7, CREAM)   # eave rails
    p.box(-HL - 0.12, HL + 0.12, 1.25, 1.3, 2.58, 2.7, CREAM)
    # monitor (clerestory): glass sides, cream mullions, arched wooden lid
    p.box(-4.8, 4.8, -0.52, 0.52, 2.9, 3.14, GLASS)
    for x in ([-4.8 + 1.2 * i for i in range(9)] if d == 0 else [-4.8, 0.0, 4.8]):
        p.box(x - 0.04, x + 0.04, -0.56, 0.56, 2.9, 3.14, CREAM)
    mprof = [(0.64, 3.14)] + [(y, z) for y, z in arc(0.64, 3.14, 0.16, 4 if d == 0 else 2)[1:-1]][::-1] + [(-0.64, 3.14)]
    p.prism_x(-5.0, 5.0, mprof, WOOD)
    # pantograph (single arm, on the main roof near one end)
    bx = -5.7
    p.box(bx - 0.45, bx + 0.45, -0.5, 0.5, 2.93, 3.0, MDARK)
    for y in (-0.28, 0.28):
        p.bar(V((bx - 0.2, y, 3.0)), V((bx + 0.85, y, 4.05)), 0.07, 0.06, MDARK)
        p.bar(V((bx + 0.85, y, 4.05)), V((bx - 0.1, y, 4.93)), 0.06, 0.05, MDARK)
    p.box(bx - 0.14, bx - 0.04, -0.75, 0.75, 4.93, 5.0, BRASS)
    p.box(bx - 0.16, bx - 0.02, -0.08, 0.08, 4.88, 4.93, MDARK)
    if d == 0:
        p.bar(V((bx - 0.2, -0.28, 3.05)), V((bx - 0.2, 0.28, 3.05)), 0.05, 0.05, MDARK)
        p.bar(V((bx + 0.85, -0.28, 4.05)), V((bx + 0.85, 0.28, 4.05)), 0.05, 0.05, MDARK)
        for y in (-0.3, 0.3):
            p.box(bx + 0.3 - 0.05, bx + 0.3 + 0.05, y - 0.04, y + 0.04, 2.98, 3.1, CREAM)
    # bogies and wheels
    for bxc in (-3.9, 3.9):
        p.box(bxc - 1.15, bxc + 1.15, -0.88, 0.88, 0.28, 0.5, MDARK)
        for dx in (-0.62, 0.62):
            wx = bxc + dx
            for y0, y1 in ((-0.8, -0.66), (0.66, 0.8)):
                p.cyl_y(wx, 0.34, 0.34, y0, y1, 14 if d == 0 else 8, IRON)
            if d == 0:
                p.bar(V((wx, -0.74, 0.34)), V((wx, 0.74, 0.34)), 0.08, 0.08, MDARK)
    return p


def tram_colliders():
    q = P(0)
    q.box(-6.5, 6.5, -1.3, 1.3, 0.3, 3.4, 0)
    return [("tram_body-convcolonly", q)]


# ---------------------------------------------------------------------------------------------------------------------
# tram line
# ---------------------------------------------------------------------------------------------------------------------

def build_tramline(p, detail):
    d = detail
    L = plan.tram_line()["length"]
    h = L / 2.0
    # bed: stone edging, setts between, steel groove strips, rails
    p.box(-h, h, -1.95, -1.7, 0.0, 0.045, ASH)
    p.box(-h, h, 1.7, 1.95, 0.0, 0.045, ASH)
    p.box(-h, h, -1.7, 1.7, 0.0, 0.04, COB)
    gauge = 0.7175
    for sgn in (-1, 1):
        p.box(-h, h, sgn * gauge - 0.14, sgn * gauge + 0.14, 0.04, 0.05, MDARK)
        p.box(-h, h, sgn * gauge - 0.035, sgn * gauge + 0.035, 0.05, 0.15, RAIL)
        if d == 0:
            p.box(-h, h, sgn * gauge - 0.07, sgn * gauge + 0.07, 0.05, 0.065, RAIL)   # foot
    # buffer stops
    for sgn in (-1, 1):
        x = sgn * (h + 0.45)
        p.box(x - 0.4, x + 0.4, -1.2, 1.2, 0.0, 0.7, ASH)
        p.box(x - 0.45, x + 0.45, -1.3, 1.3, 0.7, 0.82, TRAV)
        p.box(x - sgn * 0.45 - 0.1, x - sgn * 0.45 + 0.1, -0.95, 0.95, 0.5, 0.66, IRON)
        for y in (-0.7, 0.7):
            p.box(x - sgn * 0.4, x - sgn * 0.55, y - 0.1, y + 0.1, 0.52, 0.64, BRASS)
    # catenary: poles on the road side, bracket arms, one contact wire
    n_poles = 4
    pole_x = [-h + 4.0 + (L - 8.0) * i / (n_poles - 1) for i in range(n_poles)]
    wire_z = 5.0
    for x in pole_x:
        py = -2.6
        p.box(x - 0.22, x + 0.22, py - 0.22, py + 0.22, 0.0, 0.5, ASH)
        p.box(x - 0.27, x + 0.27, py - 0.27, py + 0.27, 0.5, 0.58, TRAV)
        p.lathe([(0.16, 0.58), (0.12, 1.0), (0.1, 3.0), (0.08, 6.3), (0.0, 6.42)], 10 if d == 0 else 6, IRON, x, py)
        if d == 0:
            for zc in (1.1, 3.4):
                p.lathe([(0.115, zc), (0.15, zc + 0.04), (0.15, zc + 0.14), (0.115, zc + 0.18)], 10, BRASS, x, py)
        p.bar(V((x, py, 6.0)), V((x, 0.0, 5.55)), 0.06, 0.06, IRON)
        p.bar(V((x, py, 5.2)), V((x, py + 1.0, 5.9)), 0.05, 0.05, IRON)
        p.bar(V((x, 0.0, 5.55)), V((x, 0.0, wire_z + 0.03)), 0.03, 0.03, MDARK)
        p.lathe([(0.0, 5.55), (0.07, 5.55), (0.07, 5.45), (0.0, 5.4)], 6, BRASS, x, 0.0)
    p.box(-h - 0.2, h + 0.2, -0.015, 0.015, wire_z - 0.015, wire_z + 0.015, MDARK)


# ---------------------------------------------------------------------------------------------------------------------
# lamp, bench, planter
# ---------------------------------------------------------------------------------------------------------------------

def build_lamp(p, detail):
    d = detail
    p.box(-0.28, 0.28, -0.28, 0.28, 0.0, 0.5, ASH)
    p.box(-0.34, 0.34, -0.34, 0.34, 0.5, 0.6, TRAV)
    segs = 10 if d == 0 else 6
    p.lathe([(0.17, 0.6), (0.12, 0.95), (0.095, 1.5), (0.09, 3.9), (0.13, 3.98), (0.0, 4.02)], segs, IRON)
    if d == 0:
        for zc in (0.95, 2.1, 3.7):
            p.lathe([(0.115, zc), (0.15, zc + 0.04), (0.15, zc + 0.12), (0.115, zc + 0.16)], segs, BRASS)
    for sgn in (-1, 1):   # two bracket arms with hanging lanterns
        p.bar(V((0, 0, 3.55)), V((sgn * 0.95, 0, 3.55)), 0.05, 0.05, IRON)
        p.bar(V((0.0, 0, 3.15)), V((sgn * 0.7, 0, 3.55)), 0.04, 0.04, IRON)
        lx = sgn * 0.95
        p.lathe([(0.0, 3.4), (0.16, 3.43), (0.2, 3.5)], 8, IRON, lx, 0)
        p.lathe([(0.17, 3.48), (0.2, 3.5), (0.2, 3.9)], 8 if d == 0 else 6, LAMP, lx, 0)
        p.lathe([(0.27, 3.9), (0.12, 4.05), (0.0, 4.12)], 8 if d == 0 else 6, BRASS, lx, 0)
    p.lathe([(0.17, 4.0), (0.22, 4.05), (0.22, 4.55)], 8 if d == 0 else 6, LAMP)
    p.lathe([(0.3, 4.55), (0.14, 4.72), (0.0, 4.8)], 8 if d == 0 else 6, BRASS)
    p.lathe([(0.04, 4.78), (0.04, 5.2), (0.0, 5.35)], 6, IRON)


def build_bench(p, detail):
    d = detail
    for x in (-0.78, 0.78):
        p.bar(V((x, -0.22, 0.0)), V((x, -0.2, 0.43)), 0.05, 0.05, IRON)
        p.bar(V((x, 0.2, 0.0)), V((x, 0.22, 0.43)), 0.05, 0.05, IRON)
        p.bar(V((x, 0.2, 0.43)), V((x, 0.3, 0.92)), 0.05, 0.05, IRON)
        p.bar(V((x, -0.25, 0.62)), V((x, 0.22, 0.62)), 0.05, 0.05, IRON)
    for y in ((-0.18, 0.0, 0.18) if d == 0 else (-0.12, 0.12)):
        p.box(-0.92, 0.92, y - 0.07 if d == 0 else y - 0.1, y + 0.07 if d == 0 else y + 0.1, 0.43, 0.47, WOOD)
    for i, z in enumerate((0.56, 0.7, 0.84) if d == 0 else (0.62, 0.82)):
        yy = 0.22 + 0.1 * (z - 0.43) / 0.5
        p.box(-0.92, 0.92, yy, yy + 0.03, z, z + 0.11, WOOD)


def build_planter(p, detail):
    d = detail
    p.box(-0.85, 0.85, -0.85, 0.85, 0.0, 0.58, ASH)
    p.box(-0.93, 0.93, -0.93, 0.93, 0.58, 0.68, TRAV)
    p.box(-0.72, 0.72, -0.72, 0.72, 0.68, 0.72, SOIL)
    p.lathe([(0.14, 0.72), (0.1, 1.6), (0.08, 2.9), (0.0, 3.0)], 8 if d == 0 else 5, WOOD)
    if d == 0:
        for a in (0.4, 2.3, 4.2):
            p.bar(V((0, 0, 2.2)), V((0.9 * math.cos(a), 0.9 * math.sin(a), 3.2)), 0.08, 0.08, WOOD)
    crowns = [((0, 0, 3.95), 1.5, 0.85), ((0.9, 0.3, 3.45), 1.0, 0.8), ((-0.8, -0.4, 3.5), 1.05, 0.8), ((0.2, -0.9, 3.6), 0.95, 0.8), ((-0.2, 0.8, 4.35), 0.95, 0.8)]
    for c, r, sq in (crowns if d == 0 else crowns[:3]):
        p.ico(c, r, FOL, 3 if d == 0 and r > 1.2 else (2 if d == 0 else 1), sq)


def build_kiosk(p, detail):
    d = detail
    hx, hy = 1.7, 1.2
    p.box(-hx - 0.1, hx + 0.1, -hy - 0.1, hy + 0.1, 0.0, 0.3, ASH)
    p.box(-hx, hx, -hy, hy, 0.3, 2.45, TEAL)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.box(sx * hx - 0.09, sx * hx + 0.09, sy * hy - 0.09, sy * hy + 0.09, 0.3, 2.5, CREAM)
    p.box(-hx - 0.04, hx + 0.04, -hy - 0.04, hy + 0.04, 1.0, 1.06, CREAM)           # waist rail
    # serving window on the front (-Y): glass, warm lit interior, counter shelf, brass rail
    p.box(-1.15, 1.15, -hy - 0.012, -hy, 1.2, 2.1, GLASS)
    p.box(-1.05, 1.05, -hy - 0.016, -hy - 0.01, 1.95, 2.05, LAMP)
    p.box(-1.3, 1.3, -hy - 0.4, -hy + 0.02, 1.05, 1.12, WOOD)
    p.bar(V((-1.25, -hy - 0.38, 1.2)), V((1.25, -hy - 0.38, 1.2)), 0.03, 0.03, BRASS)
    for x in (-1.15, 0.0, 1.15):
        p.box(x - 0.05, x + 0.05, -hy - 0.03, -hy + 0.01, 1.12, 2.15, CREAM)
    # side windows
    for sx in (-1, 1):
        p.box(sx * hx + (0.0 if sx > 0 else -0.012), sx * hx + (0.012 if sx > 0 else 0.0), -0.6, 0.6, 1.3, 2.05, GLASS)
    # awning over the counter, striped cream and teal, on two brackets
    for i in range(7 if d == 0 else 3):
        w = 3.4 / (7 if d == 0 else 3)
        x0 = -1.7 + i * w
        p.hexa([V((x0, -hy - 0.02, 2.62)), V((x0 + w, -hy - 0.02, 2.62)), V((x0 + w, -hy - 0.02, 2.5)), V((x0, -hy - 0.02, 2.5)),
                V((x0, -hy - 1.1, 2.18)), V((x0 + w, -hy - 1.1, 2.18)), V((x0 + w, -hy - 1.1, 2.1)), V((x0, -hy - 1.1, 2.1))], CREAM if i % 2 == 0 else TEAL)
    for x in (-1.6, 1.6):
        p.bar(V((x, -hy, 2.0)), V((x, -hy - 1.0, 2.15)), 0.04, 0.04, IRON)
    # roof: hipped, dark metal, brass finial
    p.prism_x(-hx - 0.3, hx + 0.3, [(1.5, 2.5), (0.6, 3.05), (-0.6, 3.05), (-1.5, 2.5)], MDARK)
    p.box(-hx - 0.3, hx + 0.3, -1.52, 1.52, 2.45, 2.55, CREAM)
    p.lathe([(0.0, 3.05), (0.12, 3.08), (0.1, 3.3), (0.0, 3.5)], 8 if d == 0 else 5, BRASS)
    # sign board above the window and a stool
    p.box(-1.2, 1.2, -hy - 0.05, -hy, 2.18, 2.42, MDARK)
    p.box(-1.1, 1.1, -hy - 0.058, -hy - 0.05, 2.22, 2.38, LAMP)


# ---------------------------------------------------------------------------------------------------------------------
# export
# ---------------------------------------------------------------------------------------------------------------------

def project_uv(me):
    uv = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        n = poly.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            if ax == 0:
                uu, ww = v.y, v.z
            elif ax == 1:
                uu, ww = v.x, v.z
            else:
                uu, ww = v.x, v.y
            uv.data[li].uv = (uu, ww)


def make_object(name, part, mats, bake_cell, uv=True):
    mesh = bpy.data.meshes.new(name)
    part.bm.normal_update()
    part.bm.to_mesh(mesh)
    part.bm.free()
    for m in mats:
        mesh.materials.append(m)
    if uv:
        mesh.update()
        project_uv(mesh)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if bake_cell is not False:
        ao.bake_ao([obj], cell_m=bake_cell, glow_materials=GLOW)
    return obj


def col_object(name, part):
    mesh = bpy.data.meshes.new(name)
    part.bm.normal_update()
    part.bm.to_mesh(mesh)
    part.bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def tri_count(obj):
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def export(asset, builder, lod, mats, bake_cell, colliders=None):
    part = P(lod)
    builder(part, lod)
    fname = "prop_taksim_square_%s%s.glb" % (asset, "" if lod == 0 else "_lod1")
    obj = make_object("prop_taksim_square_%s" % asset, part, mats, bake_cell)
    per_mat = {}
    for poly in obj.data.polygons:
        n = MATS[poly.material_index]
        per_mat[n] = per_mat.get(n, 0) + len(poly.vertices) - 2
    objs = [obj]
    if lod == 0 and colliders:
        for name, cp in colliders:
            objs.append(col_object(name, cp))
    ao.export_glb_ao(os.path.join(OUT_DIR, fname), objs)
    t = tri_count(obj)
    dims = [round(x, 2) for x in obj.dimensions]
    print("[taksim_square] %s lod%d tris=%d dims=%s" % (asset, lod, t, dims))
    for o in objs:
        bpy.data.objects.remove(o)
    return {"file": "game/assets/world/kits/istanbul/" + fname, "tris": t, "dims_m": dims, "tris_per_material": per_mat,
            "colliders": [c[0] for c in (colliders or [])] if lod == 0 else []}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = []
    for name, col in zip(MATS, MAT_COLOURS):
        m = bpy.data.materials.new(name)
        m.diffuse_color = col + (1.0,)
        mats.append(m)
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/kit_landmarks/build_taksim_square.py", "plan": "assets_src/world/tracks/istanbul_taksim/taksim_square_plan.py", "assets": {}}
    # CityBuilder switches a prop to its _lod1 file by distance from the instance AABB centre (20 m in Taksim): for the large
    # one-off pieces (apron tiles, monument, tram, tram line) that would show the LOD1 almost always, so they ship one LOD
    # (1.4k to 7.4k triangles each); the small repeated props (lamp, bench, planter) carry a _lod1.
    jobs = []
    for k in range(plan.N_TILES):
        jobs.append(("apron_%02d" % k, (lambda p, d, k=k: build_tile(p, k, d)), 4.0, build_tile_colliders(k), (0,)))
    jobs += [("monument", build_monument, 3.0, monument_colliders(), (0,)), ("tram", build_tram, 1.5, tram_colliders(), (0,)),
             ("tramline", build_tramline, 6.0, None, (0,)), ("lamp", build_lamp, 1.0, None, (0, 1)),
             ("bench", build_bench, 1.0, None, (0, 1)), ("planter", build_planter, 1.0, None, (0, 1)),
             ("kiosk", build_kiosk, 1.0, None, (0, 1))]
    for asset, fn, cell, cols, lods in jobs:
        rec = {}
        for lod in lods:
            rec["lod%d" % lod] = export(asset, fn, lod, mats, cell if lod == 0 else None, cols if lod == 0 else None)
        report["assets"][asset] = rec
    with open(REPORT, "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)


if __name__ == "__main__":
    main()
