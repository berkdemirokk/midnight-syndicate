"""Aurelion (bosfor_yildirim) leaves the shared mid-engine platform: lower, wider, a sharper wedge nose and its own parts,
edited into the shipped LOD GLBs in place (like hero_signatures/apply_signatures.py). Reference (AI sheet, art direction
only, never in the game): assets_src/ai_generated/chatgpt/car_design/aurelion_design_sheet.png.

What changes (every LOD, LOD3 coarser):
  - one smooth world-space warp over body, trim, glass, interior, underbody, exhaust, lamps and plate (so every panel keeps
    meeting its neighbours; custom normals are carried through the warp): roof 5.5 cm lower, nose 7.5 cm lower and 5 cm
    longer, rear deck 3.5 cm lower and 2 cm longer, roof falling away to the rear, haunches +3.4 cm per side, front fenders +2.6 cm, cabin taper 6 %.
  - the thin shark fin on the rear deck (it was the "deck slab" a wing used to run into) and the triangle diffuser shards go; no diffuser strakes are added.
  - new parts: a swan-neck rear wing (two necks, an airfoil plane, end plates; node "trim", never named "wing": only
    Lumessa's node is), a wider splitter plate with end plates, a full-width front light blade
    (centre section between the two housings of apply_signatures) and hood louvres.
  - wheels (LOD0-2): the rim part of wheel_FL/FR/RL/RR is replaced by an original design: five V pairs of thin spokes on a
    deep dish. LOD0 (rim_lod0, smooth shaded, about 4000 tris a wheel so the wave-12 wheel-rig floor holds): crowned spokes,
    a machined lip ring, a barrel with a drop-centre ridge, a stepped hub, five lug bolts and a centre-lock nut with a cap.
    LOD1/2 keep the flat bevelled version. Same radius, width, hub.
  - side mirrors: an aerodynamic pod (paint housing on the body, dark bezel and a glass face) on a thin satin-black stalk
    from the door shoulder, replacing the shared body's stalk mirror.
Kept: wheel centres (wheelbase and track), col_body, node names, materials, the LOD0 surface count (parts join "trim",
"lights_front" and the wheels on their existing materials).

Paint reflections (LOD0): the corner normals of four patches (door flank, sill strip, rear quarter, front fender and bumper corner)
are blended to a degree-4 polynomial of (x, y, z) fitted per patch and side (fit_normals), so the clearcoat shows the real curvature
and not the source shell's triangle-level wiggle (wavy bands in the studio). Geometry is untouched; the paint noise gate
measured 8.1 deg at LOD0 (gate 9), disagreement 0.0. A fifth, degree-2 fit (lowdoor_weight) runs over the lower door
afterwards: it removes the wavy hairline where the flank and sill fits met (noise 7.8 with the mirror pods). LOD1-3 keep the smooth_normals pass only.

ORDER: run after prepare_vehicle.py, make_lod3.py and hero_signatures/apply_signatures.py (it edits the GLBs they write).
It is the last "post" step of vehicle_configs/bosfor_yildirim.json, so `py -3.10 assets_src/pipeline/rebuild_vehicles.py
bosfor_yildirim` rebuilds the whole car (prepare, LOD3, signatures, this); then run `py -3.10 tools/asset_factory.py
register` for the changed GLBs.

Run (Blender, headless):
  blender.exe -b --factory-startup -P assets_src/vehicles/hero_reshape/aurelion.py -- [lod ...]
A GLB already done carries the glTF extra "reshape" on its body node and is skipped.
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

CAR = "bosfor_yildirim"
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
DARK = (0.025, 0.025, 0.028, 1.0)  # M_Trim takes its albedo from COLOR_0 (car_materials)
WHITE = (1.0, 1.0, 1.0, 1.0)  # M_Carbon is white vertex colour
PROUD = 0.003
WARPED = ("body", "trim", "glass", "interior", "underbody", "exhaust", "plate_rear", "lights_front", "lights_rear")


def sm(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def warp(p):
    """Smooth, monotonic in every axis (no folded panels). Wheels are not warped: only the body around them moves."""
    x, y, z = p
    ax = abs(x)
    arch = 1.0 - sm(0.55, 0.8, ax)  # the nose drop leaves the fender lips over the front tyres alone (tyre clearance)
    zz = (z - 0.07 * sm(0.65, 1.15, z) - 0.08 * sm(-1.0, -2.2, y) * sm(0.28, 0.55, z) * arch
          - 0.010 * (1.0 - sm(0.2, 0.55, ax)) * sm(-0.9, -1.7, y) * sm(0.5, 0.7, z)  # shallow hood channel between the fenders (0.03 made a flat dish that mirrored as a dark sticker plate)
          - 0.05 * sm(0.6, 1.8, y) * sm(0.72, 0.95, z)  # rear deck; the arch lips (z < 0.72) stay clear of the tyres
          - 0.04 * sm(-0.1, 0.6, y) * sm(0.8, 1.0, z))  # roof falls away to the rear: the apex moves forward
    yy = y - 0.05 * sm(-1.3, -2.2, y) + 0.02 * sm(1.5, 2.25, y)
    fz = sm(0.2, 0.45, z) * (1.0 - sm(0.78, 1.02, z))  # haunch band, not the cabin
    gw = fz * (0.034 * sm(0.1, 1.2, y) + 0.026 * sm(-0.8, -1.5, y))
    xx = x * (1.0 + gw) * (1.0 - 0.09 * sm(0.88, 1.12, z))
    return Vector((xx, yy, zz))


def warp_mesh(ob):
    me = ob.data
    n = len(me.vertices)
    co = [0.0] * (3 * n)
    me.vertices.foreach_get("co", co)
    lv = [0] * len(me.loops)
    me.loops.foreach_get("vertex_index", lv)
    cn = [Vector(c.vector) for c in me.corner_normals]
    h = 1e-3
    new, inv = [0.0] * (3 * n), []
    for i in range(n):
        p = Vector(co[3 * i:3 * i + 3])
        cols = []
        for a in range(3):
            d = Vector((0, 0, 0))
            d[a] = h
            cols.append((warp(p + d) - warp(p - d)) / (2 * h))
        inv.append(Matrix((cols[0], cols[1], cols[2])).transposed().inverted().transposed())  # J^-T
        q = warp(p)
        new[3 * i:3 * i + 3] = q
    me.vertices.foreach_set("co", new)
    out = []
    for li, nv in enumerate(cn):
        m = inv[lv[li]] @ nv
        out.append(m.normalized() if m.length > 0 else nv)
    me.normals_split_custom_set(out)
    me.update()


def smooth_normals(ob, iters=16):
    """The source paint normals wobble inside a face (paint-noise gate, tools/car_paint_noise.py). Each corner normal is
    averaged with the corner normals of the vertices next to it that agree within 30 degrees, so panel creases stay."""
    me = ob.data
    cos30 = math.cos(math.radians(30))
    n = len(me.vertices)
    co = [0.0] * (3 * n)
    me.vertices.foreach_get("co", co)
    key = [(round(co[3 * i] * 1e4), round(co[3 * i + 1] * 1e4), round(co[3 * i + 2] * 1e4)) for i in range(n)]
    lv = [0] * len(me.loops)
    me.loops.foreach_get("vertex_index", lv)
    nb = {}
    for e in me.edges:
        a, b = key[e.vertices[0]], key[e.vertices[1]]
        if a != b:
            nb.setdefault(a, set()).add(b)
            nb.setdefault(b, set()).add(a)
    cn = [Vector(c.vector) for c in me.corner_normals]
    for _ in range(iters):
        at = {}
        for li, v in enumerate(cn):
            at.setdefault(key[lv[li]], []).append(v)
        out = []
        for li, v in enumerate(cn):
            k = key[lv[li]]
            acc = v.copy()
            for k2 in nb.get(k, ()):
                for w in at[k2]:
                    if w.dot(v) >= cos30:
                        acc += w
            out.append(acc.normalized() if acc.length > 0 else v)
        cn = out
    me.normals_split_custom_set(cn)
    me.update()


def bumper_weight(p):
    return (1.0 - sm(0.42, 0.56, abs(p.x))) * sm(0.26, 0.30, p.z) * (1.0 - sm(0.48, 0.53, p.z)) * (1.0 - sm(-1.72, -1.55, p.y))


def flank_weight(p):
    """Door and flank (|x| > 0.7, y -1.15..1.5, z 0.3..0.88): the source shell wobbles here, the clearcoat shows it as wavy bands."""
    return sm(0.62, 0.78, abs(p.x)) * sm(-1.25, -1.05, p.y) * (1.0 - sm(1.45, 1.75, p.y)) * sm(0.26, 0.34, p.z) * (1.0 - sm(0.84, 0.90, p.z))


def sill_weight(p):
    """The lowest door strip under the flank patch (z 0.1..0.36): its own reflection line kinked at both ends."""
    return sm(0.55, 0.70, abs(p.x)) * sm(-1.45, -1.25, p.y) * (1.0 - sm(1.35, 1.6, p.y)) * sm(0.08, 0.14, p.z) * (1.0 - sm(0.30, 0.38, p.z))


def quarter_weight(p):
    """Rear quarter behind the side intake up to the tail corner."""
    return sm(0.30, 0.50, abs(p.x)) * sm(1.0, 1.3, p.y) * (1.0 - sm(2.15, 2.4, p.y)) * sm(0.12, 0.30, p.z) * (1.0 - sm(0.95, 1.08, p.z))


def fender_weight(p):
    """Front fender and the bumper corner (not the centre of the bumper: |x| < 0.3 keeps its own normals)."""
    return sm(0.28, 0.48, abs(p.x)) * (1.0 - sm(-1.3, -1.05, p.y)) * sm(-2.5, -2.3, p.y) * sm(0.12, 0.28, p.z) * (1.0 - sm(0.78, 0.92, p.z))


def hood_weight(p):
    """The source bonnet has a recessed frunk-lid outline (1 cm grooves at x +-0.25): it mirrored as a dark trapezoid sticker plate."""
    return (1.0 - sm(0.40, 0.55, abs(p.x))) * sm(-1.85, -1.7, p.y) * (1.0 - sm(-1.2, -1.05, p.y)) * sm(0.45, 0.55, p.z)


PATCHES = (flank_weight, sill_weight, quarter_weight, fender_weight)


def lowdoor_weight(p):
    """The lower door and sill band (z 0.08..0.6) across the flank/sill seam, refitted after PATCHES at degree 2: the two
    degree-4 fits met at z ~0.35 and the floor's light ring drew a wavy hairline there."""
    return sm(0.6, 0.72, abs(p.x)) * sm(-1.3, -1.1, p.y) * (1.0 - sm(1.15, 1.4, p.y)) * sm(0.08, 0.14, p.z) * (1.0 - sm(0.55, 0.65, p.z))


def smooth_region(ob, wgt, iters=40):
    """The source nose has a faceted dent above the centre grille (x +-0.5, z 0.28-0.5). Laplacian-smooth the vertices there
    (boundary vertices, i.e. the grille and panel edges, stay put; weight fades out at the region edge), then take the
    normals of the touched corners from the new faces. Runs before the warp, in source coordinates; also used for the flank."""
    me = ob.data
    n = len(me.vertices)
    co = [Vector(v.co) for v in me.vertices]
    key = [(round(v.x * 1e4), round(v.y * 1e4), round(v.z * 1e4)) for v in co]
    ecount, nb = {}, {}
    for p in me.polygons:
        vs = [key[i] for i in p.vertices]
        for a, b in zip(vs, vs[1:] + vs[:1]):
            e = (a, b) if a < b else (b, a)
            ecount[e] = ecount.get(e, 0) + 1
            nb.setdefault(a, set()).add(b)
            nb.setdefault(b, set()).add(a)
    boundary = {k for e, c in ecount.items() if c == 1 for k in e}
    pos = {}
    for i, k in enumerate(key):
        pos[k] = co[i]

    w = {k: wgt(p) for k, p in pos.items() if k not in boundary}
    w = {k: v for k, v in w.items() if v > 0.0}
    for _ in range(iters):
        for f in (0.5, -0.53):  # Taubin: a shrinking pass and an inflating pass, so the panel is not pulled inwards
            new = {}
            for k, wk in w.items():
                ns = [pos[m] for m in nb[k]]
                avg = sum(ns, Vector((0, 0, 0))) / len(ns)
                new[k] = pos[k].lerp(avg, f * wk)
            pos.update(new)
    for i, v in enumerate(me.vertices):
        v.co = pos[key[i]]
    me.update()
    acc = {}
    for p in me.polygons:
        for i in p.vertices:
            acc[key[i]] = acc.get(key[i], Vector((0, 0, 0))) + p.normal * p.area
    lv = [0] * len(me.loops)
    me.loops.foreach_get("vertex_index", lv)
    cn = [Vector(c.vector) for c in me.corner_normals]
    out = []
    for li, v in enumerate(cn):
        k = key[lv[li]]
        t = w.get(k, 0.0)
        m = v.lerp(acc[k].normalized(), t) if t > 0 and acc[k].length > 0 else v
        out.append(m.normalized() if m.length > 0 else v)
    me.normals_split_custom_set(out)
    me.update()
    print("[reshape] %s smoothed over %d vertex positions" % (wgt.__name__, len(w)))


def noise_p99_of(ob):
    src = open(os.path.join(ROOT, "assets_src", "pipeline", "repaint_lod0.py"), encoding="utf-8").read()
    ns = {"__file__": "x"}
    exec(compile(src[:src.index("\ndef main():")], "repaint_lod0.py", "exec"), ns)
    return ns["noise_p99"]([ob])


def fit_normals(ob, wgts, degree=4):
    """Paint reflections: the geometry stays (silhouette, panel gaps), but the corner normals of each weighted patch are blended
    towards a low-order polynomial of (x, y, z) fitted to them (one fit per patch and side), so the clearcoat shows the real
    curvature and none of the triangle-level wiggle that drew wavy bands. Weight 0 (outside a patch) leaves a corner untouched.
    Corners of one welded position that already differ (creases, bevels) follow the fit only when they lie within 30 degrees of it."""
    import numpy as np
    me = ob.data
    n = len(me.vertices)
    co = np.empty(3 * n)
    me.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    lv = np.empty(len(me.loops), dtype=int)
    me.loops.foreach_get("vertex_index", lv)
    cn = np.array([c.vector[:] for c in me.corner_normals])
    paint = np.array([bool(me.materials) and me.materials[p.material_index] is not None and me.materials[p.material_index].name.startswith("M_Paint")
                      for p in me.polygons])
    lpoly = np.empty(len(me.loops), dtype=int)
    for p in me.polygons:
        lpoly[p.loop_start:p.loop_start + p.loop_total] = p.index
    ispaint = paint[lpoly]
    key = np.round(co[lv] / 1e-4).astype(np.int64)
    _, grp = np.unique(key, axis=0, return_inverse=True)
    grp = grp.reshape(-1)
    # the fit learns from welded positions whose paint copies agree; at creases, bevels and panel edges (copies already differ) a copy
    # that lies within 30 degrees of the fit is part of the smooth panel and follows it, a copy beyond that is another panel's and stays
    msum = np.zeros((grp.max() + 1, 3))
    np.add.at(msum, grp[ispaint], cn[ispaint])
    mean = msum[grp] / np.maximum(np.linalg.norm(msum[grp], axis=1, keepdims=True), 1e-9)
    spread = np.zeros(grp.max() + 1, dtype=bool)
    np.logical_or.at(spread, grp[ispaint & ((cn * mean).sum(axis=1) < math.cos(math.radians(1.0)))], True)
    clean = ispaint & ~spread[grp]
    cols = lambda q: np.stack([q[:, 0] ** i * q[:, 1] ** j * q[:, 2] ** k for i in range(degree + 1) for j in range(degree + 1 - i)
                               for k in range(degree + 1 - i - j)], axis=1)
    cur = cn.copy()
    P = co[lv]
    cos30 = math.cos(math.radians(30.0))
    for wgt in wgts:
        wv = np.array([wgt(Vector(c)) for c in co])
        wl = wv[lv] * ispaint
        for side in (-1.0, 1.0):
            on = (wl > 0.02) & (np.sign(P[:, 0]) == side)
            tr = on & clean
            if tr.sum() < 60:
                continue
            lo, hi = P[tr].min(axis=0), P[tr].max(axis=0)
            norm = lambda x: (x - lo) / np.maximum(hi - lo, 1e-6) * 2.0 - 1.0
            sw = np.sqrt(wl[tr])
            A = cols(norm(P[tr]))
            coefs = [np.linalg.lstsq(A * sw[:, None], cur[tr][:, c] * sw, rcond=None)[0] for c in range(3)]
            fit = np.stack([cols(norm(P[on])) @ cf for cf in coefs], axis=1)
            fit /= np.maximum(np.linalg.norm(fit, axis=1, keepdims=True), 1e-9)
            t = wl[on][:, None] * ((cur[on] * fit).sum(axis=1) >= cos30)[:, None]
            mix = cur[on] * (1.0 - t) + fit * t
            cur[on] = mix / np.maximum(np.linalg.norm(mix, axis=1, keepdims=True), 1e-9)
    out = np.where(ispaint[:, None], cur, cn)
    me.normals_split_custom_set([Vector(v) for v in out])
    me.update()
    print("[reshape] paint normals fitted over %d patches, paint noise p99 now %.1f" % (len(wgts), noise_p99_of(ob)))


def delete_islands(obj, inside):
    """Deletes connected islands whose bounding box passes inside(min, max)."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    seen, kill = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        comp, stack = [], [v]
        seen.add(v.index)
        while stack:
            a = stack.pop()
            comp.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b.index not in seen:
                    seen.add(b.index)
                    stack.append(b)
        mn = Vector([min(c.co[i] for c in comp) for i in range(3)])
        mx = Vector([max(c.co[i] for c in comp) for i in range(3)])
        if inside(mn, mx):
            kill += comp
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return len(kill)


def delete_verts(obj, pred):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    kill = [v for v in bm.verts if pred(v.co)]
    if kill:
        bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    return len(kill)


def mat(name):
    m = bpy.data.materials.get(name)
    return m if m is not None else bpy.data.materials.new(name)


def add_part(target, build, m_name, colour=WHITE, smooth=False):
    """Builds into a world-space bmesh, then appends to target on its existing material slot (as apply_signatures does).
    Every colour attribute of the target gets colour on the new faces. The target's custom normals are kept and the new
    corners get their own (flat, or smooth over the shared vertices): a merged mesh would hold garbage for them."""
    bm = bmesh.new()
    build(bm)
    bm.transform(target.matrix_world.inverted())
    for ca in target.data.color_attributes:
        lay = bm.loops.layers.color.new(ca.name) if ca.domain == "CORNER" else bm.verts.layers.color.new(ca.name)
        if ca.domain == "CORNER":
            for f in bm.faces:
                for lp in f.loops:
                    lp[lay] = colour
        else:
            for v in bm.verts:
                v[lay] = colour
    me = target.data
    names = [m.name if m else "" for m in me.materials]
    if m_name not in names:
        me.materials.append(mat(m_name))
        names.append(m_name)
    idx = names.index(m_name)
    for f in bm.faces:
        f.material_index = idx
        f.smooth = smooth
    print("[reshape] +%d tris on %s/%s" % (sum(len(f.verts) - 2 for f in bm.faces), target.name, m_name))
    tmp = bpy.data.meshes.new("tmp")
    bm.to_mesh(tmp)
    bm.free()
    keep_normals = me.has_custom_normals
    cn = [Vector(c.vector) for c in me.corner_normals] if keep_normals else []
    cn += [Vector(c.vector) for c in tmp.corner_normals]
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    bm2.from_mesh(tmp)
    bm2.to_mesh(me)
    bm2.free()
    if keep_normals:
        me.normals_split_custom_set(cn)
    bpy.data.meshes.remove(tmp)


def union_bvh(objs, skip=None):
    """BVH over the objects' world-space polygons; skip(centre) drops a polygon."""
    verts, polys = [], []
    for o in objs:
        base = len(verts)
        verts += [o.matrix_world @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons
                  if skip is None or not skip(sum((verts[base + i] for i in p.vertices), Vector()) / len(p.vertices))]
    return BVHTree.FromPolygons(verts, polys)


def cast(bvh, o, d, proud=PROUD):
    hit, n, _, _ = bvh.ray_cast(Vector(o), Vector(d), 10.0)
    if hit is None:
        return None
    if n.dot(Vector(d)) > 0:
        n = -n
    return hit + n * proud, n


def frange(a, b, step):
    n = max(int(round((b - a) / step)), 1)
    return [a + (b - a) * i / n for i in range(n + 1)]


def grid_faces(bm, P, keep, outward, jump):
    """Quads over a grid of points (None = missing): skips cells outside keep(i, j), with a gap bigger than jump, or one
    that faces away from outward (a vector)."""
    vs = {}

    def vert(i, j):
        if (i, j) not in vs:
            vs[(i, j)] = bm.verts.new(P[i][j])
        return vs[(i, j)]
    for i in range(len(P) - 1):
        for j in range(len(P[0]) - 1):
            c = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            q = [P[a][b] for a, b in c]
            if None in q or not keep(i, j) or max((q[a] - q[(a + 1) % 4]).length for a in range(4)) > jump:
                continue
            try:
                f = bm.faces.new([vert(a, b) for a, b in c])
            except ValueError:
                continue
            f.normal_update()
            if f.normal.dot(outward) < 0:
                f.normal_flip()


# ---------------------------------------------------------------- solids

def prism(bm, pts, axis, a0, a1):
    """Closed prism: polygon pts (2D, the two other axes in x, y, z order) extruded from a0 to a1 along axis."""
    def at(p, a):
        if axis == "x":
            return Vector((a, p[0], p[1]))
        if axis == "y":
            return Vector((p[0], a, p[1]))
        return Vector((p[0], p[1], a))
    lo = [bm.verts.new(at(p, a0)) for p in pts]
    hi = [bm.verts.new(at(p, a1)) for p in pts]
    n = len(pts)
    fs = [bm.faces.new(lo[::-1]), bm.faces.new(hi)]
    fs += [bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i])) for i in range(n)]
    bmesh.ops.recalc_face_normals(bm, faces=fs)


def sweep(bm, path, widths, thick, x):
    """A blade along a (y, z) path at lateral x: width (in the yz plane) per station, thick across x. Closed, end caps."""
    rings = []
    for i, p in enumerate(path):
        a, b = Vector(path[max(i - 1, 0)]), Vector(path[min(i + 1, len(path) - 1)])
        t = (b - a).normalized()
        nr = Vector((-t.y, t.x)) * (widths[i] * 0.5)
        q = Vector(p)
        c = [q + nr, q - nr]
        rings.append([bm.verts.new((x - thick / 2, c[0].x, c[0].y)), bm.verts.new((x + thick / 2, c[0].x, c[0].y)),
                      bm.verts.new((x + thick / 2, c[1].x, c[1].y)), bm.verts.new((x - thick / 2, c[1].x, c[1].y))])
    fs = []
    for r0, r1 in zip(rings, rings[1:]):
        fs += [bm.faces.new((r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k])) for k in range(4)]
    fs += [bm.faces.new(rings[0][::-1]), bm.faces.new(rings[-1])]
    bmesh.ops.recalc_face_normals(bm, faces=fs)


# ---------------------------------------------------------------- body parts

def hood_louvres(bm, bvh):
    """Dark louvre slots on the hood shoulders, cast down onto the surface (three per side, raked to the nose)."""
    for s in (-1.0, 1.0):
        for k in range(3):
            xc = 0.30 + 0.042 * k
            pts = []
            for i in range(9):
                t = i / 8.0
                y = -1.58 + 0.22 * t
                pts.append((s * (xc - 0.012 * t), y))
            prev = None
            for p in pts:
                ls = [cast(bvh, (p[0] + s * sg * 0.007, p[1], 2.0), (0, 0, -1)) for sg in (1, -1)]
                if None in ls:
                    prev = None
                    continue
                cur = (bm.verts.new(ls[0][0]), bm.verts.new(ls[1][0]))
                if prev is not None:
                    f = bm.faces.new((prev[0], prev[1], cur[1], cur[0]))
                    f.normal_update()
                    if f.normal.z < 0:
                        f.normal_flip()
                prev = cur


def blade_centre(bm, bvh, z_edge, x_edge):
    """The middle of the full-width light blade: the housings (apply_signatures) carry the outer ends and meet it at
    (x_edge, z_edge); it sags a little between them."""
    prev = None
    for i in range(-10, 11):
        x = x_edge * i / 10.0
        z = z_edge - 0.012 * (1.0 - (x / x_edge) ** 2)
        ls = [cast(bvh, (x, -5.0, z + dz), (0, 1, 0)) for dz in (0.008, -0.008)]
        if None in ls:
            prev = None
            continue
        cur = (bm.verts.new(ls[0][0]), bm.verts.new(ls[1][0]))
        if prev is not None and (prev[0].co - cur[0].co).length < 0.06:
            f = bm.faces.new((prev[0], prev[1], cur[1], cur[0]))
            f.normal_update()
            if f.normal.y > 0:
                f.normal_flip()
        prev = cur


def rear_wing(bm, lod, deck_z):
    """Swan-neck wing: two necks rising from the deck, hooking over and down onto an airfoil plane, end plates."""
    y_le, y_te, w = 1.93, 2.24, 0.93  # the whole car stays within 5 % of the source box (test_car_licensed)
    zb = 0.995  # plane underside at the leading edge
    prof = [(y_le, zb + 0.012), (y_le + 0.012, zb + 0.026), (y_le + 0.07, zb + 0.040), (y_le + 0.18, zb + 0.050),
            (y_te - 0.01, zb + 0.062), (y_te, zb + 0.050), (y_te - 0.02, zb + 0.040), (y_le + 0.18, zb + 0.020),
            (y_le + 0.06, zb + 0.004), (y_le + 0.01, zb)]
    if lod >= 2:
        prof = [prof[0], prof[3], prof[4], prof[5], prof[7], prof[9]]
    prism(bm, prof, "x", -w, w)
    for s in (-1.0, 1.0):
        ep = [(y_le - 0.03, zb - 0.045), (y_te + 0.015, zb - 0.025), (y_te + 0.03, zb + 0.13), (y_le + 0.06, zb + 0.095)]
        prism(bm, ep, "x", s * w - 0.007 if s > 0 else s * w - 0.007, s * w + 0.007)
    plane = [v.co.copy() for v in bm.verts]  # plane and end plates (the necks stand on the deck by design)
    # swan necks: up from the deck, over and onto the plane's top surface
    base = Vector((1.66, deck_z - 0.012))
    pts = [base, Vector((1.74, deck_z + 0.07)), Vector((1.84, 0.985)), Vector((1.93, 1.06)), Vector((2.03, 1.083)),
           Vector((2.11, 1.065)), Vector((2.15, zb + 0.050))]
    n = {0: 11, 1: 8, 2: 3, 3: 2}[lod]
    path = []  # Bezier through pts
    for i in range(n + 1):
        t = i / n
        q = pts[:]
        while len(q) > 1:
            q = [q[j].lerp(q[j + 1], t) for j in range(len(q) - 1)]
        path.append(q[0])
    widths = [0.085 - 0.035 * (i / n) for i in range(n + 1)]
    for s in (-1.0, 1.0):
        sweep(bm, path, widths, 0.032, s * 0.34)
    return plane


def tail_panel(bm, bvh, lod):
    """One solid, flat dark panel on the lower tail (z 0.215-0.60, between the light bar and the tray lip), cast onto the
    tail so it follows the bumper. No cut-outs: the exhaust tips stand out of it. Square
    ends; the lower corners are chamfered in plan so every cell has a hit (no ragged edge)."""
    nu, nz = [36, 18, 8, 4][lod], [16, 8, 3, 2][lod]
    z0, z1 = 0.215, 0.60
    P, miss = [], 0
    for i in range(nu + 1):
        u = 2.0 * i / nu - 1.0
        col = []
        for j in range(nz + 1):
            z = z0 + (z1 - z0) * j / nz
            hw = 0.70
            win = 0.03 if abs(u * hw) < 0.2 and z > 0.5 else 0.012  # wider over the exhaust tips: the rim of their holes
            hs = [cast(bvh, (u * hw, 5.0, z + win * q), (0, -1, 0), 0.004) for q in (-1.0, -0.5, 0.0, 0.5, 1.0)]
            hs = [q for q in hs if q]  # the outermost hit of a small window, so a ledge between two rows is covered
            h = max(hs, key=lambda q: q[0].y) if hs else None
            miss += h is None
            col.append(h[0] if h else None)
        P.append(col)
    print("[reshape] lod%d tail panel missing hits: %d" % (lod, miss))
    grid_faces(bm, P, lambda i, j: True, Vector((0, 1, 0)), 0.3)


def splitter(bm, pts, lod):
    """Plate under the nose that follows the bumper's plan outline (pts: x, front y of the body at that x), 3.5 cm proud
    of it and 20 cm deep, (no end fences: they read as a stepped second layer)."""
    if lod >= 2:  # fewer outline points
        step = (len(pts) - 1) / [1, 1, 6, 4][lod]
        pts = [pts[int(round(i * step))] for i in range([1, 1, 6, 4][lod] + 1)]
    front = [(x, y - 0.035) for x, y in pts]
    back = [(x, y + 0.165) for x, y in pts]
    prism(bm, front + back[::-1], "z", 0.098, 0.112)


def sharpen(bm, edges):
    for e in edges:
        if e is not None:
            e.smooth = False


POD = {"x0": 0.90, "x1": 1.075, "yr": -0.60, "zc": 0.84, "hz": 0.034, "depth": 0.085}


def pod_outline(s, lod):
    """The rear rim of the mirror pod (x, z, u): an ellipse whose points are spaced evenly by normal direction (equal
    normal steps all round keep the paint-noise gate), a little taller at the outer end (u = +1)."""
    n = {0: 20, 1: 12, 2: 8}[lod]
    xc, hx = (POD["x0"] + POD["x1"]) / 2, (POD["x1"] - POD["x0"]) / 2
    out = []
    for k in range(n):
        a = 2 * math.pi * k / n
        c, si = math.cos(a), math.sin(a)
        hz = POD["hz"] * (1.0 + 0.1 * c)
        q = math.sqrt((hx * c) ** 2 + (hz * si) ** 2)
        out.append((s * (xc + hx * hx * c / q), POD["zc"] + hz * hz * si / q, hx * c / q))
    return out


def mirror_shell(bm, s, lod):
    """Paint housing of the mirror pod: rings from the open rear rim forward to a blunt elliptical nose (rings spaced by
    profile angle, smooth, closed by a fan at the nose). The rear opening is closed by mirror_back and mirror_glass."""
    ol = pod_outline(s, lod)
    xc = s * (POD["x0"] + POD["x1"]) / 2
    angs = {0: (0, 10, 25, 40, 55, 68, 80), 1: (0, 30, 55, 80), 2: (0, 45, 80)}[lod]
    rings = []
    for g in angs:
        f, t = math.cos(math.radians(g)), math.sin(math.radians(g))
        rings.append([bm.verts.new((xc + (x - xc) * f, POD["yr"] - POD["depth"] * t * (1.0 - 0.15 * u),
                                    POD["zc"] + (z - POD["zc"]) * f)) for x, z, u in ol])
    n = len(ol)
    fs = []
    for r0, r1 in zip(rings, rings[1:]):
        fs += [bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k])) for k in range(n)]
    tip = bm.verts.new((xc, POD["yr"] - POD["depth"], POD["zc"]))  # a fan, not an n-gon: symmetric neighbours at the nose
    fs += [bm.faces.new((rings[-1][k], rings[-1][(k + 1) % n], tip)) for k in range(n)]
    for f in fs:  # open at the rear: face outward from a point inside the pod
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - Vector((xc, POD["yr"] - POD["depth"] * 0.3, POD["zc"]))) < 0:
            f.normal_flip()


def mirror_back(bm, s, lod):
    """The dark bezel closing the pod's rear opening (faces the driver, +y)."""
    f = bm.faces.new([bm.verts.new((x, POD["yr"], z)) for x, z, u in pod_outline(s, lod)])
    f.normal_update()
    if f.normal.y < 0:
        f.normal_flip()


def mirror_glass(bm, s, lod):
    """The mirror face, inset from the bezel edge and 1.5 mm proud of it."""
    xc = s * (POD["x0"] + POD["x1"]) / 2
    f = bm.faces.new([bm.verts.new((xc + (x - xc) * 0.86, POD["yr"] + 0.0015, POD["zc"] + (z - POD["zc"]) * 0.8))
                      for x, z, u in pod_outline(s, lod)])
    f.normal_update()
    if f.normal.y < 0:
        f.normal_flip()


def mirror_stalk(bm, s, root_z, lod):
    """A thin aero stalk from the door shoulder, up and out under the pod's inner end (a lens section, chord along y)."""
    pts = [Vector((0.80, root_z - 0.01)), Vector((0.86, root_z + 0.012)), Vector((0.90, POD["zc"] - 0.045)),
           Vector((0.94, POD["zc"] - 0.012))]
    n = {0: 6, 1: 3, 2: 1}[lod]
    m = {0: 6, 1: 4, 2: 4}[lod]
    rings = []
    for i in range(n + 1):
        t = i / n
        q = pts[:]
        while len(q) > 1:
            q = [q[j].lerp(q[j + 1], t) for j in range(len(q) - 1)]
        chord, th = 0.034 - 0.008 * t, 0.011 - 0.002 * t
        y0 = POD["yr"] - 0.04
        rings.append([bm.verts.new((s * q[0].x,
                                    y0 + 0.5 * chord * math.cos(2 * math.pi * k / m),
                                    q[0].y + 0.5 * th * math.sin(2 * math.pi * k / m))) for k in range(m)])
    fs = []
    for r0, r1 in zip(rings, rings[1:]):
        fs += [bm.faces.new((r0[k], r0[(k + 1) % m], r1[(k + 1) % m], r1[k])) for k in range(m)]
    caps = [bm.faces.new(rings[0][::-1]), bm.faces.new(rings[-1])]
    bmesh.ops.recalc_face_normals(bm, faces=fs + caps)
    sharpen(bm, [e for f in caps for e in f.edges])


# ---------------------------------------------------------------- wheels

def revolve(bm, c, s, prof, segs, crease=None, facets=False):
    """Closed (u, r) profile spun around the wheel axis; u is distance outward from the wheel centre. crease (degrees):
    profile corners that turn more than this get sharp ring edges (for smooth shading); facets: the edges along the
    profile are sharp too (a hex nut)."""
    rings = []
    for u, r in prof:
        rings.append([bm.verts.new(c + Vector((s * u, r * math.cos(2 * math.pi * k / segs), r * math.sin(2 * math.pi * k / segs))))
                      for k in range(segs)])
    fs = []
    for j in range(len(prof)):
        a, b = rings[j], rings[(j + 1) % len(prof)]
        fs += [bm.faces.new((a[k], a[(k + 1) % segs], b[(k + 1) % segs], b[k])) for k in range(segs)]
    bmesh.ops.recalc_face_normals(bm, faces=fs)
    if crease is not None:
        m = len(prof)
        for j in range(m):
            d0 = Vector(prof[j]) - Vector(prof[j - 1])
            d1 = Vector(prof[(j + 1) % m]) - Vector(prof[j])
            if d0.length > 0 and d1.length > 0 and math.degrees(d0.angle(d1)) > crease:
                sharpen(bm, [bm.edges.get((rings[j][k], rings[j][(k + 1) % segs])) for k in range(segs)])
    if facets:
        sharpen(bm, [bm.edges.get((rings[j][k], rings[(j + 1) % len(prof)][k])) for j in range(len(prof)) for k in range(segs)])


def puck(bm, c, s, u0, u1, r, segs):
    lo = [bm.verts.new(c + Vector((s * u0, r * math.cos(2 * math.pi * k / segs), r * math.sin(2 * math.pi * k / segs)))) for k in range(segs)]
    hi = [bm.verts.new(c + Vector((s * u1, r * math.cos(2 * math.pi * k / segs), r * math.sin(2 * math.pi * k / segs)))) for k in range(segs)]
    fs = [bm.faces.new(lo[::-1]), bm.faces.new(hi)]
    fs += [bm.faces.new((lo[k], lo[(k + 1) % segs], hi[(k + 1) % segs], hi[k])) for k in range(segs)]
    bmesh.ops.recalc_face_normals(bm, faces=fs)


def spoke(bm, c, s, a0, a1, r0, r1, f0, f1, w0, w1, d0, d1, steps, hexa):
    """One tapered, bevelled spoke from the hub (r0, angle a0, face height f0) to the barrel; the face is the outer side."""
    rings = []
    for i in range(steps + 1):
        t = i / steps
        r, a, f = r0 + (r1 - r0) * t, a0 + (a1 - a0) * t, f0 + (f1 - f0) * t
        w, d = w0 + (w1 - w0) * t, d0 + (d1 - d0) * t
        er = Vector((0, math.cos(a), math.sin(a)))
        et = Vector((0, -math.sin(a), math.cos(a)))
        if hexa:  # crowned face, rounded shoulders, narrower back: smooth shaded, the two back corners sharp
            sec = [(-w / 2, -d * 0.45), (-w * 0.42, -d * 0.1), (-w * 0.2, 0.0), (w * 0.2, 0.0), (w * 0.42, -d * 0.1),
                   (w / 2, -d * 0.45), (w * 0.3, -d), (-w * 0.3, -d)]
        else:
            sec = [(-w / 2, 0.0), (w / 2, 0.0), (w / 2, -d), (-w / 2, -d)]
        rings.append([bm.verts.new(c + er * r + et * tau + Vector((s * (f + dl), 0, 0))) for tau, dl in sec])
    m = len(rings[0])
    fs = []
    for r0_, r1_ in zip(rings, rings[1:]):
        fs += [bm.faces.new((r0_[k], r0_[(k + 1) % m], r1_[(k + 1) % m], r1_[k])) for k in range(m)]
    caps = [bm.faces.new(rings[0][::-1]), bm.faces.new(rings[-1])]
    bmesh.ops.recalc_face_normals(bm, faces=fs + caps)
    if hexa:
        sharpen(bm, [e for f in caps for e in f.edges])
        sharpen(bm, [bm.edges.get((r0_[k], r1_[k])) for r0_, r1_ in zip(rings, rings[1:]) for k in (6, 7)])


def rim_lod0(ob, c, s, R, hw, m_rim):
    """The LOD0 rim, smooth shaded with sharp creases: a separate machined lip ring, a barrel with a drop-centre ridge
    seen through the spokes, five V pairs of crowned spokes, a stepped hub, five lug bolts on a 66 mm circle and a
    centre-lock nut with a cap."""
    Rb = R - 0.015
    lip = [(hw - 0.008, R + 0.0005), (hw + 0.0005, R - 0.005), (hw + 0.0005, R - 0.021), (hw - 0.008, R - 0.025)]
    add_part(ob, lambda b: revolve(b, c, s, lip, 64, crease=50), m_rim, (0.85, 0.85, 0.85, 1.0), smooth=True)
    barrel = [(hw - 0.008, R - 0.002), (hw - 0.008, R - 0.023), (hw - 0.026, Rb - 0.007), (0.1 * hw, Rb - 0.007),
              (0.0, Rb - 0.013), (-0.5 * hw, Rb - 0.013), (-0.6 * hw, Rb - 0.007), (-hw + 0.016, Rb - 0.006),
              (-hw, R - 0.005), (-hw + 0.016, Rb), (hw - 0.020, Rb)]
    add_part(ob, lambda b: revolve(b, c, s, barrel, 64, crease=50), m_rim, (0.2, 0.2, 0.2, 1.0), smooth=True)
    hub = [(hw - 0.078, 0.004), (hw - 0.078, 0.057), (hw - 0.056, 0.057), (hw - 0.053, 0.050), (hw - 0.046, 0.046),
           (hw - 0.046, 0.004)]
    add_part(ob, lambda b: revolve(b, c, s, hub, 36, crease=50), m_rim, (0.62, 0.62, 0.62, 1.0), smooth=True)

    def spokes(b):
        for i in range(5):
            th = 2 * math.pi * i / 5 + 0.3
            for sg in (-1.0, 1.0):
                spoke(b, c, s, th + sg * 0.07, th + sg * 0.20, 0.040, Rb - 0.003, hw - 0.056, hw - 0.024, 0.030, 0.016,
                      0.017, 0.011, 6, True)
    add_part(ob, spokes, m_rim, (0.6, 0.6, 0.6, 1.0), smooth=True)

    def bolts(b):
        bolt = [(hw - 0.047, 0.0072), (hw - 0.040, 0.0072), (hw - 0.0375, 0.0045), (hw - 0.0375, 0.0006), (hw - 0.047, 0.0006)]
        for i in range(5):
            a = 2 * math.pi * i / 5 + 0.3 + math.pi / 5
            revolve(b, c + Vector((0, 0.033 * math.cos(a), 0.033 * math.sin(a))), s, bolt, 8, crease=50)
    add_part(ob, bolts, m_rim, (0.85, 0.85, 0.85, 1.0), smooth=True)
    nut = [(hw - 0.047, 0.020), (hw - 0.032, 0.020), (hw - 0.030, 0.017), (hw - 0.030, 0.004), (hw - 0.047, 0.004)]
    add_part(ob, lambda b: revolve(b, c, s, nut, 6, crease=30, facets=True), m_rim, (0.9, 0.9, 0.9, 1.0), smooth=True)
    cap = [(hw - 0.031, 0.013), (hw - 0.024, 0.012), (hw - 0.022, 0.006), (hw - 0.031, 0.001)]
    add_part(ob, lambda b: revolve(b, c, s, cap, 16, crease=50), m_rim, (0.35, 0.35, 0.35, 1.0), smooth=True)


def reshape_wheel(ob, lod):
    """LOD0/1 carry the rim on M_Rim. LOD2 has one M_Tire surface (rim included): the faces inside the bead radius are the
    old rim, they go and the new rim joins M_Tire, so the design does not pop at the LOD switch. LOD3 wheels are a blob."""
    me = ob.data
    names = [m.name if m else "" for m in me.materials]
    if lod >= 3:
        return 0
    m_rim = "M_Rim" if "M_Rim" in names else "M_Tire"
    ri = names.index(m_rim)
    c = ob.matrix_world.translation.copy()
    s = 1.0 if c.x > 0 else -1.0
    if m_rim == "M_Rim":
        old = [p for p in me.polygons if p.material_index == ri]
    else:
        old = [p for p in me.polygons if max(math.hypot(me.vertices[v].co.y, me.vertices[v].co.z) for v in p.vertices) <= 0.263]
    R = hw = 0.0
    for p in old:
        for vi in p.vertices:
            v = me.vertices[vi].co
            R = max(R, math.hypot(v.y, v.z))
            hw = max(hw, abs(v.x))
    kill = {p.index for p in old}
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index in kill], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me)
    bm.free()
    if lod == 0:
        rim_lod0(ob, c, s, R, hw, m_rim)
        return R
    segs, hubsegs = {1: (24, 12), 2: (10, 0)}[lod]
    Rb = R - 0.015
    barrel = [(hw, R), (hw - 0.014, R), (hw - 0.022, Rb), (-hw + 0.016, Rb), (-hw, R - 0.004), (-hw + 0.016, Rb - 0.006),
              (hw - 0.026, Rb - 0.006), (hw, R - 0.024)]
    if lod == 1:
        barrel = [barrel[i] for i in (0, 2, 3, 4, 5, 6)]
    elif lod == 2:
        barrel = [barrel[i] for i in (0, 4, 5, 6)]
    add_part(ob, lambda b: revolve(b, c, s, barrel, segs), m_rim, (0.2, 0.2, 0.2, 1.0))

    if lod == 1:
        add_part(ob, lambda b: puck(b, c, s, hw - 0.078, hw - 0.054, 0.056, hubsegs), m_rim, (0.62, 0.62, 0.62, 1.0))

    def spokes(b):
        r1 = Rb - 0.003
        for i in range(5):
            th = 2 * math.pi * i / 5 + 0.3
            for sg in ((-1.0, 1.0) if lod < 2 else (1.0,)):  # LOD2: one flat spoke per V, a budget
                spoke(b, c, s, th + sg * 0.07, th + sg * 0.20, 0.040, r1, hw - 0.056, hw - 0.024, 0.030, 0.016,
                      0.017, 0.011, {1: 2, 2: 1}[lod], False)
    add_part(ob, spokes, m_rim, (0.42, 0.42, 0.42, 1.0))
    return R


# ---------------------------------------------------------------- driver

def reshape(o, lod):
    body, trim = o["body"], o["trim"]
    # the shark fin on the rear deck, the triangle diffuser shards, the strake needles at the front corners, the stalk mirrors
    k = delete_verts(body, lambda v: abs(v.x) < 0.0145 and v.z > 0.965 and v.y > 0.45)
    k += delete_islands(trim, lambda mn, mx: mx.x - mn.x < 0.025 and mn.y > 1.0 and mx.y < 2.1 and mn.z > 0.85 and mx.z < 1.06
                        and abs(mn.x) < 0.02 and abs(mx.x) < 0.02)
    k += delete_islands(trim, lambda mn, mx: mx.x - mn.x < 0.03 and mn.y > 1.8 and mx.y < 2.2 and mn.z > 0.2 and mx.z < 0.45
                        and 0.05 < abs((mn.x + mx.x) / 2) < 0.7)
    k += delete_islands(trim, lambda mn, mx: mx.x - mn.x < 0.02 and 0.9 < abs((mn.x + mx.x) / 2) < 0.95 and mn.y > -1.96
                        and mx.y < -1.76 and mn.z > 0.33 and mx.z < 0.45)
    k += delete_islands(trim, lambda mn, mx: min(abs(mn.x), abs(mx.x)) > 0.69 and max(abs(mn.x), abs(mx.x)) < 1.09
                        and max(abs(mn.x), abs(mx.x)) > 0.85 and mn.y > -0.72 and mx.y < -0.56 and mn.z > 0.74 and mx.z < 0.96)
    k += delete_verts(trim, lambda v: abs(v.x) > 0.88 and -2.0 < v.y < -1.7 and 0.33 < v.z < 0.53)
    k += delete_islands(trim, lambda mn, mx: mx.z - mn.z < 0.04 and 0.48 < mn.z and mx.z < 0.53 and mn.y > 2.0 and mx.y < 2.15
                        and 0.64 < min(abs(mn.x), abs(mx.x)) and max(abs(mn.x), abs(mx.x)) < 0.83)  # old rear side reflector rods
    if "lights_front" in o:  # the detached white slash at each end of the blade
        k += delete_islands(o["lights_front"], lambda mn, mx: 0.805 < min(abs(mn.x), abs(mx.x)) and max(abs(mn.x), abs(mx.x)) < 0.83
                            and mn.z > 0.5 and mx.z < 0.61 and mn.y < -1.6)
        k += delete_islands(o["lights_front"], lambda mn, mx: 0.785 < min(abs(mn.x), abs(mx.x)) and max(abs(mn.x), abs(mx.x)) < 0.806
                            and mn.z > 0.6 and mx.z < 0.63 and mn.y < -1.6)  # the detached last blade quad beyond the gap
    if "exhaust" in o:  # the old mirror glass is chrome in the exhaust node
        k += delete_islands(o["exhaust"], lambda mn, mx: min(abs(mn.x), abs(mx.x)) > 0.85 and mn.y > -0.7 and mx.y < -0.5
                            and mn.z > 0.8 and mx.z < 1.0)
    print("[reshape] fin, shard, needle and mirror verts removed:", k)
    smooth_region(body, bumper_weight)
    smooth_region(body, hood_weight, iters=120)
    for name in WARPED:
        if name in o:
            warp_mesh(o[name])
    smooth_normals(body)
    if lod == 0:  # LOD1+ have triangles too large for a fit to help (sawtooth at the sill, noise 4 -> 18): they keep smooth_normals
        fit_normals(body, PATCHES)
        fit_normals(body, (lowdoor_weight,), degree=2)
        fit_normals(body, (hood_weight,), degree=2)  # the coarse bonnet facets mirrored as a dark trapezoid
    for name in ("exhaust_tip_0", "exhaust_tip_1"):
        if name in bpy.data.objects:
            bpy.data.objects[name].location = warp(bpy.data.objects[name].location)
    bpy.context.view_layer.update()
    bvh = union_bvh([body, trim])
    bvh_rear = union_bvh([body, trim, o["underbody"]] if "underbody" in o else [body, trim])
    trim_names = [m.name if m else "" for m in trim.data.materials]
    carbon = "M_Carbon" if "M_Carbon" in trim_names else "M_Trim"
    col = WHITE if carbon == "M_Carbon" else DARK
    low = [body.matrix_world @ v.co for v in body.data.vertices] + [trim.matrix_world @ v.co for v in trim.data.vertices]
    if "underbody" in o:
        low += [o["underbody"].matrix_world @ v.co for v in o["underbody"].data.vertices]
    low = [v for v in low if v.z < 0.35]
    xm = max(abs(v.x) for v in low if v.y < -1.95)
    outline = []
    for x in frange(-xm, xm, 0.1):
        ys = [v.y for v in low if abs(v.x - x) < 0.06]
        if ys:
            outline.append((x, min(ys)))
    deck = [v.z for v in (body.matrix_world @ w.co for w in body.data.vertices) if 1.6 < v.y < 1.9 and abs(v.x - 0.34) < 0.05]
    deck_z = max(deck) if deck else 0.87
    print("[reshape] lod%d splitter outline %d points, deck z at the necks %.3f" % (lod, len(outline), deck_z))
    plane = []
    add_part(trim, lambda b: plane.extend(rear_wing(b, lod, deck_z)), carbon, col)
    gap = min(v.z - (cast(bvh, (v.x, v.y, 3.0), (0, 0, -1)) or (Vector((0, 0, 0)),))[0].z for v in plane) + PROUD
    print("[reshape] lod%d wing plane and end plates clear the paint by %.3f m" % (lod, gap))
    assert gap >= 0.03, "wing runs into the deck"
    # the flat discs inside the exhaust tips (trim) are not the tail surface: the panel must not climb onto them
    bvh_tail = union_bvh([body, trim], skip=lambda c: abs(c.x) < 0.2 and c.y > 2.23 and 0.42 < c.z < 0.58)
    add_part(trim, lambda b: tail_panel(b, bvh_tail, lod), "M_Trim", DARK)
    # no diffuser strakes: any row of fins on the tail read as black teeth under the bumper (owner review 2026-12-11)
    add_part(trim, lambda b: splitter(b, outline, lod), carbon, col)
    for s in (-1.0, 1.0):  # mirror pods on thin stalks: paint housing, dark bezel, glass face, satin black stalk
        h = bvh.ray_cast(Vector((s * 0.80, POD["yr"] - 0.04, 2.0)), Vector((0, 0, -1)), 5.0)[0]
        if lod < 3:
            add_part(body, lambda b: mirror_shell(b, s, lod), "M_Paint", WHITE, smooth=True)
            add_part(trim, lambda b: mirror_back(b, s, lod), "M_Trim", DARK)
            add_part(trim, lambda b: mirror_stalk(b, s, h.z if h else 0.74, lod), "M_Trim", DARK, smooth=True)
            if lod < 2 and "glass" in o:
                add_part(o["glass"], lambda b: mirror_glass(b, s, lod), "M_Glass")
    if lod <= 1:
        add_part(trim, lambda b: hood_louvres(b, bvh), "M_Trim", DARK)
    if "lights_front" in o:
        lf = [o["lights_front"].matrix_world @ v.co for v in o["lights_front"].data.vertices]
        xmn = min(abs(v.x) for v in lf)  # the blade's inner end
        inner = [v for v in lf if abs(v.x) < xmn + 0.008]
        if inner:
            z_edge = sum(v.z for v in inner) / len(inner)
            x_edge = sum(abs(v.x) for v in inner) / len(inner)
            print("[reshape] blade joins at x %.3f z %.3f" % (x_edge, z_edge))
            add_part(o["lights_front"], lambda b: blade_centre(b, bvh, z_edge, x_edge), "M_LightFront")
    for w in ("wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR"):
        if w in o:
            print("[reshape] %s rim radius %.3f" % (w, reshape_wheel(o[w], lod)))
    return True


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    lods = [int(a) for a in argv] or [0, 1, 2, 3]
    cfg = json.load(open(os.path.join(ROOT, "assets_src", "pipeline", "vehicle_configs", CAR + ".json"), encoding="utf-8"))
    for lod in lods:
        path = os.path.join(ROOT, "game", "assets", "vehicles", CAR, "%s_lod%d.glb" % (CAR, lod))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=path)
        o = {ob.name: ob for ob in bpy.data.objects if ob.type == "MESH"}
        if o["body"].get("reshape") == 1:
            print("[reshape] skip lod%d: already applied" % lod)
            continue
        if o["body"].get("sig") != 1:
            print("[reshape] lod%d: run apply_signatures first" % lod)
            continue
        print("[reshape] %s lod%d nodes %s" % (CAR, lod, sorted(o)))
        reshape(o, lod)
        o["body"]["reshape"] = 1
        bpy.ops.object.select_all(action="DESELECT")
        for ob in bpy.data.objects:
            ob.select_set(True)
        bpy.ops.export_scene.gltf(
            filepath=path, export_format="GLB", use_selection=True, export_copyright=cfg["copyright"],
            export_materials="EXPORT", export_extras=True, export_apply=False, export_yup=True,
            export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        )
        print("[reshape] wrote", path)


main()
