"""Track preview from the race camera, rendered by Blender on the CPU (no GPU needed): a cloud review aid, NOT game evidence.

blender -b --factory-startup --python tools/track_preview.py -- <track> [s_m,s_m,...|auto:N] [out_dir] [WxH] [samples]

Builds the track the way CityBuilder lays it out, from shipped data only: the road GLB, every building instance of
<track>_layout.json (first and second row, each kit GLB imported once and placed as linked collection instances), the
layout's yaw and position (Godot Y-up -> Blender Z-up: (x, y, z) -> (x, -z, y), yaw about +Y -> about +Z). Materials are
the kit QA materials (render_istanbul.qa: textures hooked onto the M_ slots), a daylight sky and sun. The camera sits on
the centreline sample nearest each s offset, CAM_BACK_M behind and CAM_UP_M above, looking LOOK_M ahead: about the
chase camera. Engine shaders, lights, props, traffic and post are NOT reproduced: use it for massing, silhouette,
facade identity and street composition, never as a substitute for a capture-harness frame (CLAUDE.md).
Writes <out_dir>/<track>_s<offset>.png and a contact sheet <track>_sheet.png.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = "/home/user/midnight-syndicate"
_argv = sys.argv
sys.argv = ["x", "--", "noop"]
sys.path.insert(0, os.path.join(ROOT, "assets_src", "world", "kit_istanbul"))
import render_istanbul as ri  # noqa: E402
sys.argv = _argv

for mj in ("assets_src/world/kit_istanbul_modular/out/materials.json", "game/assets/world/yildirim/kit/materials.json", "game/assets/world/kits/istanbul/materials.json",
           "assets_src/world/kit_barcelona/out/materials.json"):
    p = os.path.join(ROOT, mj)
    if os.path.exists(p):
        for k, v in ri.jload(p)["materials"].items():
            ri.RECS.setdefault(k, v)
_abs = ri.abspath
ri.abspath = lambda rel: os.path.join(ROOT, rel) if rel.startswith("game/") else _abs(rel)

ARGS = _argv[_argv.index("--") + 1:]
TRACK = ARGS[0]
VIEWS = ARGS[1] if len(ARGS) > 1 else "auto:6"
OUT_DIR = ARGS[2] if len(ARGS) > 2 else os.path.join(ROOT, "evidence", "cloud_preview")
W, H = (int(v) for v in (ARGS[3] if len(ARGS) > 3 else "960x540").split("x"))
SAMPLES = int(ARGS[4]) if len(ARGS) > 4 else 16
CAM_BACK_M, CAM_UP_M, LOOK_M, LENS = 7.5, 2.4, 30.0, 22.0
WORLD = os.path.join(ROOT, "game", "assets", "world")


def g2b(p):
    return Vector((p[0], -p[2], p[1]))


def find_asset(asset):
    """The shipped GLB of a kit asset (layouts name assets_src paths; the game loads the shipped copy)."""
    for dp, _dn, fn in os.walk(WORLD):
        if asset + ".glb" in fn:
            return os.path.join(dp, asset + ".glb")
    return None


def import_once(path, cache, lib):
    if path in cache:
        return cache[path]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    col = bpy.data.collections.new(os.path.basename(path))
    lib.children.link(col)
    for o in new:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        col.objects.link(o)
        n = o.name
        if o.type == "MESH" and ((n.startswith("LOD") and n[3:4].isdigit() and n[3] != "0") or "colonly" in n
                                 or "_lod1" in n.lower() or "_lod2" in n.lower()):
            o.hide_render = True
        if o.type == "MESH":
            for s in o.material_slots:
                if s.material is not None:
                    s.material = ri.qa(s.material.name.split(".")[0])
    cache[path] = col
    return col


def main():
    sc = ri.setup(W, H, SAMPLES, sky=(0.35, 0.5, 0.8))
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = SAMPLES
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 3
    ri.sun(sc, 3.5)
    lib = bpy.data.collections.new("LIB")
    bpy.context.scene.collection.children.link(lib)
    lib.hide_render = True
    lay_layer = bpy.context.view_layer.layer_collection.children["LIB"]
    lay_layer.exclude = True

    road = os.path.join(WORLD, TRACK, TRACK + "_road.glb")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=road)
    for o in [o for o in bpy.data.objects if o not in before]:
        if "colonly" in o.name:
            o.hide_render = True
        elif o.type == "MESH":
            for s in o.material_slots:
                if s.material is not None:
                    s.material = ri.qa(s.material.name.split(".")[0])

    for extra in ("_hills.glb", "_marina.glb"):  # generated coast scenery (assets_src/world/tracks/coast_*.py), own materials
        path = os.path.join(WORLD, TRACK, TRACK + extra)
        if os.path.exists(path):
            bpy.ops.import_scene.gltf(filepath=path)
    layout = json.load(open(os.path.join(WORLD, TRACK, TRACK + "_layout.json"), encoding="utf-8"))
    cache, placed, missing = {}, 0, set()
    for it in layout["instances"]:
        if it.get("kind") not in ("building", "building_lod2_only") and not it.get("square"):
            continue
        if it.get("square") and it["kind"] == "prop":
            path = os.path.join(WORLD, "kits", "istanbul", os.path.basename(it["file"]))
        else:
            path = find_asset(it["asset"])
        if path is None:
            missing.add(it["asset"])
            continue
        col = import_once(path, cache, lib)
        inst = bpy.data.objects.new("I_" + it["asset"], None)
        inst.instance_type = "COLLECTION"
        inst.instance_collection = col
        inst.location = g2b(it["position"])
        inst.rotation_euler = (0.0, 0.0, float(it["yaw"]))
        bpy.context.scene.collection.objects.link(inst)
        placed += 1
    print("PREVIEW buildings placed", placed, "unique", len(cache), "missing", sorted(missing))

    centre = json.load(open(os.path.join(WORLD, TRACK, TRACK + "_centerline.json"), encoding="utf-8"))
    samples = centre["samples"]
    lap = float(centre.get("lap_length", samples[-1]["offset_m"]))
    if VIEWS.startswith("auto:"):
        n = int(VIEWS[5:])
        offs = [lap * (i + 0.5) / n for i in range(n)]
    else:
        offs = [float(v) for v in VIEWS.split(",")]
    os.makedirs(OUT_DIR, exist_ok=True)
    cam = bpy.data.objects.new("CAM", bpy.data.cameras.new("CAM"))
    cam.data.lens = LENS
    cam.data.clip_end = 2000.0
    bpy.context.scene.collection.objects.link(cam)
    sc.camera = cam
    shots = []
    for s in offs:
        smp = min(samples, key=lambda q: abs(float(q["offset_m"]) - s))
        p, t = g2b(smp["pos"]), g2b(smp["tangent"]).normalized()
        eye = p - t * CAM_BACK_M + Vector((0, 0, CAM_UP_M))
        tgt = p + t * LOOK_M + Vector((0, 0, 1.2))
        if os.environ.get("CAMS"):
            import json as _j
            e, t = _j.loads(os.environ["CAMS"])[offs.index(s)]
            eye, tgt = g2b(e), g2b(t)
        cam.location = eye
        cam.rotation_euler = (tgt - eye).to_track_quat("-Z", "Y").to_euler()
        path = os.path.join(OUT_DIR, "%s_s%04d.png" % (TRACK, int(s)))
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        shots.append(path)
        print("PREVIEW shot", path, flush=True)
    print("PREVIEW_JSON " + json.dumps({"track": TRACK, "shots": shots, "buildings": placed, "missing": sorted(missing)}))


main()
