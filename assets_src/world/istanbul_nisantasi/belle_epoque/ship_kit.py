"""Ship the Belle Epoque kit to the game as closed blocks that replace the old bld_ns_* first and second row.

Run:  blender -b -P ship_kit.py -- [--only=a1r]
Out:  game/assets/world/istanbul_nisantasi/kit/ns_<v>_{lod0,lod1,imp}.glb  (no embedded images; materials by name)
      game/assets/world/istanbul_nisantasi/kit/textures/*.png              (shared kit maps + per-variant impostor maps)
      game/assets/world/istanbul_nisantasi/kit/kit.json                    (variants, sizes, tris, budget check)
Origin and axes match the old blocks: centre of the facade at ground, front toward +Z in Godot (-Y in Blender),
the mass going back to -depth. Widths match the old blocks they replace (x scale of the 3 m bay grid, 0.89-1.03).
Materials per block are merged to 8 surfaces (SignBand and Metal_Painted go to M_Frame) to keep draws down.
"""
import bpy, bmesh, os, sys, json, math, shutil
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import ns_family as nf
import facade_kit as fk
import impostor_lod as il

REPO = fk.REPO
GAME_KIT = os.path.join(REPO, "game", "assets", "world", "istanbul_nisantasi", "kit")
GAME_TEX = os.path.join(GAME_KIT, "textures")
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ARG = dict(a[2:].split("=", 1) for a in argv if a.startswith("--") and "=" in a)

# old asset -> (bays, upper floors, seed, oriel bay, balcony floors, full-width balcony floor, tint, width, depth)
VARIANTS = {
    "a1r": (4, 5, 101, 1, (1,), None, "cream", 12.32, 15.26),
    "a2r": (4, 4, 102, None, (1, 3), 4, "ochre", 10.72, 14.61),
    "a3r": (5, 5, 103, 2, (2,), None, "grey", 13.92, 14.99),
    "a4r": (4, 4, 104, None, (1,), 4, "cream", 11.52, 14.76),
    "b1r": (6, 6, 105, 4, (1, 4), None, "cream", 17.66, 15.66),
    "b2r": (5, 5, 106, None, (2,), 5, "dark", 15.26, 14.66),
}
LOD0_MAX = 9500
MERGE = {"M_SignBand": "M_Frame", "M_Metal_Painted": "M_Frame"}
SHARED_TEX = ["ns_trim_basecolor.png", "ns_trim_normal.png", "ns_trim_orm.png", "ns_wall_basecolor.png",
              "ns_wall_normal.png", "ns_window_atlas_basecolor.png", "ns_window_atlas_emission.png", "ns_boutique_cards.png"]


def merge_materials(ob):
    me = ob.data
    names = [m.name for m in me.materials]
    idx = {n: i for i, n in enumerate(names)}
    for p in me.polygons:
        n = names[p.material_index]
        if n in MERGE and MERGE[n] in idx:
            p.material_index = idx[MERGE[n]]
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.material_slot_remove_unused()


def build(vid, spec, mats, lod):
    bays, floors, seed, oriel, balc, full, tint, width, depth = spec
    nf.set_lod(lod)
    m = nf.Mesh()
    w = bays * nf.BAY_W
    top = nf.block(m, -w / 2, bays, floors, seed, oriel, balc, full, depth=depth)
    ob = fk.to_object("ns_%s_lod%d" % (vid, lod), m, mats)
    fk.add_signs(ob, m, mats)
    fk.bake_vertex_colours(ob, m, fk.TINTS[tint])
    ob.scale = (width / w, 1, 1)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(scale=True)
    merge_materials(ob)
    nf.set_lod(0)
    return ob, top


def export(ob, path):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_apply=True,
                              export_image_format="NONE", export_vertex_color="ACTIVE")


def impostor_box(vid, lod0, width, depth, height):
    """Bake LOD0's facade onto a quad, then wrap a closed box: front and back carry the facade, the sides a squeezed
    copy, the roof a patch of the mansard. Opaque, 10 triangles."""
    s = max(width, height)
    res = 1024
    x0, z0 = -s / 2, height / 2 - s / 2
    uv = lambda x, z: ((x - x0) / s, (z - z0) / s)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    f = bm.faces.new([bm.verts.new((x, 0, z)) for x, z in ((-width / 2, 0), (width / 2, 0), (width / 2, height), (-width / 2, height))])
    for loop in f.loops:
        loop[uvl].uv = uv(loop.vert.co.x, loop.vert.co.z)
    me = bpy.data.meshes.new("q")
    bm.to_mesh(me)
    q = bpy.data.objects.new("q", me)
    bpy.context.scene.collection.objects.link(q)
    tmp = bpy.data.materials.new("bake_target")
    tmp.use_nodes = True
    me.materials.append(tmp)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 32
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
    dc = il.bake(q, lod0, "DIFFUSE", res, "Linear Rec.709")
    nrm = il.bake(q, lod0, "NORMAL", res, "Non-Color")
    em = il.bake(q, lod0, "EMIT", res, "Linear Rec.709")
    peak = max(1.0, float(np.percentile(em, 99.5)))
    base = os.path.join(GAME_TEX, "ns_%s_imp_" % vid)
    os.makedirs(GAME_TEX, exist_ok=True)
    il.save_png(il.to_srgb(dc), base + "basecolor.png")
    il.save_png(nrm, base + "normal.png")
    il.save_png(il.to_srgb(em / peak), base + "emission.png")
    bpy.data.objects.remove(q)
    # the box
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    hw, d, h = width / 2, depth, height
    u0, v0 = uv(-hw, 0)
    u1, v1 = uv(hw, h)
    roof = uv(0, h - 1.0)
    faces = [
        ([(-hw, 0, 0), (hw, 0, 0), (hw, 0, h), (-hw, 0, h)], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]),          # front
        ([(hw, d, 0), (-hw, d, 0), (-hw, d, h), (hw, d, h)], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]),          # back
        ([(-hw, d, 0), (-hw, 0, 0), (-hw, 0, h), (-hw, d, h)], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]),        # left
        ([(hw, 0, 0), (hw, d, 0), (hw, d, h), (hw, 0, h)], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]),            # right
        ([(-hw, 0, h), (hw, 0, h), (hw, d, h), (-hw, d, h)], [roof] * 4),                                         # roof
    ]
    for pts, uvs in faces:
        f = bm.faces.new([bm.verts.new(p) for p in pts])
        for loop, c in zip(f.loops, uvs):
            loop[uvl].uv = c
    me = bpy.data.meshes.new("ns_%s_imp" % vid)
    bm.to_mesh(me)
    box = bpy.data.objects.new("ns_%s_imp" % vid, me)
    bpy.context.scene.collection.objects.link(box)
    me.materials.append(bpy.data.materials.new("M_NS_Impostor"))
    export(box, os.path.join(GAME_KIT, "ns_%s_imp.glb" % vid))
    return {"emission_peak": round(peak, 2), "tris": 10}


def main():
    os.makedirs(GAME_TEX, exist_ok=True)
    for t in SHARED_TEX:
        shutil.copyfile(os.path.join(fk.TEX, t), os.path.join(GAME_TEX, t))
    only = ARG.get("only")
    rep = {"variants": {}, "lod0_max_tris": LOD0_MAX, "replaces": "bld_ns_<v> first and second row (s1r showroom, l1 kept)"}
    for vid, spec in VARIANTS.items():
        if only and vid != only:
            continue
        mats = il.fresh(True)
        ob0, top = build(vid, spec, mats, 0)
        t0 = fk.tris(ob0)
        export(ob0, os.path.join(GAME_KIT, "ns_%s_lod0.glb" % vid))
        ob1, _ = build(vid, spec, mats, 1)
        t1 = fk.tris(ob1)
        export(ob1, os.path.join(GAME_KIT, "ns_%s_lod1.glb" % vid))
        bpy.data.objects.remove(ob1)
        imp = impostor_box(vid, ob0, spec[7], spec[8], top)
        rep["variants"]["bld_ns_" + vid] = {"kit": "ns_" + vid, "width": spec[7], "depth": spec[8], "height": round(top, 2),
                                            "tint": spec[6], "lod0_tris": t0, "lod1_tris": t1, "lod1_ratio": round(t1 / t0, 3),
                                            "impostor": imp, "surfaces_lod0": len(ob0.data.materials)}
        print("[ship]", vid, rep["variants"]["bld_ns_" + vid])
        assert t0 <= LOD0_MAX and t1 <= 0.4 * t0, (vid, t0, t1)
    if not only:
        with open(os.path.join(GAME_KIT, "kit.json"), "w", newline="\n") as f:
            json.dump(rep, f, indent=1)


if __name__ == "__main__":
    main()
