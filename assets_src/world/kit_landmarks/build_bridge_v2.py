"""Suspension bridge, original design (Blender 5.3, procedural, deterministic).

Run:  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --factory-startup --python build_bridge_v2.py

Two H-shaped steel towers 162 m to the leg tops (165 m with the saddle housings), main span 1070 m between them, two
230 m side spans to the anchorage blocks. Each tower leg is a lofted, tapering, leaning section with a vertical channel
on both faces (lit by a M_Lamp strip), joined by three chamfered box cross beams and X-bracing. Main cables are real
catenary tubes (cosh solved so the crest is 94.5 m above mid-span), side-span cables are shallow parabolas, vertical
hangers every 12 m. The deck is a 34 m wide trapezoid box girder with an edge fascia, a lit edge strip, kerbs, a median
and railings (posts, mid and top rails, lamps). Concrete pier caps, two side-span piers and anchorage blocks.

Frame: origin at mid-span, deck centre line on the X axis, sea level Z = 0 (glTF Y up), metres. Deck top at Z = 64.
Bridge axis along X (race direction), so Godot X.

Materials: M_Steel towers and girder, M_Cable cables and hangers, M_Asphalt roadway, M_Concrete piers and anchorages,
M_Lamp tower strips, beacons, cable lights, deck lamps and the fascia strip.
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
    """Multiply the baked AO colour of faces in mat_idx by fn(position) -> (r, g, b). Gives the stone / steel a per-vertex
    variation (courses, weathering) on top of the ambient occlusion."""
    me = obj.data
    ca = me.color_attributes["Col"]
    buf = [0.0] * (len(me.loops) * 4)
    ca.data.foreach_get("color", buf)
    for p in me.polygons:
        if p.material_index not in mat_idx:
            continue
        for li in p.loop_indices:
            t = fn(me.vertices[me.loops[li].vertex_index].co)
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


STEEL, CABLE, ASPHALT, CONCRETE, LAMP = range(5)
MAT_NAMES = ["M_Steel", "M_Cable", "M_Asphalt", "M_Concrete", "M_Lamp"]
MATS = [("M_Steel", (0.58, 0.60, 0.63, 1.0), 0.5, 0.55), ("M_Cable", (0.33, 0.35, 0.38, 1.0), 0.55, 0.5),
        ("M_Asphalt", (0.09, 0.09, 0.10, 1.0), 0.9, 0.0), ("M_Concrete", (0.62, 0.60, 0.57, 1.0), 0.9, 0.0),
        ("M_Lamp", (1.0, 0.85, 0.55, 1.0), 0.3, 0.0)]

XT = 535.0            # tower axes at +-XT: main span 1070 m
XA = 765.0            # deck ends / anchorage faces
ZD = 64.0             # deck top
Z_LEG = 162.0         # leg top
Z_SADDLE = 165.0
Z_CRATE = 164.5       # cable crest over the saddle
Z_MID = 70.0          # cable low point at mid-span
YC = 18.2             # cable plane |y| at the tower top
ZS = [-3.0, 0.0, 12.0, 30.0, 50.0, 64.0, 80.0, 100.0, 120.0, 140.0, 155.0, 162.0]
BEAMS = [(100.0, 7.0), (132.0, 6.0), (157.5, 7.0)]


def leg_dims(z):
    f = max(0.0, 1.0 - z / Z_LEG)
    return YC + 3.4 * f, 3.4 + 2.0 * f, 6.2 + 3.2 * f      # centre |y|, width y, depth x


def leg_ring(xt, side, z):
    yc, dy, dx = leg_dims(z)
    a, b = dx / 2, dy / 2
    c = min(a, b) * 0.22
    n = dy * 0.22
    dep = min(0.6, a * 0.12)
    loc = [(a - c, -b), (a, -b + c), (a, -n), (a - dep, -n), (a - dep, n), (a, n), (a, b - c), (a - c, b),
           (-a + c, b), (-a, b - c), (-a, n), (-a + dep, n), (-a + dep, -n), (-a, -n), (-a, -b + c), (-a + c, -b)]
    return [Vector((xt + x, side * yc + y, z)) for x, y in loc]


def catenary_a(span_half, rise):
    lo, hi = 10.0, 1.0e6
    for _ in range(200):
        a = (lo * hi) ** 0.5
        if a * (math.cosh(span_half / a) - 1.0) > rise:
            lo = a
        else:
            hi = a
    return (lo * hi) ** 0.5


def build_towers(p):
    d = p.detail
    zs = ZS if d == 0 else ([-3.0, 0.0, 30.0, 64.0, 100.0, 140.0, 162.0] if d == 1 else [0.0, 64.0, 162.0])
    for xt in (-XT, XT):
        for side in (-1, 1):
            p.loft([leg_ring(xt, side, z) for z in zs], STEEL, cap_top=True)
            yc, dy, dx = leg_dims(Z_LEG)
            # saddle housing and beacon
            p.box(xt - dx * 0.5 * 0.95, xt + dx * 0.5 * 0.95, side * yc - dy * 0.6, side * yc + dy * 0.6, Z_LEG, Z_SADDLE, STEEL,
                  bottom=False)
            p.lathe([(0.0, Z_SADDLE), (0.9, Z_SADDLE + 0.9), (0.0, Z_SADDLE + 2.4)], 8, LAMP, xt, side * yc)
            # lit channel strips in the faces of the legs
            if d < 2:
                for sx in (-1, 1):
                    rings = []
                    for z in [z for z in zs if z >= 4.0]:
                        yc2, dy2, dx2 = leg_dims(z)
                        a = dx2 / 2
                        dep = min(0.6, a * 0.12)
                        xi = sx * (a - dep)
                        xo = sx * (a - dep + 0.14)
                        w = dy2 * 0.22 * 0.6
                        rings.append([Vector((xt + xi, side * yc2 - w, z)), Vector((xt + xo, side * yc2 - w, z)),
                                      Vector((xt + xo, side * yc2 + w, z)), Vector((xt + xi, side * yc2 + w, z))])
                    p.loft(rings, LAMP)
        # cross beams, lamp strips under them, and X-bracing
        prev = None
        for zb, hb in BEAMS:
            yc, dy, dx = leg_dims(zb)
            yi = yc - dy / 2 + 0.8
            bx, ch = dx / 2 * 0.85, 0.9
            sec = [(-bx + ch, -hb / 2), (bx - ch, -hb / 2), (bx, -hb / 2 + ch), (bx, hb / 2 - ch), (bx - ch, hb / 2),
                   (-bx + ch, hb / 2), (-bx, hb / 2 - ch), (-bx, -hb / 2 + ch)]
            ys = (-yi, 0.0, yi) if d == 0 else (-yi, yi)
            p.loft([[Vector((xt + x, y, zb + z)) for x, z in sec] for y in ys], STEEL)
            if d < 2:
                p.box(xt - bx * 0.7, xt + bx * 0.7, -yi + 1.5, yi - 1.5, zb - hb / 2 - 0.3, zb - hb / 2, LAMP)
            if prev is not None and d < 2:
                (pz, ph), (cz, ch2) = prev, (zb, hb)
                yp = leg_dims(pz + ph / 2)
                yq = leg_dims(cz - ch2 / 2)
                y0, y1 = yp[0] - yp[1] / 2 + 0.3, yq[0] - yq[1] / 2 + 0.3
                for sgn in (1, -1):
                    p.tube([Vector((xt, -sgn * y0, pz + ph / 2 - 0.2)), Vector((xt, sgn * y1, cz - ch2 / 2 + 0.2))], 0.7, 4, STEEL)
            prev = (zb, hb)
        # pier cap
        yc0, dy0, dx0 = leg_dims(0.0)
        p.box(xt - dx0 / 2 - 2.5, xt + dx0 / 2 + 2.5, -(yc0 + dy0 / 2 + 2.5), yc0 + dy0 / 2 + 2.5, -4.0, 3.0, CONCRETE, bottom=False)


def build_cables(p):
    d = p.detail
    a = catenary_a(XT, Z_CRATE - Z_MID)
    nm = (72, 36, 24)[d]
    ns = (16, 8, 6)[d]
    sides = (8, 6, 4)[d]
    hstep = (12.0, 36.0, None)[d]

    def zmain(x):
        return Z_MID + a * (math.cosh(x / a) - 1.0)

    def zside(x):                       # x in 0..XA-XT measured from the tower, towards the anchorage
        t = (x - XT) / (XA - XT)
        return Z_CRATE + (74.0 - Z_CRATE) * t - 5.0 * 4 * t * (1 - t)

    for sy in (-1, 1):
        y = sy * YC
        pts = []
        for i in range(ns, 0, -1):
            x = XT + (XA - XT) * i / ns
            pts.append(Vector((-x, y, zside(x))))
        for i in range(nm + 1):
            x = -XT + 2 * XT * i / nm
            pts.append(Vector((x, y, zmain(x))))
        for i in range(1, ns + 1):
            x = XT + (XA - XT) * i / ns
            pts.append(Vector((x, y, zside(x))))
        p.tube(pts, 1.0 if d < 2 else 1.2, sides, CABLE, uv_len=8.0)
        # hangers and cable lights
        if hstep:
            idx = 0
            x = -XA + hstep
            while x < XA - hstep * 0.5:
                if abs(abs(x) - XT) > 6.0:
                    zc = zmain(x) if abs(x) < XT else zside(abs(x))
                    if zc > ZD + 3.0:
                        top = Vector((x, y, zc - 0.5))
                        p.tube([top, Vector((x, y, ZD - 0.4))], 0.2, 4, CABLE)
                        if d == 0 and idx % 2 == 0:
                            p.box(x - 0.35, x + 0.35, y - 0.35, y + 0.35, zc + 0.9, zc + 1.6, LAMP, bottom=False)
                        idx += 1
                x += hstep


def build_deck(p):
    d = p.detail
    n = 19 if d < 2 else 4
    xs = [-XA + 2 * XA * i / (n - 1) for i in range(n)]
    ring = [(-9.0, -3.6), (9.0, -3.6), (16.4, -1.5), (17.0, -1.5), (17.0, 0.0), (-17.0, 0.0), (-17.0, -1.5), (-16.4, -1.5)]
    p.loft([[Vector((x, y, ZD + z)) for y, z in ring] for x in xs], STEEL)
    z0 = ZD
    # roadway, median, kerbs
    for i in range(n - 1):
        p.poly([(xs[i], -14.8, z0 + 0.03), (xs[i + 1], -14.8, z0 + 0.03), (xs[i + 1], 14.8, z0 + 0.03), (xs[i], 14.8, z0 + 0.03)],
               ASPHALT, (0, 0, 1))
    if d < 2:
        p.box(-XA, XA, -0.5, 0.5, z0, z0 + 0.45, CONCRETE, bottom=False)
        for sy in (-1, 1):
            y0, y1 = sorted((sy * 14.8, sy * 16.0))
            p.box(-XA, XA, y0, y1, z0, z0 + 0.5, CONCRETE, bottom=False)
            # maintenance ledge where the hangers land, lit edge strip, top and mid rail
            y0, y1 = sorted((sy * 17.0, sy * 18.6))
            p.box(-XA, XA, y0, y1, z0 - 1.1, z0 - 0.6, STEEL)
            y0, y1 = sorted((sy * 17.0, sy * 17.1))
            p.box(-XA, XA, y0, y1, z0 - 1.25, z0 - 1.0, LAMP, bottom=False)
            yr = sy * 16.6
            p.box(-XA, XA, yr - 0.07, yr + 0.07, z0 + 1.35, z0 + 1.5, STEEL)
            p.box(-XA, XA, yr - 0.05, yr + 0.05, z0 + 0.85, z0 + 0.95, STEEL)
            if d == 0:
                x = -XA + 2.0
                k = 0
                while x < XA:
                    p.box(x - 0.06, x + 0.06, yr - 0.06, yr + 0.06, z0, z0 + 1.35, STEEL, bottom=False)
                    if k % 6 == 0:
                        p.box(x - 0.2, x + 0.2, yr - 0.2, yr + 0.2, z0 + 1.5, z0 + 1.9, LAMP, bottom=False)
                    x += 4.0
                    k += 1
    # side-span piers and anchorage blocks
    for sx in (-1, 1):
        p.box(sx * 650.0 - 5.0, sx * 650.0 + 5.0, -7.0, 7.0, -3.0, ZD - 3.6, CONCRETE, bottom=False)
        x0, x1 = sorted((sx * XA, sx * (XA + 30.0)))
        p.box(x0, x1, -26.0, 26.0, -3.0, 80.0, CONCRETE, bottom=False)


def make_part(detail):
    p = Part(detail, 8.0)
    build_deck(p)
    build_towers(p)
    build_cables(p)
    return p


def tint(co):
    t = 0.9 + 0.1 * hash01(int(math.floor(co.x / 70.0)), int(math.floor(co.z / 14.0)))
    return (t, t, t * 1.02)


def main():
    run("landmark_bridge_v2", make_part, MATS, MAT_NAMES, {0: None, 1: None, 2: None}, (30000, 12000, 3000),
        ([STEEL, CONCRETE], tint), {
            "design": "Original suspension bridge: H towers, catenary main cables, vertical hangers, box girder deck",
            "dims_m": {"main_span": 2 * XT, "side_span_each": XA - XT, "tower_leg_top": Z_LEG, "tower_with_saddle": Z_SADDLE,
                       "deck_top": ZD, "deck_width": 34.0, "cable_crest": Z_CRATE, "cable_low": Z_MID,
                       "total_length_with_anchorages": 2 * (XA + 30.0)},
            "night": "M_Lamp = tower channel strips, beacons, under-beam strips, cable lights, deck lamps, fascia strip",
            "notes": "no windows on a bridge, so no M_Glass; bridge axis along Godot X; origin mid-span at sea level"},
        8.0, "build_bridge_v2.py")


if __name__ == "__main__":
    main()
