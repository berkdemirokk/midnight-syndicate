"""Zebra surface check for a car GLB (Blender 5.3, Cycles CPU): glossy paint and horizontal stripes on the body mesh.
blender -b --factory-startup --python tools/zebra_check.py -- <car_lod0.glb> <out.png> keep|recompute|wire [front]
wire: black triangle edges on white (topology view). front: close camera on the hood, bumper and left front fender.
side: close camera square on the left door and rear flank (the garage overview's door band).
Prints corner-vs-face normal deviation percentiles. See docs/design/TENKO_R_REFLECTIONS.md."""
import bpy, sys, math, mathutils, bmesh
argv = sys.argv[sys.argv.index("--") + 1:]
src, out, mode = argv[0], argv[1], argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
body = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name.lower().startswith("body")]
for o in bpy.context.scene.objects:
    if o.type == "MESH" and o not in body:
        o.hide_render = True
mat = bpy.data.materials.new("zebra"); mat.use_nodes = True
nt = mat.node_tree; nt.nodes.clear()
outn = nt.nodes.new("ShaderNodeOutputMaterial"); g = nt.nodes.new("ShaderNodeBsdfGlossy"); g.inputs["Roughness"].default_value = 0.02
nt.links.new(g.outputs[0], outn.inputs[0])
if mode == "wire":
    wf = nt.nodes.new("ShaderNodeWireframe"); wf.use_pixel_size = True; wf.inputs[0].default_value = 1.0
    inv = nt.nodes.new("ShaderNodeInvert"); em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(wf.outputs[0], inv.inputs[1]); nt.links.new(inv.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], outn.inputs[0])
for o in body:
    me = o.data
    # numeric check: angle between stored corner normals and their face normal, and between corner normals that share a vertex position
    me.calc_loop_triangles() if hasattr(me, "calc_loop_triangles") else None
    cn = [mathutils.Vector(l.vector) for l in me.corner_normals] if hasattr(me, "corner_normals") else []
    dev = []
    for p in me.polygons:
        for li in p.loop_indices:
            if cn: dev.append(math.degrees(cn[li].angle(p.normal)) if cn[li].length > 0 else 0)
    dev.sort()
    print("BODY", o.name, "verts", len(me.vertices), "polys", len(me.polygons), "custom", me.has_custom_normals,
          "corner-vs-face deg p50 %.1f p90 %.1f p99 %.1f" % (dev[len(dev)//2], dev[int(len(dev)*.9)], dev[int(len(dev)*.99)]) if dev else "")
    if mode == "recompute":
        with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
        for p in me.polygons: p.use_smooth = True
    me.materials.clear(); me.materials.append(mat)
w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True
wn = w.node_tree; wn.nodes.clear()
tc = wn.nodes.new("ShaderNodeTexCoord"); sep = wn.nodes.new("ShaderNodeSeparateXYZ"); m = wn.nodes.new("ShaderNodeMath"); m.operation = "MULTIPLY"; m.inputs[1].default_value = 40.0
sn = wn.nodes.new("ShaderNodeMath"); sn.operation = "SINE"; gt = wn.nodes.new("ShaderNodeMath"); gt.operation = "GREATER_THAN"; gt.inputs[1].default_value = 0.0
bg = wn.nodes.new("ShaderNodeBackground"); wo = wn.nodes.new("ShaderNodeOutputWorld")
wn.links.new(tc.outputs["Generated"], sep.inputs[0]); wn.links.new(sep.outputs["Z"], m.inputs[0]); wn.links.new(m.outputs[0], sn.inputs[0])
wn.links.new(sn.outputs[0], gt.inputs[0]); wn.links.new(gt.outputs[0], bg.inputs["Color"]); wn.links.new(bg.outputs[0], wo.inputs[0])
scene = bpy.context.scene; scene.render.engine = "CYCLES"; scene.cycles.samples = 16; scene.cycles.device = "CPU"
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scene.collection.objects.link(cam); scene.camera = cam
view = argv[3] if len(argv) > 3 else ""
cam.data.lens = 45
cam.location = {"front": (-2.2, -4.4, 1.5), "side": (-4.2, 0.2, 1.0)}.get(view, (-3.0, -4.6, 1.6))
d = mathutils.Vector({"front": (0, -1.6, 0.45), "side": (0, 0.2, 0.55)}.get(view, (0, -0.6, 0.5))) - cam.location; cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
scene.render.resolution_x, scene.render.resolution_y = 1000, 650
scene.render.filepath = out
bpy.ops.render.render(write_still=True)
