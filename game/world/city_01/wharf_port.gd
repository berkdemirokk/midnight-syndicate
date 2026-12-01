class_name WharfPort
extends Node3D
## Container terminal behind the Neon Wharf apron: a reclaimed concrete yard on the water side of the waterfront stretch, with a
## fenced edge, six-row container blocks (ridged 40 ft boxes tinted per instance), rubber-tyred gantries straddling the blocks,
## corrugated sheds at both ends, a row of full-size quay cranes at the sea edge, high-mast floodlights, a quay edge with coping,
## safety line and mooring bollards. All pieces are the kit in assets/world/kits/istanbul (assets_src/world/kit_harbour_wharf/
## build_port.py). Scenery only, no colliders: the yard lies beyond the apron's own railing. Placement reads the centre line JSON
## (arc length s, position, tangent, right), so it needs no Track node; the sea is on the left of the race direction (negative lateral).

const CENTRELINE: String = "res://assets/world/city_01/city_01_centerline.json"
const DIR: String = "res://assets/world/kits/istanbul/"
const S0: float = 1012.0  ## yard start, arc length m (the apron cranes and stacks of the layout stand at lateral -12 to -15, inside the yard's skirt)
const S1: float = 1392.0  ## yard end: past it the road sinks toward the underpass and below the water line
const LAT_IN: float = -17.0  ## slab landward edge, hidden under the apron
const LAT_EDGE: float = -58.0  ## quay edge
const LAT_FENCE: float = -19.0
const LAT_BLOCK0: float = -23.4  ## centre of the first container row
const ROW_PITCH: float = 2.75
const ROWS: int = 6
const LAT_RTG: float = -31.65  ## RTG centre: the middle of the six rows
const LAT_SHED: float = -33.0
const LAT_CRANE: float = -52.5
const LAT_MAST: float = -21.2  ## just inside the fence: the lamps light the container faces that look at the road
const CRANE_S: Array = [1088.0, 1166.0, 1244.0, 1322.0]
const CRANE_SCALE: float = 0.8
const MAST_S: Array = [1127.0, 1205.0, 1283.0]
const RTG_S: Array = [1132.0, 1252.0]
const SHED_A: Array = [1040.0, "a"]
const SHED_B: Array = [1368.0, "b"]
const BLOCK_START: float = 1074.0
const BLOCK_COLS: int = 3
const CONT_L: float = 12.5  ## container pitch along the quay
const BLOCK_GAP: float = 16.0
const SLAB_STEP: float = 8.0
const SLAB_DEPTH: float = 3.2
const SLAB_RANGE_M: float = 400.0
const SHOW_RADIUS_M: float = 430.0
const PALETTE: Array = [  ## weathered paint, multiplied into the near-white base (the day albedo scale of the terminal then takes it down)
	Color(0.78, 0.2, 0.12), Color(0.9, 0.62, 0.15), Color(0.12, 0.5, 0.5), Color(0.16, 0.32, 0.68), Color(0.92, 0.4, 0.1),
	Color(0.36, 0.5, 0.2), Color(0.62, 0.63, 0.65), Color(0.9, 0.88, 0.8), Color(0.5, 0.1, 0.14), Color(0.22, 0.4, 0.62)]
const WORLD_LAYER: int = 1
const MIRROR_SKIP_BIT: int = 1 << 4  ## props layer: the planar mirror leaves it out
const SEED: int = 20261201

var stats: Dictionary = {}
var _night: float = 0.0
var _low: bool = false
var _step_m: float = 2.0
var _centre: Array = []  ## [{s, pos, tangent, right}]
var _scenes: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _centre_pt: Vector3 = Vector3.ZERO
var _max_lat: float = -1e9  ## highest lateral any placement used (must stay on the sea side, negative)


func _ready() -> void:
	if "--no-port" in OS.get_cmdline_user_args():  # A/B for the frame budget captures
		return
	set_process(false)
	_low = Settings.get_preset_id() == "low"
	_night = _find_night()
	if not _load_centreline():
		push_warning("WharfPort: no centreline, nothing built")
		return
	_rng.seed = SEED
	_build_slab()
	_build_blocks()
	_centre_pt = _point((S0 + S1) * 0.5, -32.0)
	set_process(true)
	_place_prop("port_rtg", RTG_S, LAT_RTG, 1.0, Vector2(0.0, 130.0), Vector2(130.0, 380.0), false)
	_place_prop("port_sts", CRANE_S, LAT_CRANE, CRANE_SCALE, Vector2(0.0, 220.0), Vector2(220.0, 400.0), true)
	_place_prop("port_shed_" + String(SHED_A[1]), [SHED_A[0]], LAT_SHED, 1.0, Vector2(0.0, 150.0), Vector2(150.0, 400.0), false)
	_place_prop("port_shed_" + String(SHED_B[1]), [SHED_B[0]], LAT_SHED, 1.0, Vector2(0.0, 150.0), Vector2(150.0, 400.0), false)
	_place_masts()
	_place_row("port_fence", LAT_FENCE, 12.0, Vector2(0.0, 110.0), Vector2(110.0, 260.0), 0.0)
	_place_row("port_bollard", LAT_EDGE - 1.6, 12.0, Vector2(0.0, 70.0), Vector2(70.0, 220.0), 4.0)


## The whole yard is hidden while the camera is more than SHOW_RADIUS_M from its middle: on the start straight and downtown it
## costs no draw call at all (the per-mesh visibility ranges measure to a box 380 m long, not to the part nearest the camera).
## Checked every frame, not on a timer: the pre-race warm-up (RaceWarmup) moves the camera one route step per frame, and a
## 0.25 s poll left the yard hidden for the first views near it, so its mast-spot pipelines were not compiled before GO.
func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		visible = cam.global_position.distance_to(_centre_pt) < SHOW_RADIUS_M


func _find_night() -> float:
	var table: Dictionary = {"day": 0.0, "sunset": 0.5, "night": 1.0}
	var n: Node = get_parent()
	while n != null:  # the race scene's config wins: a bare City01 scene defaults to night
		var cfg: Variant = n.get("config")
		if cfg != null and cfg is Object and (cfg as Object).get("time_of_day") != null:
			return float(table.get(String((cfg as Object).get("time_of_day")), 0.0))
		n = n.get_parent()
	var own: Variant = get_parent().get("time_of_day") if get_parent() != null else null
	return float(table.get(String(own), 0.0)) if own != null else 0.0


func _load_centreline() -> bool:
	if not FileAccess.file_exists(CENTRELINE):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CENTRELINE))
	if not data is Dictionary or not (data as Dictionary).has("samples"):
		return false
	_step_m = float((data as Dictionary).get("sample_spacing_m", 2.0))
	for sm: Variant in (data as Dictionary)["samples"]:
		var d: Dictionary = sm
		var p: Array = d["pos"]
		var r: Array = d["right"]
		var t: Array = d["tangent"]
		_centre.append({"s": float(d["offset_m"]), "pos": Vector3(p[0], p[1], p[2]), "right": Vector3(r[0], r[1], r[2]), "tangent": Vector3(t[0], t[1], t[2])})
	return _centre.size() > 10


## Centre line frame at arc length s: position, flattened tangent, right.
func _at(s: float) -> Dictionary:
	var f: float = clampf(s / _step_m, 0.0, float(_centre.size() - 2))
	var i: int = int(floor(f))
	var k: float = f - float(i)
	var a: Dictionary = _centre[i]
	var b: Dictionary = _centre[i + 1]
	var t: Vector3 = ((a["tangent"] as Vector3).lerp(b["tangent"], k))
	t.y = 0.0
	t = t.normalized()
	var r: Vector3 = ((a["right"] as Vector3).lerp(b["right"], k))
	r.y = 0.0
	r = r.normalized()
	return {"pos": (a["pos"] as Vector3).lerp(b["pos"], k), "t": t, "r": r}


## World point at arc length s and lateral lat (negative = sea side), at the apron's height.
func _point(s: float, lat: float, dy: float = 0.12) -> Vector3:
	var f: Dictionary = _at(s)
	var p: Vector3 = f["pos"]
	_max_lat = maxf(_max_lat, lat)
	stats["max_lateral_m"] = _max_lat
	return p + (f["r"] as Vector3) * lat + Vector3(0.0, dy, 0.0)


func _basis(s: float, reverse: bool = false) -> Basis:
	var f: Dictionary = _at(s)
	var t: Vector3 = f["t"]
	var r: Vector3 = f["r"]
	if reverse:  # model +Z toward the sea (boom side): X = -tangent, Z = -right, still a proper rotation
		return Basis(-t, Vector3.UP, -r)
	return Basis(t, Vector3.UP, r)


# --- slab ------------------------------------------------------------------------------------------

func _build_slab() -> void:
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = int(ceil((S1 - S0) / SLAB_STEP))
	for i: int in n:
		var sa: float = S0 + float(i) * SLAB_STEP
		var sb: float = minf(S1, sa + SLAB_STEP)
		var a0: Vector3 = _point(sa, LAT_IN, 0.1)
		var a1: Vector3 = _point(sa, LAT_EDGE, 0.1)
		var b0: Vector3 = _point(sb, LAT_IN, 0.1)
		var b1: Vector3 = _point(sb, LAT_EDGE, 0.1)
		_quad(top, a0, b0, b1, a1, Vector3.UP)
		# quay face: from the edge down into the water
		var f0: Vector3 = a1 - Vector3(0.0, SLAB_DEPTH, 0.0)
		var f1: Vector3 = b1 - Vector3(0.0, SLAB_DEPTH, 0.0)
		var out: Vector3 = (_at(sa)["r"] as Vector3) * -1.0
		_quad(face, a1, b1, f1, f0, out)
		# coping strip, raised 0.18 m, 0.6 m wide
		var c0: Vector3 = _point(sa, LAT_EDGE + 0.6, 0.28)
		var c1: Vector3 = _point(sa, LAT_EDGE, 0.28)
		var d0: Vector3 = _point(sb, LAT_EDGE + 0.6, 0.28)
		var d1: Vector3 = _point(sb, LAT_EDGE, 0.28)
		_quad(trim, c0, d0, d1, c1, Vector3.UP)
		var in0: Vector3 = _point(sa, LAT_EDGE + 0.6, 0.1)
		var in1: Vector3 = _point(sb, LAT_EDGE + 0.6, 0.1)
		_quad(trim, in0, in1, d0, c0, _at(sa)["r"] as Vector3)
	# end walls of the slab, landward to the edge
	for end: float in [S0, S1]:
		var e0: Vector3 = _point(end, LAT_IN, 0.1)
		var e1: Vector3 = _point(end, LAT_EDGE, 0.1)
		var dir: Vector3 = (_at(end)["t"] as Vector3) * (-1.0 if end == S0 else 1.0)
		_quad(face, e0, e1, e1 - Vector3(0.0, SLAB_DEPTH, 0.0), e0 - Vector3(0.0, SLAB_DEPTH, 0.0), dir)
	var concrete: StandardMaterial3D = StandardMaterial3D.new()
	concrete.resource_name = "M_PortSlab"
	concrete.albedo_color = Color(0.78, 0.78, 0.76)
	concrete.albedo_texture = load("res://assets/textures/cc0/brushed_concrete_03/basecolor.jpg") as Texture2D
	concrete.normal_enabled = true
	concrete.normal_texture = load("res://assets/textures/cc0/brushed_concrete_03/normal.jpg") as Texture2D
	concrete.roughness_texture = load("res://assets/textures/cc0/brushed_concrete_03/roughness.jpg") as Texture2D
	concrete.roughness = 1.0
	concrete.uv1_triplanar = true
	concrete.uv1_world_triplanar = true
	concrete.uv1_scale = Vector3.ONE / 5.0
	concrete.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var wall: StandardMaterial3D = concrete.duplicate() as StandardMaterial3D
	wall.albedo_color = Color(0.36, 0.37, 0.37)
	var kerb: StandardMaterial3D = StandardMaterial3D.new()
	kerb.resource_name = "M_PortCoping"
	kerb.albedo_color = Color(0.7, 0.68, 0.64)
	kerb.roughness = 0.8
	var yellow: StandardMaterial3D = StandardMaterial3D.new()
	yellow.albedo_color = Color(0.85, 0.7, 0.1)
	yellow.roughness = 0.7
	# coping and line share one mesh: the line is a separate surface through vertex colour
	_add(top.commit(), concrete, "YardSlab")
	_add(face.commit(), wall, "QuayFace")
	_add(trim.commit(), kerb, "QuayCoping")
	var line_mesh: ArrayMesh = _line_mesh()
	_add(line_mesh, yellow, "QuayLine")
	stats["slab_segments"] = n


func _line_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# aisle and yard-edge markings: a yellow line along the fence side, painted 0.25 m wide, 0.5 cm above the slab
	var n: int = int(ceil((S1 - S0) / SLAB_STEP))
	for i: int in n:
		var sa: float = S0 + float(i) * SLAB_STEP
		var sb: float = minf(S1, sa + SLAB_STEP)
		for lat: float in [LAT_EDGE + 1.4, LAT_FENCE - 1.6]:
			var a: Vector3 = _point(sa, lat, 0.106)
			var b: Vector3 = _point(sa, lat - 0.28, 0.106)
			var c: Vector3 = _point(sb, lat - 0.28, 0.106)
			var d: Vector3 = _point(sb, lat, 0.106)
			_quad(st, a, d, c, b, Vector3.UP)
	return st.commit()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	# Godot's front face is clockwise: wound so the front faces the given normal, regardless of the corner order
	var n: Vector3 = (b - a).cross(c - a)
	var pts: Array[Vector3] = [a, b, c, d]
	if n.dot(normal) > 0.0:
		pts = [d, c, b, a]
	st.set_normal(normal.normalized())
	for idx: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(pts[idx])


func _add(mesh: Mesh, mat: Material, node_name: String) -> void:
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.layers = WORLD_LAYER | MIRROR_SKIP_BIT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = SLAB_RANGE_M  # measured to the mesh centre: the 380 m slab is out of the start straight's frame
	add_child(mi)


# --- kit meshes ------------------------------------------------------------------------------------

## The kit GLB's mesh with every surface bound to the engine's material of that name (one shared copy per file).
func _kit_mesh(file: String) -> Mesh:
	if _scenes.has(file):
		return _scenes[file]
	var ps: PackedScene = load(DIR + file) as PackedScene
	if ps == null:
		push_warning("WharfPort: missing " + file)
		_scenes[file] = null
		return null
	var inst: Node = ps.instantiate()
	var mesh: ArrayMesh = null
	for mi: Node in inst.find_children("*", "MeshInstance3D", true, false):
		mesh = ((mi as MeshInstance3D).mesh as ArrayMesh).duplicate() as ArrayMesh
		break
	inst.free()
	if mesh != null:
		for i: int in mesh.get_surface_count():
			var src: Material = mesh.surface_get_material(i)
			mesh.surface_set_material(i, MaterialLibrary.get_material(src.resource_name if src != null else ""))
	_scenes[file] = mesh
	return mesh


## One MultiMeshInstance3D drawing `mesh` at the given transforms, visible between begin and end metres.
func _multimesh(node_name: String, mesh: Mesh, xfs: Array, colours: Array, vis_begin: float, vis_end: float) -> void:
	if mesh == null or xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i: int in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if mm.use_colors:
			mm.set_instance_color(i, colours[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.layers = WORLD_LAYER | MIRROR_SKIP_BIT
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_begin = vis_begin
	mmi.visibility_range_end = vis_end
	add_child(mmi)
	stats["multimeshes"] = int(stats.get("multimeshes", 0)) + 1


## LOD0 and LOD1 files of one prop placed at arc lengths on lateral lat. reverse: boom side toward the sea.
func _place_prop(id: String, s_list: Array, lat: float, size_k: float, near: Vector2, far: Vector2, reverse: bool) -> void:
	var xfs: Array = []
	for s: Variant in s_list:
		var b: Basis = _basis(float(s), reverse).scaled(Vector3.ONE * size_k)
		xfs.append(Transform3D(b, _point(float(s), lat, 0.1)))
	var lo: float = 0.55 if _low else 1.0
	_multimesh(id + "_near", _kit_mesh("prop_%s.glb" % id), xfs, [], near.x, near.y * lo)
	_multimesh(id + "_far", _kit_mesh("prop_%s_lod1.glb" % id), xfs, [], near.y * lo, far.y)
	stats[id] = s_list.size()


## Evenly spaced copies along the yard (fence panels, bollards): step m apart, an optional phase.
func _place_row(id: String, lat: float, step: float, near: Vector2, far: Vector2, phase: float) -> void:
	var xfs_near: Array = []
	var s: float = S0 + 6.0 + phase
	while s < S1 - 6.0:
		# a gap in the fence where each crane's rail and the yard gate are
		if id == "port_fence" and absf(fmod(s - S0, 96.0)) < 14.0:
			s += step
			continue
		var f: Dictionary = _at(s)
		var b := Basis(f["t"], Vector3.UP, f["r"])
		xfs_near.append(Transform3D(b, _point(s, lat, 0.1)))
		s += step
	var lo: float = 0.55 if _low else 1.0
	_multimesh(id + "_near", _kit_mesh("prop_%s.glb" % id), xfs_near, [], near.x, near.y * lo)
	_multimesh(id + "_far", _kit_mesh("prop_%s_lod1.glb" % id), xfs_near, [], near.y * lo, far.y)
	stats[id] = xfs_near.size()


# --- containers ------------------------------------------------------------------------------------

func _build_blocks() -> void:
	var near_mesh: Mesh = _kit_mesh("prop_port_container.glb")
	var far_mesh: Mesh = _kit_mesh("prop_port_container_lod1.glb")
	var s: float = BLOCK_START
	var blk: int = 0
	var total: int = 0
	var block_len: float = float(BLOCK_COLS) * CONT_L
	while s + block_len < S1 - 30.0:
		var xfs: Array = []
		var cols: Array = []
		var max_tier: int = 4 if _low else 5
		for r: int in ROWS:
			var lat: float = LAT_BLOCK0 - float(r) * ROW_PITCH
			for c: int in BLOCK_COLS:
				var sc: float = s + (float(c) + 0.5) * CONT_L
				var tiers: int = _rng.randi_range(2, max_tier)
				var tint: Color = PALETTE[_rng.randi() % PALETTE.size()]
				for t: int in tiers:
					if _rng.randf() < 0.07:
						continue
					var col: Color = tint if _rng.randf() < 0.55 else PALETTE[_rng.randi() % PALETTE.size()]
					col = Color(col.r * _rng.randf_range(0.8, 1.05), col.g * _rng.randf_range(0.8, 1.05), col.b * _rng.randf_range(0.8, 1.05))
					var f: Dictionary = _at(sc)
					var flip: float = PI if _rng.randf() < 0.5 else 0.0
					var b: Basis = Basis(f["t"], Vector3.UP, f["r"]).rotated(Vector3.UP, flip)
					xfs.append(Transform3D(b, _point(sc, lat, 0.1 + float(t) * 2.59)))
					cols.append(col)
		total += xfs.size()
		var lo: float = 0.55 if _low else 1.0
		_multimesh("blk%d_near" % blk, near_mesh, xfs, cols, 0.0, 70.0 * lo)
		_multimesh("blk%d_far" % blk, far_mesh, xfs, cols, 70.0 * lo, 380.0)
		blk += 1
		s += block_len + BLOCK_GAP
		if _low and blk % 2 == 1:
			s += block_len + BLOCK_GAP  # Low: every other block
	stats["blocks"] = blk
	stats["containers"] = total


# --- floodlights -----------------------------------------------------------------------------------

func _place_masts() -> void:
	var xfs: Array = []
	for s: Variant in MAST_S:
		xfs.append(Transform3D(_basis(float(s)), _point(float(s), LAT_MAST, 0.1)))
	_multimesh("masts", _kit_mesh("prop_harbour_lamp_highmast.glb"), xfs, [], 0.0, 380.0)
	if _night < 0.2:
		return
	for s: Variant in MAST_S:
		var sp := SpotLight3D.new()
		sp.name = "mast_light_%d" % int(s)
		sp.light_color = Color(0.85, 0.92, 1.0)
		sp.light_energy = 40.0 * _night
		sp.spot_range = 95.0
		sp.spot_angle = 68.0
		sp.shadow_enabled = false
		sp.light_cull_mask = WORLD_LAYER | MIRROR_SKIP_BIT
		add_child(sp)
		sp.global_position = _point(float(s), LAT_MAST, 27.0)
		sp.look_at(_point(float(s), LAT_MAST - 22.0, 2.0), Vector3.FORWARD)
	stats["mast_lights"] = MAST_S.size()
	_build_light_pools()


## The 8-per-mesh light limit of the Mobile renderer starves the big yard meshes of the mast spots, so each mast also paints its
## light with unshaded additive quads (the road lamps' glow_pool shader): a pool on the slab and a wash on the container faces.
func _build_light_pools() -> void:
	var shader: Shader = load("res://shaders/glow_pool.gdshader") as Shader
	var ground := ShaderMaterial.new()
	ground.shader = shader
	ground.set_shader_parameter("tint", Color(0.7, 0.82, 1.0))
	ground.set_shader_parameter("strength", 0.55 * _night)
	ground.set_shader_parameter("radius_m", 30.0)
	var wash := ShaderMaterial.new()
	wash.shader = shader
	wash.set_shader_parameter("tint", Color(0.8, 0.88, 1.0))
	wash.set_shader_parameter("strength", 0.38 * _night)
	wash.set_shader_parameter("radius_m", 20.0)
	wash.set_shader_parameter("vertical", true)
	var pool_mesh := PlaneMesh.new()
	pool_mesh.size = Vector2(60.0, 60.0)
	var wash_mesh := QuadMesh.new()
	wash_mesh.size = Vector2(40.0, 40.0)
	for s: Variant in MAST_S:
		var f: Dictionary = _at(float(s))
		var b := Basis(f["t"], Vector3.UP, f["r"])
		for spec: Array in [[pool_mesh, ground, _point(float(s), LAT_MAST - 12.0, 0.4), b], [wash_mesh, wash, _point(float(s), LAT_BLOCK0 + 1.4, 5.0), b]]:
			var mi := MeshInstance3D.new()
			mi.name = "mast_pool"
			mi.mesh = spec[0]
			mi.material_override = spec[1]
			mi.transform = Transform3D(spec[3], spec[2])
			mi.layers = WORLD_LAYER | MIRROR_SKIP_BIT
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
