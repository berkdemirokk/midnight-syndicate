"""Kagero (noctra_sable): original SubD body built from parameters (kagero.json), its own parts, 5-spoke wheels.
Writes the source GLB assets_src/pipeline/prepare_vehicle.py reads (noctra_sable config "build").
blender -b --factory-startup --python build_kagero.py -- <kagero.json> <out.glb> [report.json]"""
import json
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import body_engine as PB  # noqa: E402
import parts as PP  # noqa: E402
import kg2 as KP  # noqa: E402
import wheels as W  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
cfg_path, out_glb = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
cfg = json.load(open(cfg_path))
P = PB.Platform(cfg)
mats = PP.materials()

body = PB.build_cage(P)
PB.subdivide(body, cfg["subd_levels"])
wheel_pos = [tuple(w) for w in cfg["wheels"]]
lip, liner = PB.arches_with_lip(body, wheel_pos, cfg["arch"]["radius_pad"], cfg["arch"]["width"])
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True)
lip.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = "Body"
body.data.set_sharp_from_angle(angle=math.radians(40.0))  # the creased shoulder / rocker edge keep split normals
body.data.materials.clear()
body.data.materials.append(mats["M_Paint"])
liner.name = "Arch_Liner"
liner.data.materials.append(mats["Arch"])

surf = PP.Surface(body)  # intact body: every part is placed against it
glass = PP.split_glazing(body, cfg["glazing"], mats)
parts = KP.build_nose(surf, mats) + KP.build_sides(surf, P, mats) + KP.build_tail(surf, mats)
parts.append(KP.build_bonnet(surf, mats))
parts.append(KP.build_wing(surf, mats))
parts.append(KP.build_mirrors(surf, mats))
parts.append(KP.build_interior(P, mats))
parts += KP.build_dlo(glass, mats)
print("faces cut", KP.cut_all(body, surf))

fx, fw, fh = cfg["wheel_parts"]["front"]
rx, rw, rh = cfg["wheel_parts"]["rear"]
(_, fy, fr), (_, ry, rr) = cfg["wheels"][0], cfg["wheels"][2]
W.WHEELS.clear()
W.WHEELS.update({
    "wheel_FL": (fx, fy, fr, fw, fh, False), "wheel_FR": (-fx, fy, fr, fw, fh, False),
    "wheel_RL": (rx, ry, rr, rw, rh, True), "wheel_RR": (-rx, ry, rr, rw, rh, True),
})
wheels, brakes = W.build_all(mats)
for o in wheels + brakes:
    o.name = o.name[0].upper() + o.name[1:]  # Wheel_FL, Brake_FL: the names prepare_vehicle reads
    for p in o.data.polygons:
        p.use_smooth = True

objs = [o for o in bpy.data.objects if o.type == "MESH"]
for m in list(mats.values()):
    m.name = "S_" + m.name  # source names must not collide with the engine names prepare_vehicle creates
for o in objs:
    o.data.name = "src_" + o.name
tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
print("TRIS", json.dumps(tris), "total", sum(tris.values()))
os.makedirs(os.path.dirname(os.path.abspath(out_glb)), exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", use_selection=True, export_apply=True,
                          export_normals=True, export_materials="EXPORT")
print("SOURCE", out_glb, os.path.getsize(out_glb))
