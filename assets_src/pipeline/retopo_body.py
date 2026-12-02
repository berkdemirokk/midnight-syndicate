"""Retopologises the paint panels of a licensed car body (Blender 5.3, background) into an even triangle mesh on the
original surface and writes a derived source GLB for prepare_vehicle.py. Called by rebuild_vehicles.py through the
config's "deform" step: {"script": "retopo_body.py", "preset": <name below>, "from": <source glb>} with source_file =
the derived GLB. Source and result are CC BY 4.0 (vinish.dev), "modified".

  blender -b --factory-startup -P assets_src/pipeline/retopo_body.py -- <preset> <source.glb> <out.glb>

Why (docs/design/TENKO_R_REFLECTIONS.md): the Tenko R body has long sliver triangles and fans round the headlight
recess and the wheel arches; smooth normals on them show as triangular light patches in the clear coat.
Method: isotropic remeshing restricted to the paint faces (split long edges, collapse short ones, flip toward even
triangles, tangential relaxation, every moved vertex projected back onto the original paint surface). Panel seams stay
exact: every vertex on a paint border (gaps, stripes, other materials) and on a crease sharper than feature_deg is
locked. Only the listed paint material changes; every other face, the material slots, the objects and their names,
and the corner normals of the other faces are written back unchanged. The run fails when the new surface strays more
than max_dev_mm from the source surface (both directions, measured on vertices and edge midpoints).
"""
import math
import sys
import time

import bmesh
import bpy
from mathutils import Vector
from mathutils.geometry import closest_point_on_tri
from mathutils.bvhtree import BVHTree

PRESETS = {
    # Tenko R (noctra_sable): the white paint and the orange stripes (their border stays where it is).
    "tenko": {"object": "Body", "materials": ["Paint_Track_White", "Paint_Track_Orange"], "feature_deg": 30.0, "flip_deg": 8.0,
              # the hood brow under the stripes (a 2 cm crease with a W notch): kept as modelled, remeshed it shows jaggies
              "keep_boxes": [[[-0.40, -1.49, 0.58], [0.40, -1.41, 0.70]]],
              "passes": 6, "length_scale": 1.2, "collapse_dev_mm": 0.4, "repair_mm": 1.5, "max_dev_mm": 3.0},
}


FLAT_M = 2e-5  # 0.02 mm
SLIVER = 8.0  # longest edge over height: above this a face normal says nothing about the surface


BOXES = []  # the preset's keep_boxes (source axes): vertices inside stay as modelled


def kept(v):
    return any(all(lo[i] <= v.co[i] <= hi[i] for i in range(3)) for lo, hi in BOXES)


def is_paint(f, paint_idx):
    return f.material_index in paint_idx


def aspect(f):
    es = [e.calc_length() for e in f.edges]
    m = max(es)
    return m * m / max(2.0 * f.calc_area(), 1e-12)


def locked_set(bm, paint_idx, feature_cos):
    lock = set()
    for v in bm.verts:
        fs = v.link_faces
        if kept(v):
            lock.add(v)
            continue
        if not fs or not all(is_paint(f, paint_idx) for f in fs):
            if any(is_paint(f, paint_idx) for f in fs):
                lock.add(v)
            continue
        if len({f.material_index for f in fs}) > 1:  # a border between two paints (stripe edge)
            lock.add(v)
            continue
        for e in v.link_edges:
            if len(e.link_faces) != 2:
                lock.add(v)  # open border (a seam to another primitive) or non-manifold
                break
            a, b = e.link_faces
            if a.normal.dot(b.normal) < feature_cos and aspect(a) < SLIVER and aspect(b) < SLIVER:
                lock.add(v)
                break
    return lock


def inner_edges(bm, paint_idx):
    """Edges between two paint faces of the same paint: the ones the remesh may split, collapse or flip."""
    return [e for e in bm.edges if len(e.link_faces) == 2 and all(is_paint(f, paint_idx) for f in e.link_faces)
            and e.link_faces[0].material_index == e.link_faces[1].material_index]


def split_long(bm, paint_idx, hi):
    long_e = [e for e in inner_edges(bm, paint_idx) if e.calc_length() > hi and not (kept(e.verts[0]) and kept(e.verts[1]))]
    if not long_e:
        return 0
    bmesh.ops.subdivide_edges(bm, edges=long_e, cuts=1, use_grid_fill=False)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3 and is_paint(f, paint_idx)])
    return len(long_e)


def collapse_short(bm, paint_idx, lock, lo, hi, bvh, dev):
    cand = sorted((e for e in inner_edges(bm, paint_idx) if e.calc_length() < lo), key=lambda e: e.calc_length())
    done = 0
    for e in cand:
        if not e.is_valid:
            continue
        a, b = e.verts
        if a in lock and b in lock:
            continue
        if b in lock:
            a, b = b, a
        keep, gone = a, b  # the locked end (if any) stays where it is
        tree = bvh[e.link_faces[0].material_index]  # each paint projects onto its own surface (a stripe shell sits above the body)
        co = keep.co.copy() if keep in lock else (a.co + b.co) * 0.5
        if keep not in lock:
            hit = tree.find_nearest(co)
            if hit[0] is None:
                continue
            co = hit[0]
        na = {x.other_vert(a) for x in a.link_edges}
        nb = {x.other_vert(b) for x in b.link_edges}
        if len(na & nb) != 2:  # link condition: only the two opposite corners are shared
            continue
        if not all(is_paint(f, paint_idx) for f in gone.link_faces):
            continue
        ok = True
        for n in (na | nb) - {a, b}:
            if (n.co - co).length > hi:
                ok = False
                break
            hit = tree.find_nearest((n.co + co) * 0.5)
            if hit[0] is None or hit[3] > dev:
                ok = False
                break
        if not ok:
            continue
        fan = []
        for f in set(a.link_faces) | set(b.link_faces):
            if a in f.verts and b in f.verts:
                continue
            pts = [co if v in (a, b) else v.co for v in f.verts]
            n_new = (pts[1] - pts[0]).cross(pts[2] - pts[0])
            if n_new.length < 1e-12 or n_new.normalized().dot(f.normal) < 0.8:
                ok = False
                break
            fan.append(pts)
        if not ok:
            continue
        # the merged-away corner must stay on the new fan: a collapse may not cut a curved edge or a stripe tip
        olds = [gone.co] if keep in lock else [a.co, b.co]
        if any(min((q - closest_point_on_tri(q, *t[:3])).length for t in fan) > dev for q in olds):
            continue
        bmesh.ops.pointmerge(bm, verts=[a, b], merge_co=co, vert_target=keep)
        done += 1
    return done


def relax(bm, paint_idx, lock, bvh):
    moves = []
    for v in bm.verts:
        if v in lock or not v.link_faces or not all(is_paint(f, paint_idx) for f in v.link_faces):
            continue
        nb = [e.other_vert(v).co for e in v.link_edges]
        c = sum(nb, Vector()) / len(nb)
        d = c - v.co
        n = v.normal
        d -= n * d.dot(n)  # tangential only: the surface itself comes from the projection
        hit = bvh[v.link_faces[0].material_index].find_nearest(v.co + d * 0.5)
        if hit[0] is not None:
            moves.append((v, hit[0]))
    for v, co in moves:
        v.co = co
    return len(moves)


def deviation(bm_a, paint_idx, bvh_b):
    """Largest and 99th-percentile distance (m) from the paint vertices and edge midpoints of bm_a to bvh_b."""
    ds = []
    for e in bm_a.edges:
        if not any(is_paint(f, paint_idx) for f in e.link_faces):
            continue
        for p in (e.verts[0].co, (e.verts[0].co + e.verts[1].co) * 0.5):
            hit = bvh_b.find_nearest(p)
            ds.append((hit[3] if hit[0] is not None else 1.0, tuple(round(x, 3) for x in p)))
    ds.sort()
    return ds[-1][0], ds[int(len(ds) * 0.99)][0], ds[-1][1]


def paint_only(bm, paint_idx):
    c = bm.copy()
    bmesh.ops.delete(c, geom=[f for f in c.faces if not is_paint(f, paint_idx)], context="FACES")
    return c


def stats(bm, paint_idx):
    asp = []
    for f in bm.faces:
        if not is_paint(f, paint_idx):
            continue
        es = [e.calc_length() for e in f.edges]
        h = 2 * f.calc_area() / max(es) if max(es) > 0 else 0
        asp.append(max(es) / max(h, 1e-9))
    asp.sort()
    return len(asp), asp[len(asp) // 2], asp[int(len(asp) * 0.9)], asp[int(len(asp) * 0.99)], asp[-1]


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    preset, src, out = argv[0], argv[1], argv[2]
    p = PRESETS[preset]
    BOXES[:] = p.get("keep_boxes", [])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    ob = bpy.data.objects[p["object"]]
    me = ob.data
    names = [m.name if m else "" for m in me.materials]
    paint_idx = {i for i, n in enumerate(names) if n in p["materials"]}
    if len(paint_idx) != len(p["materials"]):
        raise SystemExit("retopo: %s lacks one of %s" % (p["object"], p["materials"]))

    bm = bmesh.new()
    bm.from_mesh(me)
    # the corner normals of every face go along as a loop layer: the other faces get theirs back unchanged
    nlay = bm.loops.layers.float_vector.new("src_n")
    cn = me.corner_normals
    for f in bm.faces:
        for lp in f.loops:
            lp[nlay] = cn[lp.index].vector
    pv = sorted({v for f in bm.faces if is_paint(f, paint_idx) for v in f.verts}, key=lambda v: v.index)  # fixed order: reproducible
    # glTF splits the paint at its UV seams: weld those copies, else every seam is an open border (locked slivers)
    bmesh.ops.remove_doubles(bm, verts=pv, dist=1e-5)
    bm.normal_update()
    src = {m: paint_only(bm, {m}) for m in paint_idx}
    bvh = {m: BVHTree.FromBMesh(b) for m, b in src.items()}
    before = stats(bm, paint_idx)
    lens = sorted(e.calc_length() for e in inner_edges(bm, paint_idx))
    L = lens[len(lens) // 2] * p["length_scale"]
    lo, hi = L * 0.8, L * 4.0 / 3.0
    fcos = math.cos(math.radians(p["feature_deg"]))
    flip_cos = math.cos(math.radians(p["flip_deg"]))
    dev = p["collapse_dev_mm"] / 1000.0
    print("RETOPO before faces %d aspect p50 %.1f p90 %.1f p99 %.1f max %.0f  target edge %.1f mm" % (before + (L * 1000,)))
    t0 = time.time()
    for i in range(p["passes"]):
        bm.normal_update()
        s = split_long(bm, paint_idx, hi)
        bm.normal_update()
        lock = locked_set(bm, paint_idx, fcos)
        c = collapse_short(bm, paint_idx, lock, lo, hi, bvh, dev)
        bm.normal_update()
        flip = []  # near-flat edges, and the long edge of a sliver unless it crosses a crease
        for e in inner_edges(bm, paint_idx):
            d = e.link_faces[0].normal.dot(e.link_faces[1].normal)
            if d >= flip_cos or (d >= fcos and max(aspect(e.link_faces[0]), aspect(e.link_faces[1])) >= SLIVER):
                if not (kept(e.verts[0]) or kept(e.verts[1])):
                    flip.append(e)
        bmesh.ops.beautify_fill(bm, faces=[f for f in bm.faces if is_paint(f, paint_idx)], edges=flip, method="ANGLE")
        bm.normal_update()
        lock = locked_set(bm, paint_idx, fcos)
        r = relax(bm, paint_idx, lock, bvh)
        print("RETOPO pass %d split %d collapse %d relax %d faces %d (%.0f s)" % (i, s, c, r, sum(1 for f in bm.faces if is_paint(f, paint_idx)), time.time() - t0))
    # repair: an edge that cuts a curve by more than repair_mm gets split, its new vertex on the source surface
    for _ in range(3):
        bad = []
        for e in inner_edges(bm, paint_idx):
            m = e.link_faces[0].material_index
            if kept(e.verts[0]) and kept(e.verts[1]):
                continue
            if bvh[m].find_nearest((e.verts[0].co + e.verts[1].co) * 0.5)[3] > p["repair_mm"] / 1000.0:
                bad.append(e)
        if not bad:
            break
        res = bmesh.ops.subdivide_edges(bm, edges=bad, cuts=1, use_grid_fill=False)
        for v in res["geom_inner"]:
            if isinstance(v, bmesh.types.BMVert) and v.link_faces:
                v.co = bvh[v.link_faces[0].material_index].find_nearest(v.co)[0]
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3 and is_paint(f, paint_idx)])
        print("RETOPO repair split %d" % len(bad))
    # zero-area triangles left where a split fell on a straight locked border: dissolve them
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=[e for e in bm.edges if any(is_paint(f, paint_idx) for f in e.link_faces)])
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3 and is_paint(f, paint_idx)])
    # a flat triangle on an open border (its third corner on the border line) cannot be flipped away: drop the face,
    # the corner then lies on the border within FLAT_M (no visible gap)
    flat = []
    for f in bm.faces:
        if not is_paint(f, paint_idx):
            continue
        e = max(f.edges, key=lambda x: x.calc_length())
        if e.is_boundary and 2.0 * f.calc_area() / max(e.calc_length(), 1e-12) < FLAT_M:
            flat.append(f)
    bmesh.ops.delete(bm, geom=flat, context="FACES_ONLY")
    print("RETOPO flat border faces dropped %d" % len(flat))
    bm.normal_update()
    after = stats(bm, paint_idx)
    print("RETOPO after faces %d aspect p50 %.1f p90 %.1f p99 %.1f max %.0f" % after)
    worst = 0.0
    for m in sorted(paint_idx):
        new_bm = paint_only(bm, {m})
        d_new = deviation(new_bm, {m}, bvh[m])
        d_src = deviation(src[m], {m}, BVHTree.FromBMesh(new_bm))
        new_bm.free()
        worst = max(worst, d_new[0], d_src[0])
        print("RETOPO deviation %s mm: new->source max %.2f p99 %.2f at %s | source->new max %.2f p99 %.2f at %s"
              % (names[m], d_new[0] * 1000, d_new[1] * 1000, d_new[2], d_src[0] * 1000, d_src[1] * 1000, d_src[2]))
    if worst * 1000 > p["max_dev_mm"]:
        raise SystemExit("retopo: surface deviation above %.1f mm" % p["max_dev_mm"])

    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(me)
    bm.free()
    for b in src.values():
        b.free()
    # corner normals: the stored source normal on the untouched faces; the welded vertex normal on the paint
    att = me.attributes["src_n"]
    vals = [Vector(d.vector) for d in att.data]
    vn = [Vector(v.normal) for v in me.vertices]
    normals = []
    for poly in me.polygons:
        paint = poly.material_index in paint_idx
        for li in poly.loop_indices:
            normals.append(vn[me.loops[li].vertex_index] if paint else vals[li])
    me.attributes.remove(att)
    me.normals_split_custom_set(normals)
    bbox = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    print("RETOPO body box min %s max %s" % (tuple(round(min(b[a] for b in bbox), 4) for a in range(3)),
                                            tuple(round(max(b[a] for b in bbox), 4) for a in range(3))))
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_apply=False)
    print("RETOPO %s -> %s" % (preset, out))


main()
