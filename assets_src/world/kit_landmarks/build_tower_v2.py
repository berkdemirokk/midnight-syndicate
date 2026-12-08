"""Galata-type round stone tower, original design (Blender 5.3, procedural, deterministic).

Run:  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_tower_v2.py

A 45 m banded limestone shaft in three stepped sections (radius 8.4 / 8.1 / 7.8 m, string courses at the set-backs),
every 1.5 m course a real bevelled ring. Small arched windows are set 0.5 m into the wall in four staggered storeys,
plus an arched door with steps. A stepped corbel table with corbel blocks carries an open gallery with a baluster
parapet around a 16-sided arcade drum of tall arched openings. Above: a stepped cornice, a conical lead cap with
lead-seam ribs, and a finial with a lit ball and spire. Height 67.2 m.

Frame: origin ground centre, Blender Z up (glTF Y up), metres; the door faces Blender -Y = Godot +Z.

Materials: M_Stone pale limestone, M_Dome lead cap, M_Glass lit windows and gallery openings, M_Lamp gallery
uplight ring and finial ball, M_Iron rail finial and spire.
"""
# ---- shared kit helpers (copied into each build script so every script stands alone) ----
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT_DIR = os.path.join(REPO, "game", "assets", "world", "kits", "landmarks")
sys.path.insert(0, os.path.join(REPO, "assets_src", "pipeline"))
import bake_vertex_ao as ao  # noqa: E402

TAU = math.tau


def arch_loop(w, h, steps, grow=0.0, drop=0.0):
    """Round-headed opening in (u, v): rectangle of height h with a semicircular head of radius w/2 + grow. CCW. The point
    count depends only on steps, so loops of different grow pair by index."""
    r = w / 2 + grow
    pts = [(-r, -drop), (r, -drop), (r, h)]
    for j in range(1, steps):
        a = math.pi * j / steps
        pts.append((r * math.cos(a), h + r * math.sin(a)))
    pts.append((-r, h))
    return pts


class Frame:
    """Vertical wall plane: origin (cx, cy) at height base, u along (tx, ty), offset along the outward normal (nx, ny)."""

    def __init__(self, cx, cy, tx, ty, nx, ny, base):
        self.cx, self.cy, self.tx, self.ty, self.nx, self.ny, self.base = cx, cy, tx, ty, nx, ny, base
        self.n3 = Vector((nx, ny, 0.0))

    def at(self, u, v, off):
        return Vector((self.cx + self.tx * u + self.nx * off, self.cy + self.ty * u + self.ny * off, self.base + v))

    @staticmethod
    def polar(cx, cy, ang, apothem, base):
        """Frame of a polygon side whose outward normal points along angle ang, at distance apothem from (cx, cy)."""
        c, s = math.cos(ang), math.sin(ang)
        return Frame(cx + apothem * c, cy + apothem * s, -s, c, c, s, base)


class Part:
    """One bmesh with per-face material indices, explicit UVs where given and planar UVs elsewhere. detail 0/1/2 = LOD."""

    def __init__(self, detail, uv_m=3.0):
        self.bm = bmesh.new()
        self.detail = detail
        self.uv_m = uv_m
        self.uv = {}

    def _new(self, verts, mat, hint, smooth, uvs):
        try:
            f = self.bm.faces.new(verts)
        except ValueError:
            return None
        f.material_index = mat
        f.smooth = smooth
        if hint is not None:
            f.normal_update()
            if f.normal.dot(Vector(hint)) < 0.0:
                f.normal_flip()
        if uvs:
            self.uv[f] = dict(zip(verts, uvs))
        return f

    def poly(self, pts, mat, hint=None, smooth=False, uvs=None):
        return self._new([self.bm.verts.new(tuple(p)) for p in pts], mat, hint, smooth, uvs)

    def box(self, x0, x1, y0, y1, z0, z1, mat, bottom=True):
        P = self.poly
        if bottom:
            P([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0)], mat, (0, 0, -1))
        P([(x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (x1, y0, z1)], mat, (0, 0, 1))
        P([(x0, y0, z0), (x0, y0, z1), (x1, y0, z1), (x1, y0, z0)], mat, (0, -1, 0))
        P([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], mat, (0, 1, 0))
        P([(x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1)], mat, (-1, 0, 0))
        P([(x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0)], mat, (1, 0, 0))

    def lbox(self, fr, u0, u1, v0, v1, o0, o1, mat, bottom=True):
        """Box in a wall frame: u along the wall, v up, offset o0..o1 out from the wall."""
        c = [fr.at(u0, v0, o0), fr.at(u1, v0, o0), fr.at(u1, v1, o0), fr.at(u0, v1, o0),
             fr.at(u0, v0, o1), fr.at(u1, v0, o1), fr.at(u1, v1, o1), fr.at(u0, v1, o1)]
        up = Vector((0.0, 0.0, 1.0))
        n3 = fr.n3
        t3 = (c[1] - c[0]).normalized()
        P = self.poly
        P([c[4], c[5], c[6], c[7]], mat, n3)
        P([c[0], c[3], c[2], c[1]], mat, -n3)
        P([c[3], c[7], c[6], c[2]], mat, up)
        if bottom:
            P([c[0], c[1], c[5], c[4]], mat, -up)
        P([c[0], c[4], c[7], c[3]], mat, -t3)
        P([c[1], c[2], c[6], c[5]], mat, t3)

    def lathe(self, prof, segs, mat, cx=0.0, cy=0.0, a0=0.0, flute=None, smooth=True, uv_ref=None, skip=None):
        """Surface of revolution of prof = [(r, z), ...] listed bottom to top along the OUTSIDE (outward is on the right of
        the walking direction). flute = (count, amp) modulates the radius. Rings are shared between neighbouring profile
        segments only where the turn is gentle (<32 deg), so steps stay crisp and curves stay smooth. skip(k, z_mid) -> True
        leaves a face out (a window zone built separately)."""
        n = len(prof)
        norms, cum = [], [0.0]
        for i in range(n - 1):
            dr, dz = prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1]
            ln = math.hypot(dr, dz) or 1.0
            norms.append((dz / ln, -dr / ln))
            cum.append(cum[-1] + ln)
        rref = uv_ref or max(1.0, max(p[0] for p in prof))
        cs = [(math.cos(a0 + TAU * k / segs), math.sin(a0 + TAU * k / segs)) for k in range(segs)]

        def ring(i):
            r, z = prof[i]
            if r < 1e-6:
                v = self.bm.verts.new((cx, cy, z))
                return [v] * segs
            out = []
            for k in range(segs):
                m = 1.0 + (flute[1] * math.cos(flute[0] * TAU * k / segs) if flute else 0.0)
                out.append(self.bm.verts.new((cx + r * m * cs[k][0], cy + r * m * cs[k][1], z)))
            return out

        lo = ring(0)
        for i in range(n - 1):
            hi = ring(i + 1)
            for k in range(segs):
                k1 = (k + 1) % segs
                if skip is not None and skip(k, (prof[i][1] + prof[i + 1][1]) * 0.5):
                    continue
                vs = [lo[k], lo[k1], hi[k1], hi[k]]
                uniq = [v for j, v in enumerate(vs) if v is not vs[(j + 1) % 4]]
                if len(uniq) < 3:
                    continue
                am = a0 + TAU * (k + 0.5) / segs
                hint = (norms[i][0] * math.cos(am), norms[i][0] * math.sin(am), norms[i][1])
                u0, u1 = k / segs * TAU * rref / self.uv_m, (k + 1) / segs * TAU * rref / self.uv_m
                v0, v1 = cum[i] / self.uv_m, cum[i + 1] / self.uv_m
                uvm = {vs[0]: (u0, v0), vs[1]: (u1, v0), vs[2]: (u1, v1), vs[3]: (u0, v1)}
                f = self._new(uniq, mat, hint, smooth, None)
                if f is not None:
                    self.uv[f] = {v: uvm[v] for v in uniq}
            if i + 1 < n - 1:
                gentle = norms[i][0] * norms[i + 1][0] + norms[i][1] * norms[i + 1][1] > 0.85
                lo = hi if gentle else ring(i + 1)

    def tube(self, pts, radii, sides, mat, uv_len=None):
        """Round tube along a polyline; radii is a number or one radius per point. Smooth shaded, open ends."""
        rr = radii if isinstance(radii, (list, tuple)) else [radii] * len(pts)
        rings, cum = [], [0.0]
        for i, p in enumerate(pts):
            a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
            t = (b - a).normalized()
            ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.95 else Vector((0.0, 1.0, 0.0))
            s = t.cross(ref).normalized()
            nn = s.cross(t)
            rings.append([p + (s * math.cos(TAU * k / sides) + nn * math.sin(TAU * k / sides)) * rr[i]
                          for k in range(sides)])
            if i:
                cum.append(cum[-1] + (p - pts[i - 1]).length)
        vr = [[self.bm.verts.new(tuple(q)) for q in ring] for ring in rings]
        um = uv_len or self.uv_m
        for i in range(len(pts) - 1):
            for k in range(sides):
                k1 = (k + 1) % sides
                vs = [vr[i][k], vr[i][k1], vr[i + 1][k1], vr[i + 1][k]]
                mid = (rings[i][k] + rings[i][k1] + rings[i + 1][k] + rings[i + 1][k1]) * 0.25
                f = self._new(vs, mat, mid - pts[i], True, None)
                if f is not None:
                    u0, u1 = cum[i] / um, cum[i + 1] / um
                    self.uv[f] = {vs[0]: (u0, k / sides), vs[1]: (u0, (k + 1) / sides),
                                  vs[2]: (u1, (k + 1) / sides), vs[3]: (u1, k / sides)}

    def loft(self, rings, mat, smooth=False, cap_top=False, cap_bottom=False):
        """Skin between rings (lists of points, same count), consecutive rings along the loft direction. Rings are
        reordered to run counter-clockwise seen from the direction of travel, which makes the skin face outward."""
        direction = rings[-1][0] - rings[0][0]
        centre = sum(rings[0], Vector((0.0, 0.0, 0.0))) / len(rings[0])
        direction = sum(rings[-1], Vector((0.0, 0.0, 0.0))) / len(rings[-1]) - centre
        area = Vector((0.0, 0.0, 0.0))
        r0 = rings[0]
        for i in range(len(r0)):
            area += (r0[i] - centre).cross(r0[(i + 1) % len(r0)] - centre)
        rings = [list(r) if area.dot(direction) >= 0.0 else list(reversed(r)) for r in rings]
        n = len(rings[0])
        for i in range(len(rings) - 1):
            a, b = rings[i], rings[i + 1]
            for k in range(n):
                k1 = (k + 1) % n
                self.poly([a[k], a[k1], b[k1], b[k]], mat, None, smooth)
        for ring, sgn in ((rings[-1], 1.0), (rings[0], -1.0)):
            if (sgn > 0 and cap_top) or (sgn < 0 and cap_bottom):
                self.cap(ring, mat, direction * sgn)

    def cap(self, ring, mat, hint):
        tri = tessellate_polygon([list(ring)])
        for t in tri:
            self.poly([ring[t[0]], ring[t[1]], ring[t[2]]], mat, hint)

    def facade(self, fr, u0, u1, v0, v1, wins, mat, gmat):
        """A wall rectangle (u0..u1, v0..v1) in frame fr with set-in arched windows. wins = list of
        (cu, bv, w, h, prof); prof = [(grow, off, face), ...] runs from the glass outward to the wall, face says which way
        the strip looks ('c' toward the opening, 'o' away from it, 'n' out of the wall). prof[0] off is the glass depth;
        the wall hole is the last grow. Detail 2 skips the holes and lays flat glass on the wall."""
        steps = (8, 4, 3)[self.detail]
        n3 = fr.n3
        if self.detail >= 2:
            self.poly([fr.at(u0, v0, 0), fr.at(u1, v0, 0), fr.at(u1, v1, 0), fr.at(u0, v1, 0)], mat, n3)
            for cu, bv, w, h, prof in wins:
                lp = arch_loop(w, h, steps)
                self.poly([fr.at(cu + u, bv + v, 0.05) for u, v in lp], gmat, n3)
            return
        outer = [Vector((u0, v0, 0)), Vector((u1, v0, 0)), Vector((u1, v1, 0)), Vector((u0, v1, 0))]
        holes = []
        for cu, bv, w, h, prof in wins:
            g = prof[-1][0]
            holes.append([Vector((cu + u, bv + v, 0)) for u, v in arch_loop(w, h, steps, g, g)])
        flat = outer + [p for hl in holes for p in hl]
        for t in tessellate_polygon([outer] + holes):
            self.poly([fr.at(flat[i].x, flat[i].y, 0) for i in t], mat, n3)
        for cu, bv, w, h, prof in wins:
            cen = fr.at(cu, bv + h * 0.5, 0)
            for i in range(len(prof) - 1):
                g0, o0, _ = prof[i]
                g1, o1, face = prof[i + 1]
                l0 = arch_loop(w, h, steps, g0, g0)
                l1 = arch_loop(w, h, steps, g1, g1)
                m = len(l0)
                for j in range(m):
                    j1 = (j + 1) % m
                    q = [fr.at(cu + l0[j][0], bv + l0[j][1], o0), fr.at(cu + l0[j1][0], bv + l0[j1][1], o0),
                         fr.at(cu + l1[j1][0], bv + l1[j1][1], o1), fr.at(cu + l1[j][0], bv + l1[j][1], o1)]
                    mid = (q[0] + q[1] + q[2] + q[3]) * 0.25
                    toward = Vector((cen.x, cen.y, cen.z)) - mid
                    toward = toward - n3 * toward.dot(n3)
                    hint = n3 if face == "n" else (toward if face == "c" else -toward)
                    self.poly(q, mat, hint)
            g0, o0, _ = prof[0]
            self.poly([fr.at(cu + u, bv + v, o0) for u, v in arch_loop(w, h, steps, g0, g0)], gmat, n3)

    def finish(self, name):
        """Planar UVs for the faces that have none, then a mesh. Returns (mesh, triangle count)."""
        bm = self.bm
        bm.normal_update()
        layer = bm.loops.layers.uv.new("UVMap")
        s = self.uv_m
        for f in bm.faces:
            m = self.uv.get(f)
            nrm = f.normal
            ax, ay, az = abs(nrm.x), abs(nrm.y), abs(nrm.z)
            for lp in f.loops:
                if m is not None and lp.vert in m:
                    lp[layer].uv = m[lp.vert]
                    continue
                p = lp.vert.co
                if az >= ax and az >= ay:
                    lp[layer].uv = (p.x / s, p.y / s)
                elif ax >= ay:
                    lp[layer].uv = (p.y / s, p.z / s)
                else:
                    lp[layer].uv = (p.x / s, p.z / s)
        tris = sum(len(f.verts) - 2 for f in bm.faces)
        per = {}
        for f in bm.faces:
            per[f.material_index] = per.get(f.material_index, 0) + len(f.verts) - 2
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        return mesh, tris, per


def make_mat(name, col, rough=0.8, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    m.diffuse_color = col
    return m


def tint_corners(obj, mat_idx, fn):
    """Multiply the baked AO colour of faces in mat_idx by fn(face centre) -> (r, g, b). Gives the stone a per-block
    variation (courses, weathering) on top of the ambient occlusion."""
    me = obj.data
    ca = me.color_attributes["Col"]
    buf = [0.0] * (len(me.loops) * 4)
    ca.data.foreach_get("color", buf)
    for p in me.polygons:
        if p.material_index not in mat_idx:
            continue
        t = fn(p.center)  # per face: every lathe face is one block of the ashlar, so neighbours differ
        for li in p.loop_indices:
            for c in range(3):
                buf[li * 4 + c] *= t[c]
    ca.data.foreach_set("color", buf)
    me.update()


def hash01(*ints):
    h = 2166136261
    for i in ints:
        h = ((h ^ (int(i) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    return h / 4294967295.0


def run(prefix, make_part, mats, mat_names, ao_cells, budgets, tint, extra, uv_m, script_name):
    """Build the three LODs, bake AO, export GLBs, write the report. Returns the report dict."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bl = [make_mat(*m) for m in mats]
    os.makedirs(OUT_DIR, exist_ok=True)
    report = {"generator": "assets_src/world/kit_landmarks/" + script_name, "name": prefix,
              "frame": "origin ground centre, glTF Y up, metres", "budgets": dict(zip("012", budgets)),
              "materials": {m[0]: [round(c, 3) for c in m[1][:3]] for m in mats}, "lods": {}}
    ok = True
    for detail in (0, 1, 2):
        part = make_part(detail)
        mesh, tris, per = part.finish("%s_lod%d" % (prefix, detail))
        for m in bl:
            mesh.materials.append(m)
        obj = bpy.data.objects.new("%s_lod%d" % (prefix, detail), mesh)
        bpy.context.scene.collection.objects.link(obj)
        path = os.path.join(OUT_DIR, "%s_lod%d.glb" % (prefix, detail))
        stats = ao.bake_ao([obj], cell_m=ao_cells[detail])
        if tint:
            tint_corners(obj, tint[0], tint[1])
        ao.export_glb_ao(path, [obj])
        mesh.calc_loop_triangles()
        after = len(mesh.loop_triangles)
        if detail == 0:
            bb = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
            mn = Vector((min(b.x for b in bb), min(b.y for b in bb), min(b.z for b in bb)))
            mx = Vector((max(b.x for b in bb), max(b.y for b in bb), max(b.z for b in bb)))
            report["bounds_blender_xyz"] = {"min": [round(c, 2) for c in mn], "max": [round(c, 2) for c in mx]}
            report["size_godot_xyz_m"] = {"x": round(mx.x - mn.x, 2), "y_up": round(mx.z - mn.z, 2),
                                          "z": round(mx.y - mn.y, 2)}
        within = after <= budgets[detail]
        ok = ok and within
        report["lods"][str(detail)] = {
            "tris": tris, "tris_after_ao": after, "budget": budgets[detail], "within_budget": within,
            "ao": stats, "materials_used": sorted(mat_names[i] for i in per),
            "tris_per_material": {mat_names[i]: c for i, c in sorted(per.items())},
            "file": os.path.relpath(path, REPO).replace("\\", "/")}
        print("[%s] lod%d tris=%d after_ao=%d budget=%d %s" % (prefix, detail, tris, after, budgets[detail],
                                                               "OK" if within else "OVER BUDGET"))
        bpy.data.objects.remove(obj)
        bpy.data.meshes.remove(mesh)
    report.update(extra)
    with open(os.path.join(OUT_DIR, prefix + "_report.json"), "w", encoding="utf-8") as fh:
        json.dump(report, fh, indent=2)
    if not ok:
        print("[%s] WARNING: over budget" % prefix)
    return report
# ---- end shared helpers ----


STONE, DOME, GLASS, LAMP, IRON = range(5)
MAT_NAMES = ["M_Stone", "M_Dome", "M_Glass", "M_Lamp", "M_Iron"]
MATS = [("M_Stone", (0.84, 0.80, 0.71, 1.0), 0.88, 0.0), ("M_Dome", (0.38, 0.44, 0.45, 1.0), 0.5, 0.35),
        ("M_Glass", (0.10, 0.14, 0.20, 1.0), 0.15, 0.0), ("M_Lamp", (1.0, 0.85, 0.55, 1.0), 0.3, 0.0),
        ("M_Iron", (0.10, 0.10, 0.11, 1.0), 0.6, 0.4)]

SECTIONS = [(0.0, 15.0, 8.4), (15.0, 30.0, 8.1), (30.0, 45.0, 7.8)]
ZONES = [(6.0, 10.5, "A"), (18.0, 22.5, "B"), (24.0, 28.5, "A"), (36.0, 40.5, "B")]
Z_GALLERY = 47.5
ARC_R = 7.0
Z_ARC = (47.5, 54.5)


def tprof(depth, d):
    if d == 0:
        return [(0.0, -depth, "-"), (0.0, 0.14, "c"), (0.2, 0.14, "n"), (0.2, 0.0, "o")]
    return [(0.0, -depth, "-"), (0.0, 0.0, "c")]


def radius_at(z):
    for za, zb, r in SECTIONS:
        if za <= z <= zb:
            return r
    return SECTIONS[-1][2]


def shaft_profile(d):
    pts = []
    for za, zb, R in SECTIONS:
        if d == 2:
            pts += [(R, za), (R, zb)]
            continue
        ch = 1.5 if d == 0 else 3.0
        z = za
        while z < zb - 1e-6:
            gr = 0.08 if d == 0 else 0.1
            pts += [(R - gr, z), (R, z + (0.14 if d == 0 else 0.2)), (R, z + ch)]
            z += ch
    return pts


def build_shaft(p):
    d = p.detail
    n = (32, 20, 12)[d]
    a0 = -math.pi / n
    zones = ZONES if d < 2 else ZONES[:2]
    q = n // 4

    step = n // 8 if n % 8 == 0 else q
    cnt = n // step

    def ks_for(kind):
        return {j * step for j in range(cnt)} if kind == "A" else {(j * step + max(step // 2, 1)) % n for j in range(cnt)}

    zone_k = [(za, zb, ks_for(kd)) for za, zb, kd in zones]

    def skip(k, zm):
        if zm < 4.5 and k == 3 * q:
            return True
        return any(za < zm < zb and k in ks for za, zb, ks in zone_k)

    prof = shaft_profile(d)
    p.lathe(prof, n, STONE, a0=a0, skip=skip)
    # window zones and the door, as flat walls with set-in arches
    jobs = [(za, zb, k) for za, zb, ks in zone_k for k in sorted(ks)] + [(0.0, 4.5, 3 * q)]
    for za, zb, k in jobs:
        door = za == 0.0
        R = radius_at(za + 0.01)
        ap = R * math.cos(math.pi / n)
        wid = 2 * R * math.sin(math.pi / n)
        fr = Frame.polar(0, 0, TAU * k / n, ap, za)
        if door:
            wins = [(0.0, 1.3, 2.2, 2.6, tprof(1.0, d) if d == 0 else tprof(0.6, d))]
        else:
            wins = [(0.0, 0.7, 1.0, 2.5, tprof(0.5, d))]
        p.facade(fr, -wid / 2, wid / 2, 0.0, zb - za, wins, STONE, GLASS)
    # string courses at the set-backs
    for (za, zb, R), nxt in zip(SECTIONS[:-1], SECTIONS[1:]):
        p.lathe([(R, zb - 0.5), (R + 0.32, zb - 0.2), (R + 0.32, zb + 0.2), (nxt[2] + 0.02, zb + 0.55)], n if d else 24,
                STONE, a0=a0, smooth=False)
    # plinth and door steps
    p.lathe([(8.95, 0.0), (8.95, 0.9), (8.55, 1.2)], n, STONE, a0=a0, smooth=False)
    for i in range(3):
        p.box(-1.9 - (2 - i) * 0.3, 1.9 + (2 - i) * 0.3, -9.0 - (3 - i) * 0.45 - 0.2, -8.5, 0.0, 0.3 * (i + 1) * 0.9,
              STONE, bottom=False)


def build_gallery(p):
    d = p.detail
    n = (40, 24, 12)[d]
    # corbel table: stepped flare to the gallery floor
    p.lathe([(7.85, 44.2), (8.5, 44.5), (8.5, 45.0), (9.1, 45.0), (9.1, 45.6), (9.7, 45.6), (9.7, 46.3), (9.95, 46.3),
             (9.95, Z_GALLERY), (ARC_R + 0.3, Z_GALLERY)], n, STONE, a0=-math.pi / n, smooth=False)
    if d == 0:
        for k in range(32):
            fr = Frame.polar(0, 0, TAU * k / 32, 7.9, 44.3)
            p.lbox(fr, -0.3, 0.3, 0.0, 2.0, 0.0, 1.0, STONE, bottom=False)
        # lit ring under the gallery
        p.lathe([(9.97, 46.4), (9.97, 46.62)], 40, LAMP)
        for k in range(48):
            a = TAU * k / 48
            x, y = 9.62 * math.cos(a), 9.62 * math.sin(a)
            p.box(x - 0.09, x + 0.09, y - 0.09, y + 0.09, Z_GALLERY, Z_GALLERY + 1.0, STONE, bottom=False)
        p.lathe([(9.95, Z_GALLERY + 1.0), (9.95, Z_GALLERY + 1.22), (9.3, Z_GALLERY + 1.22)], 48, STONE, smooth=False,
                a0=-math.pi / 48)
        p.lathe([(9.95, Z_GALLERY), (9.95, Z_GALLERY + 0.28), (9.4, Z_GALLERY + 0.28)], 48, STONE, smooth=False,
                a0=-math.pi / 48)
    else:
        p.lathe([(9.95, Z_GALLERY), (9.95, Z_GALLERY + 1.25), (9.55, Z_GALLERY + 1.25)], n, STONE, smooth=False,
                a0=-math.pi / n)
    # arcade drum with tall arched openings
    na = (16, 12, 8)[d]
    wid = 2 * ARC_R * math.sin(math.pi / na)
    ap = ARC_R * math.cos(math.pi / na)
    h = Z_ARC[1] - Z_ARC[0]
    for k in range(na):
        fr = Frame.polar(0, 0, TAU * k / na, ap, Z_ARC[0])
        if d == 0:
            wins = [(0.0, 1.2, 1.6, 3.6, [(0.0, -1.1, "-"), (0.0, 0.3, "c"), (0.2, 0.3, "n"), (0.2, 0.15, "o"),
                                          (0.42, 0.15, "n"), (0.42, 0.0, "o")])]
        elif d == 1:
            wins = [(0.0, 1.2, 1.6, 3.6, tprof(0.9, 1))]
        else:
            wins = [(0.0, 1.2, 1.8, 3.4, None)]
        p.facade(fr, -wid / 2, wid / 2, 0.0, h, wins, STONE, GLASS)
        if d == 0:
            # pilaster strips on the drum corners and a base course
            p.lbox(fr, -wid / 2 - 0.1, -wid / 2 + 0.3, 0.0, h, 0.0, 0.3, STONE)
            p.lbox(fr, -wid / 2, wid / 2, 0.0, 0.5, 0.0, 0.2, STONE)
    # cornice above the arcade
    zc = Z_ARC[1]
    p.lathe([(ARC_R + 0.3, zc - 0.2), (ARC_R + 0.7, zc), (ARC_R + 0.7, zc + 0.4), (ARC_R + 1.2, zc + 0.4),
             (ARC_R + 1.2, zc + 0.8), (ARC_R + 1.5, zc + 0.8), (ARC_R + 1.5, zc + 1.5)], na if d else 16, STONE,
            a0=-math.pi / na if d else -math.pi / 16, smooth=False)
    return zc + 1.5


CONE = [(8.5, 0.0), (8.45, 0.4), (7.3, 1.8), (5.2, 4.6), (3.0, 7.0), (1.2, 8.4), (0.5, 8.8), (0.0, 9.0)]  # (r, dz)


def cone_r(dz):
    for (r0, z0), (r1, z1) in zip(CONE, CONE[1:]):
        if z0 <= dz <= z1:
            return r0 + (r1 - r0) * (dz - z0) / max(z1 - z0, 1e-6)
    return 0.0


def build_cap(p, z0):
    d = p.detail
    segs = (48, 24, 12)[d]
    # eave: a projecting moulded ring the lead cone sits on, dentils under it on LOD0
    p.lathe([(8.2, z0 - 0.5), (8.75, z0 - 0.35), (8.75, z0 - 0.05), (8.95, z0 - 0.05), (8.95, z0 + 0.15), (8.5, z0 + 0.15)],
            segs, STONE, a0=-math.pi / segs, smooth=False)
    if d == 0:
        for k in range(48):
            fr = Frame.polar(0, 0, TAU * (k + 0.5) / 48, 8.2, z0 - 0.95)
            p.lbox(fr, -0.16, 0.16, 0.0, 0.45, 0.0, 0.42, STONE, bottom=True)
    cone = [(r, z0 + dz) for r, dz in CONE]
    fl = (24, 0.012) if d == 0 else None
    p.lathe(cone, segs, DOME, flute=fl)
    if d < 2:
        # standing-seam ribs down the lead cone: a top strip and two side walls, 12 (LOD1 8)
        nr = 12 if d == 0 else 8
        for k in range(nr):
            a = TAU * (k + 0.5) / nr
            for (r0, dz0), (r1, dz1) in zip(CONE[1:-2], CONE[2:-1]):
                q, b = [], []
                for r, dz in ((r0, dz0), (r1, dz1)):
                    q.append([((r + 0.14) * math.cos(a + da / max(r, 0.5)), (r + 0.14) * math.sin(a + da / max(r, 0.5)), z0 + dz + 0.06)
                              for da in (-0.09, 0.09)])
                    b.append([((r - 0.02) * math.cos(a + da / max(r, 0.5)), (r - 0.02) * math.sin(a + da / max(r, 0.5)), z0 + dz)
                              for da in (-0.09, 0.09)])
                p.poly([q[0][0], q[0][1], q[1][1], q[1][0]], DOME, (math.cos(a), math.sin(a), 0.6))
                for e, sgn in ((0, -1), (1, 1)):
                    p.poly([b[0][e], q[0][e], q[1][e], b[1][e]], DOME, (-math.sin(a) * sgn, math.cos(a) * sgn, 0.0))
        # four lucarnes (small gabled dormers with a lit pane) on the lower cone, between the ribs
        for k in range(4):
            ang = TAU * k / 4 + TAU / 8
            dz = 1.9
            fr = Frame.polar(0, 0, ang, cone_r(dz) - 0.2, z0 + dz)
            p.lbox(fr, -0.75, 0.75, 0.0, 1.5, -1.6, 0.7, STONE)
            p.lbox(fr, -0.42, 0.42, 0.22, 1.25, 0.7, 0.74, GLASS, bottom=False)
            p.lbox(fr, -0.85, 0.85, 1.5, 1.62, -1.6, 0.85, STONE, bottom=False)
            A = fr.at
            for sgn in (-1, 1):
                p.poly([A(sgn * 0.9, 1.62, 0.9), A(0.0, 2.35, 0.9), A(0.0, 2.35, -1.8), A(sgn * 0.9, 1.62, -1.8)], DOME,
                       (fr.tx * sgn, fr.ty * sgn, 1.2))
            p.poly([A(-0.85, 1.62, 0.86), A(0.85, 1.62, 0.86), A(0.0, 2.3, 0.86)], STONE, tuple(fr.n3))
    zt = z0 + 9.0
    p.lathe([(0.32, zt - 0.4), (0.32, zt + 0.4)], 8 if d else 12, IRON)
    p.lathe([(0.0, zt + 0.2), (0.55, zt + 0.7), (0.0, zt + 1.2)], 12 if d else 16, LAMP)
    p.lathe([(0.1, zt + 1.1), (0.1, zt + 2.2)], 5, IRON)
    return zt + 2.2


def make_part(detail):
    p = Part(detail, 3.0)
    build_shaft(p)
    zc = build_gallery(p)
    build_cap(p, zc)
    return p


def stone_tint(co):
    """Ashlar: one tone per block (face) from three stone families (buff, grey, warm), half-course rows, weathering
    darker toward the foot and a sooty band under the gallery corbels."""
    ang = math.atan2(co.y, co.x) + math.pi
    row = int(math.floor(co.z / 0.75))
    col = int(math.floor(ang / TAU * 32 + 0.5 * (row % 2)))
    c = hash01(row, col)
    fam = hash01(col, row, 7)
    t = 0.64 + 0.36 * c
    if fam < 0.3:
        tone = (t * 0.88, t * 0.9, t * 0.92)       # grey
    elif fam < 0.55:
        tone = (t * 1.05, t * 0.9, t * 0.74)       # warm
    else:
        tone = (t, t * 0.97, t * 0.91)             # buff
    w = 0.82 + 0.18 * min(1.0, max(0.0, co.z / 12.0))
    if 40.5 < co.z < 44.5:
        w *= 0.86
    return (tone[0] * w, tone[1] * w, tone[2] * w)


def main():
    run("landmark_tower_v2", make_part, MATS, MAT_NAMES, {0: 5.0, 1: None, 2: None}, (20000, 8000, 2500),
        ([STONE], stone_tint), {
            "design": "Galata-type round stone tower, original: banded shaft, set-in arched windows, open gallery with "
                      "baluster parapet, arcade drum, lead cone and finial",
            "heights_m": {"shaft": 45.0, "gallery_floor": Z_GALLERY, "arcade_top": Z_ARC[1], "total": 67.2},
            "night": "M_Glass = shaft windows, door, arcade openings; M_Lamp = gallery uplight ring, finial ball",
            "notes": "door faces Godot +Z; window reveals 0.5-1.1 m deep"}, 3.0, "build_tower_v2.py")


if __name__ == "__main__":
    main()
