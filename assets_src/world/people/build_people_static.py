"""Static idle people for the Istanbul sidewalks: Quaternius CC0 characters (poly.pizza, Quaternius author) baked to one
pose, decimated to about 1.3k triangles, exported without skeleton or animation.

Source GLBs: assets_src/third_party/quaternius/poly_pizza/<name>/<name>.glb (each page shows CC0 1.0; see
ASSET_MANIFEST.json). Output: game/assets/world/props_people/<name>.glb.

Run headless:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b --factory-startup --python assets_src/world/people/build_people_static.py
"""
import os
import bpy

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
SRC = os.path.join(ROOT, "assets_src", "third_party", "quaternius", "poly_pizza")
OUT = os.path.join(ROOT, "game", "assets", "world", "props_people")
MODELS = ["business_man", "casual_character", "animated_woman", "beach_character"]
TARGET_TRIS = 800  ## was 1300: the High primitive budget (Taksim sunset)
IDLE_ACTIONS = ["CharacterArmature|Idle_Neutral", "CharacterArmature|Idle", "CharacterArmature|Idle_Gun"]


def _base_colour(mat):
    if mat is None:
        return (0.6, 0.6, 0.6, 1.0)
    if mat.use_nodes and "Principled BSDF" in mat.node_tree.nodes:
        c = mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
        return (c[0], c[1], c[2], 1.0)
    d = mat.diffuse_color
    return (d[0], d[1], d[2], 1.0)


def tri_count(objs, depsgraph):
    total = 0
    for o in objs:
        me = o.evaluated_get(depsgraph).to_mesh()
        me.calc_loop_triangles()
        total += len(me.loop_triangles)
        o.evaluated_get(depsgraph).to_mesh_clear()
    return total


for name in MODELS:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name, name + ".glb"))
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    action = next((bpy.data.actions[a] for a in IDLE_ACTIONS if a in bpy.data.actions), None)
    if action is None:
        action = bpy.data.actions[0]
    arm.animation_data_create()
    arm.animation_data.action = action
    bpy.context.scene.frame_set(int(action.frame_range[0]))
    depsgraph = bpy.context.evaluated_depsgraph_get()

    # Bake the idle pose into each part (armature modifier applied at this frame), keeping UVs and materials.
    baked = list(meshes)
    for m in meshes:
        bpy.ops.object.select_all(action="DESELECT")
        m.select_set(True)
        bpy.context.view_layer.objects.active = m
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
        for mod in [md for md in m.modifiers if md.type == "ARMATURE"]:
            bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(arm, do_unlink=True)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)

    depsgraph = bpy.context.evaluated_depsgraph_get()
    total = tri_count(baked, depsgraph)
    ratio = min(1.0, TARGET_TRIS / max(total, 1))
    for o in baked:
        if ratio < 1.0:
            mod = o.modifiers.new("Decimate", "DECIMATE")
            mod.ratio = ratio
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=mod.name)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    final = tri_count(baked, depsgraph)

    # One surface per character (one draw per MultiMesh cell): each part's flat material colour goes into a vertex colour
    # layer, then the parts are joined under a single vertex-colour material.
    for o in baked:
        me = o.data
        col = me.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
        for poly in me.polygons:
            c = _base_colour(me.materials[poly.material_index] if poly.material_index < len(me.materials) else None)
            for li in poly.loop_indices:
                col.data[li].color = c
    bpy.ops.object.select_all(action="DESELECT")
    for o in baked:
        o.select_set(True)
    bpy.context.view_layer.objects.active = baked[0]
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    body.data.materials.clear()
    body.data.materials.append(bpy.data.materials.new(name + "_vertex_colour"))

    # Stand on the origin: feet at y = 0.
    lo = min((body.matrix_world @ v.co).z for v in body.data.vertices)
    body.location.z -= lo

    os.makedirs(OUT, exist_ok=True)
    out_path = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", use_selection=True, export_apply=True)
    print("PEOPLE", name, "tris before", total, "after", final, "parts", len(baked), "surfaces 1 ->", out_path)
