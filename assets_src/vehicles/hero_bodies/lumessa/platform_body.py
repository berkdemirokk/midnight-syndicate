"""STREET EMPIRE modular car platforms: SubD body engine (Blender 5.3).

The body is one closed Catmull-Clark surface lofted from a quad cage of station sections. Nothing is cut or grooved into
the paint shell (the old grid-shell engine of kestrel_gtr cut pockets and grooves into the body and measured
face-dihedral p99 20.9 deg, paint noise 21.3). Details (glass, lamps, grille, trim) are separate parts offset off the
surface; wheel arches are a boolean cut whose normals are transferred back from the uncut smooth surface.

Each cage vertex carries its (station, ring) parameter as a UV, so after subdivision every point knows where it sits on
the body: glass and lamp regions are picked in that parameter space, never by hand.

Conventions as kestrel_gtr: metres, Z up, front of the car at -Y, wheel centres at WHEELS (x, y, R).
Run: blender -b --factory-startup --python build_platform.py -- <platform.json> <out_dir>
"""
import math

import bmesh
import bpy
from mathutils import Vector


def smoothstep(e0, e1, x):
    t = min(max((x - e0) / (e1 - e0), 0.0), 1.0) if e1 != e0 else (1.0 if x >= e1 else 0.0)
    return t * t * (3.0 - 2.0 * t)


def pchip(keys):
    """Monotone cubic through (x, y) keys; flat outside. Smooth, no overshoot (a body line never ripples)."""
    xs = [k[0] for k in keys]
    ys = [k[1] for k in keys]
    n = len(xs)
    if n == 1:
        return lambda x: ys[0]
    h = [xs[i + 1] - xs[i] for i in range(n - 1)]
    d = [(ys[i + 1] - ys[i]) / h[i] for i in range(n - 1)]
    m = [0.0] * n
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, n - 1):
        if d[i - 1] * d[i] <= 0:
            m[i] = 0.0
        else:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(x):
        if x <= xs[0]:
            return ys[0]
        if x >= xs[-1]:
            return ys[-1]
        i = max(j for j in range(n - 1) if xs[j] <= x)
        t = (x - xs[i]) / h[i]
        t2, t3 = t * t, t * t * t
        return (ys[i] * (2 * t3 - 3 * t2 + 1) + h[i] * m[i] * (t3 - 2 * t2 + t) +
                ys[i + 1] * (-2 * t3 + 3 * t2) + h[i] * m[i + 1] * (t3 - t2))
    return f


# half-ring index of each named line of the 15-point section (bottom centre 0 .. roof centre 14)
SHARP_NAMES = {"sill": 3, "waist": 4, "shoulder": 6, "belt": 8, "deck": 10, "rail": 12, "top": 14}


class Platform:
    """Curves of one platform, all functions of s = 0 (nose) .. 1 (tail)."""

    def __init__(self, p):
        self.p = p
        self.L = p["length"]
        self.yc = p.get("y_center", 0.0)  # body centre along Y (the wheels sit at +-axle, the tail is shorter than the nose)
        c = p["curves"]
        self.f = {k: pchip(v) for k, v in c.items()}
        cab = p["cabin"]  # windscreen base, windscreen top, roof end, rear glass base
        self.cab = cab
        self.sharp = "z_shoulder" in c  # the 2026-12-14 section with holding loops (see half)
        self.names = SHARP_NAMES if self.sharp else {"belt": 4, "deck": 5, "rail": 6, "top": 8}

    def cabin(self, s):
        a, b, c, d = self.cab
        return smoothstep(a, b, s) * (1.0 - smoothstep(c, d, s))

    def half(self, s):
        """Half section (x >= 0), bottom centre to roof centre: list of (x, z)."""
        f = self.f
        w = f["half_width"](s)
        zb = f["z_bottom"](s)
        zm = f["z_mid"](s)
        zbelt = f["z_belt"](s)
        crown = f["hood_crown"](s)
        k = self.cabin(s)
        if "cabin_linear" in self.p:  # the windscreen as a ruled plane from cowl to header, not an S-curve
            a, b, _c, _d = self.cab
            if s < b:
                k = min(max((s - a) / (b - a), 0.0), 1.0)
        wg = f["sill_width"](s)
        wr = f["roof_width"](s)
        zr = f["z_roof"](s)
        rock = f["rocker"](s)
        # deck / bonnet profile (cabin closed): a gentle dome over the belt
        # Lumessa: twin fender crowns (crest raises the outer deck point) and a lower bonnet trough between crown and centre
        crest = f["crest"](s) if "crest" in f else 0.0
        valley = f["valley"](s) if "valley" in f else 0.0
        rise = f["deck_rise"](s) if "deck_rise" in f else 0.030  # the deck edge above the belt: 0 where the edge must die (nose, tail)
        deck = [(wg, zbelt + rise + crest), (wr * 0.92, zbelt + crown * 0.55 - valley),
                (wr * 0.55, zbelt + crown * 0.85 - valley * 0.45), (0.0, zbelt + crown)]
        # cabin profile
        cab = [(wg, zbelt + 0.045), (wr, zr - 0.075), (wr * 0.70, zr - 0.012), (0.0, zr)]
        top = [(deck[i][0] + (cab[i][0] - deck[i][0]) * k, deck[i][1] + (cab[i][1] - deck[i][1]) * k) for i in range(4)]
        belt = (w * f["belt_tuck"](s), zbelt)
        if not self.sharp:  # the first body: one convex flank through z_mid (9 points a side)
            return [(0.0, zb), (w * 0.80, zb), (w - rock, zb + 0.10), (w, zm), belt] + top
        # 2026-12-14 section (15 points a side, SHARP_NAMES): a sill blade, a concave waist and a shoulder line S that
        # is the widest line of the body. A line is crisp by geometry, not by a crease weight: it has a holding loop d
        # metres away on each side, so the turn is a fillet of about that radius made of small faces. S: the upper
        # loop lies on the straight line to the belt (a flat band that catches the light), the lower one is tucked
        # under by `undercut` (inward = undercut x its drop below S: the shadow band below the line; `shoulder_drop`
        # makes that band taller than the holding loop). The deck edge D (bonnet ridge, window sill) has both loops
        # on the lines to its neighbours. Where d grows and waist goes to 0 (wheels, nose, tail) a line dies away.
        def toward(a, b, d):
            ln = math.hypot(b[0] - a[0], b[1] - a[1])
            return (a[0] + (b[0] - a[0]) / ln * d, a[1] + (b[1] - a[1]) / ln * d)
        zs = f["z_shoulder"](s)
        d = min(f["shoulder_d"](s), 0.42 * math.hypot(belt[0] - w, belt[1] - zs))
        ws = w - rock
        dd = min(f["deck_d"](s), 0.4 * math.dist(top[0], belt), 0.4 * math.dist(top[0], top[1]))
        dl = f["shoulder_drop"](s) if "shoulder_drop" in f else d  # height of the tucked band below S (default: the holding loop)
        return [(0.0, zb), (w * 0.80, zb), (ws - 0.014, zb + 0.040), (ws, zb + f["sill_h"](s)),
                (w - f["waist"](s), f["z_waist"](s)), (w - f["undercut"](s) * dl, zs - dl), (w, zs),
                toward((w, zs), belt, d), belt, toward(top[0], belt, dd), top[0], toward(top[0], top[1], dd)] + top[1:]

    def ring(self, s):
        h = self.half(s)
        right = h  # bottom centre .. roof centre on +x
        left = [(-x, z) for (x, z) in reversed(h[1:-1])]  # roof side .. bottom edge on -x, centres not repeated
        return right + left  # 2 * (half points) - 2 points, closed loop


def build_cage(P):
    """Quad cage: rings at the platform stations plus pole-like end caps. UV = (s, ring param)."""
    stations = P.p["stations"]
    n_ring = len(P.ring(stations[0]))
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("param")
    rings = []
    for s in stations:
        y = P.yc - P.L * 0.5 + s * P.L
        rings.append([bm.verts.new((x, y, z)) for (x, z) in P.ring(s)])
    # end closure, capsule style: three rings beyond each end narrow in x (z eases toward the centroid) and step forward
    # less each time, so the end turns over several rings and the closing face is about 0.2 m wide. Two cap designs
    # (100 mm inset + n-gon, domed quad grid) left the p99 noise faces on the end centres (11.8 deg).
    # end closure, rounded-box style: the end section is offset inward in its own plane along a quarter circle of
    # radius END_R (3 rings), and the last ring closes with a flat face. A flat face has no normal spread, so the end
    # carries no noise; the capsule closure (8 variants, rings shrinking to a 0.25 m pole) stayed at 12-13 deg p99.
    END_R = P.p.get("end_radius", 0.04)
    END_R_REAR = P.p.get("end_radius_rear", END_R)
    END = [math.radians(a) for a in (30.0, 60.0, 90.0)]

    def offset(ring, sign, th):
        end_r = END_R if sign < 0 else END_R_REAR
        n = len(ring)
        cx = sum(v.co.x for v in ring) / n
        cz = sum(v.co.z for v in ring) / n
        d, dy = end_r * (1.0 - math.cos(th)), end_r * math.sin(th) * sign
        out = []
        for i, v in enumerate(ring):
            pv, nv = ring[i - 1].co, ring[(i + 1) % n].co
            tx, tz = nv.x - pv.x, nv.z - pv.z
            nx, nz = tz, -tx
            ln = math.hypot(nx, nz) or 1.0
            nx, nz = nx / ln, nz / ln
            if nx * (cx - v.co.x) + nz * (cz - v.co.z) < 0.0:
                nx, nz = -nx, -nz
            out.append(bm.verts.new((v.co.x + nx * d, v.co.y + dy, v.co.z + nz * d)))
        return out
    front, back = rings[0], rings[-1]
    rings = [offset(front, -1.0, th) for th in reversed(END)] + rings + [offset(back, 1.0, th) for th in END]
    stations = [stations[0]] * len(END) + list(stations) + [stations[-1]] * len(END)
    faces = []
    for a in range(len(rings) - 1):
        for i in range(n_ring):
            j = (i + 1) % n_ring
            f = bm.faces.new((rings[a][i], rings[a][j], rings[a + 1][j], rings[a + 1][i]))
            faces.append((f, a, i))
    for f, a, i in faces:
        sa, sb = stations[a], stations[a + 1]
        for lp in f.loops:
            v = lp.vert
            ai = a if v in rings[a] else a + 1
            ri = rings[ai].index(v)
            lp[uv].uv = (stations[ai], ri / n_ring if not (i == n_ring - 1 and ri == 0) else 1.0)
    # cap: one flat n-gon on the last offset ring
    for ring, s in ((rings[0], stations[0]), (rings[-1], stations[-1])):
        f = bm.faces.new(ring)
        for lp in f.loops:
            lp[uv].uv = (s, 0.5)
    # shoulder tension: Catmull-Clark edge crease on the belt-line longitudinal edges (ring points 4 and 12), by station
    # "creases": {line name (Platform.names): keys by station} for any other line (deck edge, roof rail, sill), mirrored
    lines = {P.names[i]: c for i, c in P.p.get("creases", {}).items()}
    if P.p.get("shoulder_crease"):
        lines[P.names["belt"]] = P.p["shoulder_crease"]
    body_rings = rings[len(END):len(rings) - len(END)]
    lay = bm.edges.layers.float.new("crease_edge") if lines or P.p.get("ring_creases") else None
    for idx, cr in lines.items():
        fcr = pchip(cr)
        by_v = {}
        for a, ring in enumerate(body_rings):
            for i in {idx, (n_ring - idx) % n_ring}:
                by_v[ring[i]] = stations[len(END) + a]
        for e in bm.edges:
            va, vb = e.verts
            if va in by_v and vb in by_v:
                e[lay] = max(e[lay], min(1.0, max(0.0, fcr(0.5 * (by_v[va] + by_v[vb])))))
    # "ring_creases": [[station index, first line name, last line name, weight]]: a line across the car
    # (windscreen header, tail cut-off), mirrored
    for (si, n0, n1, wgt) in P.p.get("ring_creases", []):
        ring = body_rings[si]
        for i in range(P.names[n0], P.names[n1]):
            for a, b in ((i, i + 1), ((n_ring - i) % n_ring, (n_ring - i - 1) % n_ring)):
                e = bm.edges.get((ring[a], ring[b]))
                if e is not None:
                    e[lay] = max(e[lay], wgt)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0.0:  # recalc picks a side by one far face: a tight end ring can fool it
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new("body_cage")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("body", me)
    bpy.context.collection.objects.link(ob)
    return ob


def warp_ends(ob, P):
    """Smooth plan-view swell of the nose and tail (convex in plan) and a ducktail flick on the rear deck, applied to the
    subdivided surface as a smooth function of position (no cage change, so no new noise). cfg["warp"]:
    nose_bulge / nose_len, tail_bulge / tail_len (metres, centre moves outward), duck_h / duck_d / duck_w / duck_z (lip height,
    distance of the lip from the tail end, its width, only above z); chin / splitter / tail_rake {z, h, d, len}; scoop {y0, y1, z0, z1, hz, d, fade}: a channel
    d metres deep (gaussian half-height hz) rising from (y0, z0) to the intake front at (y1, z1), fading out behind y1."""
    w = P.p.get("warp")
    if not w:
        return
    y0, y1 = P.yc - 0.5 * P.L, P.yc + 0.5 * P.L
    for v in ob.data.vertices:
        x, y, z = v.co
        xn = max(0.0, 1.0 - (x / 1.0) ** 2)
        dn, dt = y - y0, y1 - y
        dy = 0.0
        if w.get("nose_bulge") and dn < w["nose_len"]:
            dy -= w["nose_bulge"] * (1.0 - smoothstep(0.0, w["nose_len"], dn)) * xn
        if w.get("tail_bulge") and dt < w["tail_len"]:
            dy += w["tail_bulge"] * (1.0 - smoothstep(0.0, w["tail_len"], dt)) * xn
        ch = w.get("chin")  # the nose face below the leading edge (height z) leans back, d metres at h below it
        if ch and dn < ch["len"]:
            dy += ch["d"] * (1.0 - smoothstep(0.0, ch["len"], dn)) * smoothstep(ch["z"], ch["z"] - ch["h"], z)
        sp = w.get("splitter")  # the bottom band of the nose (below height z) comes forward again, d metres at h below it: a lip under the mouth
        if sp and dn < sp["len"]:
            dy -= sp["d"] * (1.0 - smoothstep(0.0, sp["len"], dn)) * smoothstep(sp["z"], sp["z"] - sp["h"], z)
        tr = w.get("tail_rake")  # the tail panel below its top edge (height z) leans forward: a cut-off, not a bulb
        if tr and dt < tr["len"]:
            dy -= tr["d"] * (1.0 - smoothstep(0.0, tr["len"], dt)) * smoothstep(tr["z"], tr["z"] - tr["h"], z)
        dz = 0.0
        if w.get("duck_h") and z > w["duck_z"]:
            dz = w["duck_h"] * math.exp(-(((dt - w["duck_d"]) / w["duck_w"]) ** 2)) * smoothstep(w["duck_z"], w["duck_z"] + 0.08, z)
        sc = w.get("scoop")  # concave lead-in to the side intake: a slanted channel pressed into the flank
        if sc and abs(x) > 0.55:
            t = smoothstep(sc["y0"], sc["y1"], y) * (1.0 - smoothstep(sc["y1"], sc["y1"] + sc.get("fade", 0.12), y))
            zc = sc["z0"] + (sc["z1"] - sc["z0"]) * smoothstep(sc["y0"], sc["y1"], y)
            x -= math.copysign(sc["d"] * t * math.exp(-(((z - zc) / sc["hz"]) ** 2)), x)
        v.co = (x, y + dy, z + dz)
    ob.data.update()


def subdivide(ob, levels):
    m = ob.modifiers.new("subd", "SUBSURF")
    m.levels = levels
    m.render_levels = levels
    m.uv_smooth = "PRESERVE_CORNERS"
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=m.name)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.dissolve_degenerate(bm, dist=0.002, edges=bm.edges)  # zero-area faces at the end closures gave zero normals
    bm.to_mesh(ob.data)
    bm.free()
    for p in ob.data.polygons:
        p.use_smooth = True


def arches_with_lip(ob, wheels, radius_pad, width, z_floor=0.27, steps=64, lip=None):
    """Wheel openings without a boolean: delete the body faces inside each opening, then sweep a rolled lip over the
    ragged edge. The boolean left long sliver triangles along the cut whose corner normals made a third of the p99 noise
    faces; the lip is its own clean surface (12-point roll, about 7.5 deg a segment) and covers the face-grid steps.
    Returns (lip object with M_Paint later, liner object)."""
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bvh = BVHTree.FromBMesh(bm)
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        for (x, y, R) in wheels:
            zc, ra = R + 0.005, R + radius_pad
            if math.hypot(c.y - y, c.z - zc) < ra and abs(c.x - x) < width * 0.5 and c.x * x > 0:
                gone.append(f)
                break
    bmesh.ops.delete(bm, geom=gone, context="FACES")

    def surf_x(x_side, y, z):
        hit = bvh.ray_cast(Vector((3.0 * x_side, y, z)), Vector((-x_side, 0.0, 0.0)), 4.0)
        return hit[0].x if hit[0] is not None else None

    def surf_n(x_side, y, z):
        hit = bvh.ray_cast(Vector((3.0 * x_side, y, z)), Vector((-x_side, 0.0, 0.0)), 4.0)
        if hit[0] is None:
            return None
        return hit[1] if hit[1].x * x_side > 0.0 else -hit[1]

    # The deleted faces leave a stair-step edge (faces are 6-9 cm at subd level 2) that reached past the lip. Snap
    # the side-skin boundary vertices onto a circle under the lip, keeping each on the original surface (x by ray).
    bm.normal_update()
    for v in bm.verts:
        if not v.is_boundary or abs(v.normal.x) < 0.5:
            continue
        for (x, y, R) in wheels:
            zc, ra = R + 0.005, R + radius_pad
            dy, dz = v.co.y - y, v.co.z - zc
            r = math.hypot(dy, dz)
            if v.co.x * x > 0 and r < ra + 0.10 and r > 1e-6:
                k = (ra + 0.012) / r
                ny, nz = y + dy * k, zc + dz * k
                xs = surf_x(1.0 if x > 0 else -1.0, ny, nz)
                if xs is not None:
                    v.co = Vector((xs, ny, nz))
                break
    bm.to_mesh(ob.data)
    bm.free()

    # roll profile: (radial offset from the opening radius, offset along x from the local surface, outward +)
    roll = [(0.040, 0.0015), (0.026, 0.0035), (0.014, 0.0045)]
    for k in range(24):  # quarter turn, radius 12 mm, centre at (r 0.002 - 0.012, x -0.008)
        a = (k + 1) / 24.0 * math.pi * 0.5
        roll.append((0.002 - 0.012 * math.sin(a), 0.0045 - 0.012 * (1.0 - math.cos(a))))
    if lip:  # cfg arch.lip {rows, turn_n}: a flared eyebrow that stands proud of the flank (rows end at r 0), then a 10 mm turn
        roll = [tuple(r) for r in lip["rows"]]
        x_top = roll[-1][1]
        for k in range(lip["turn_n"]):
            a = (k + 1) / lip["turn_n"] * math.pi * 0.5
            roll.append((-0.010 * math.sin(a), x_top - 0.010 * (1.0 - math.cos(a))))
    roll.append((-0.010, -0.050))
    lip_bm, lin_bm = bmesh.new(), bmesh.new()
    for (x, y, R) in wheels:
        side = 1.0 if x > 0 else -1.0
        zc, ra = R + 0.005, R + radius_pad
        pa = math.asin(max(-1.0, min(1.0, (z_floor - zc) / ra)))
        rows, inner = [], []
        for i in range(steps + 1):
            phi = pa + (math.pi - 2.0 * pa) * i / steps
            ry, rz = math.cos(phi), math.sin(phi)
            row = []
            x_edge = surf_x(side, y + ry * ra, zc + rz * ra)
            n_edge = surf_n(side, y + ry * ra, zc + rz * ra)
            for (dr, dx) in roll:
                r = ra + dr
                py, pz = y + ry * r, zc + rz * r
                if lip and dx > -0.015 and x_edge is not None:  # a proud lip stands off along the surface normal: over
                    hit = surf_n(side, py, pz) if dr > 0.0 else None  # the arch top the flank leans in, and an offset along x would be a fin
                    base = Vector((surf_x(side, py, pz), py, pz)) if hit is not None else Vector((x_edge, py, pz))
                    row.append(lip_bm.verts.new(base + (hit or n_edge) * dx))
                    continue
                xs = surf_x(side, py, pz) if dr > 0.0 else x_edge
                if xs is None:
                    xs = x_edge if x_edge is not None else x
                row.append(lip_bm.verts.new((xs + side * dx, py, pz)))
            rows.append(row)
            inner.append((row[-1].co.copy(), ry, rz))
        for i in range(steps):
            for k in range(len(roll) - 1):
                vs = [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]]
                lip_bm.faces.new(vs if side > 0 else list(reversed(vs)))
        # liner: from the lip's inner edge to the inboard end of the opening (not paint)
        lv = []
        for (p, ry, rz) in inner:
            lv.append((lin_bm.verts.new(p), lin_bm.verts.new((x - side * width * 0.5, p.y, p.z))))
        for i in range(steps):
            vs = [lv[i][0], lv[i + 1][0], lv[i + 1][1], lv[i][1]]
            lin_bm.faces.new(vs if side > 0 else list(reversed(vs)))
    out = []
    for name, b in (("arch_lip", lip_bm), ("arch_liner", lin_bm)):
        me = bpy.data.meshes.new(name)
        b.to_mesh(me)
        b.free()
        for p in me.polygons:
            p.use_smooth = True
        o = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(o)
        out.append(o)
    return out


def cut_arches(ob, wheels, radius_pad, width):
    """Boolean the wheel openings, then give the cut body the smooth normals of the uncut surface."""
    ref = ob.copy()
    ref.data = ob.data.copy()
    ref.name = "body_ref"
    bpy.context.collection.objects.link(ref)
    cutters = []
    for (x, y, R) in wheels:
        bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=R + radius_pad, depth=width,
                                            location=(x, y, R + 0.005), rotation=(0.0, math.pi / 2, 0.0))
        cutters.append(bpy.context.active_object)
    for c in cutters:
        m = ob.modifiers.new("arch", "BOOLEAN")
        m.operation = "DIFFERENCE"
        m.solver = "EXACT"
        m.object = c
        with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
            bpy.ops.object.modifier_apply(modifier=m.name)
    for c in cutters:
        bpy.data.objects.remove(c, do_unlink=True)
    # faces made by the cutter (arch liner) are split off later by their normal; the paint faces read the smooth normals
    dt = ob.modifiers.new("normals", "DATA_TRANSFER")
    dt.object = ref
    dt.use_loop_data = True
    dt.data_types_loops = {"CUSTOM_NORMAL"}
    dt.loop_mapping = "POLYINTERP_NEAREST"
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=dt.name)
    return ref


def split_arch_liner(ob, wheels, radius_pad, width):
    """Moves the faces lying on the cutter cylinders into their own object (wheel-well liner, not paint)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    liner = []
    for f in bm.faces:
        c = f.calc_center_median()
        for (x, y, R) in wheels:
            r = math.hypot(c.y - y, c.z - (R + 0.005))
            on_wall = abs(r - (R + radius_pad)) < 0.012 and abs(c.x - x) < width * 0.5 + 0.01
            on_disk = r < R + radius_pad + 0.005 and abs(abs(c.x - x) - width * 0.5) < 0.004 and abs(f.normal.x) > 0.95
            if on_wall or on_disk:
                liner.append(f)
                break
    me2 = bpy.data.meshes.new("arch_liner")
    bm2 = bmesh.new()
    vmap = {}
    for f in liner:
        vs = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = bm2.verts.new(v.co)
            vs.append(vmap[v])
        try:
            bm2.faces.new(vs)
        except ValueError:
            pass
    bmesh.ops.delete(bm, geom=liner, context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    bm2.to_mesh(me2)
    bm2.free()
    lo = bpy.data.objects.new("arch_liner", me2)
    bpy.context.collection.objects.link(lo)
    return lo, len(liner)
