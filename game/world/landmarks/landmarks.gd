class_name Landmarks
extends Node3D
## Original Ottoman neo-baroque waterfront mosque beside the Bogaz track, on the sea side: a quay over the water with a
## paved square and a domed prayer hall with two minarets. Scenery only: the quay and the hall have box colliders, and
## the quay starts at the seaside railing, so the road is never blocked. Built by assets_src/world/kit_landmarks.
## setup(track) places it; call it after add_child, with the track in the tree (track samples are world space).
## set_night(amount) switches the look: 0 day (pale stone, dark glass), 1 night (warm floodlight wash, glowing windows).

const DIR: String = "res://assets/world/kits/landmarks/"
const SHADER: Shader = preload("res://world/landmarks/landmark.gdshader")
## v2 kit (build_mosque_v2.py, 2026-12-07): real dome drum, set-in arched windows, fluted minarets. Its origin is the
## hall's own ground centre, so KIT_OFFSET puts the hall where the v1 kit had it, behind the quay edge.
const LOD_FILES: PackedStringArray = ["landmark_mosque_v2_lod0.glb", "landmark_mosque_v2_lod1.glb", "landmark_mosque_v2_lod2.glb"]
const KIT_OFFSET: Vector3 = Vector3(0.0, 0.0, -18.0)
## metres from the camera. LOD0 to 80 m (was 120): the v2 LOD0 is 30k tris and the Bogaz start grid sat inside 120 m
## (2026-12-08 draw_breakdown High grid: Landmarks 30k + FarScenery 24k against a ~40k share).
const LOD_RANGES: Array = [[0.0, 80.0], [80.0, 320.0], [320.0, 1400.0]]
const PLACE_S_M: float = 300.0  ## metres along the racing line: the straight with open water on the left
const EDGE_LAT_M: float = -13.0  ## lateral of the quay's landward edge: the seaside railing (sea side is negative)
const CC0_DIR: String = "res://assets/textures/cc0/"
const WORLD_LAYER: int = 1  ## buildings and static geometry, as Greenery and rain
const MIRROR_SKIP_BIT: int = 1 << 4  ## props layer: the planar mirror leaves it out (PlanarReflection.excluded_layers)
## mirror-only copy of LOD1: only the planar mirror's cull mask includes it. Not CarLod's bit 3: the car fill and rim
## lights see bit 3 (race_scene CAR_LIGHT_MASK), so a copy on bit 3 would be lit like a car.
const MIRROR_ONLY_BIT: int = 1 << 5
## Photo walls: a straight-on picture of one hall wall on a quad just in front of each of the four hall walls (and its
## night picture as glow map), when the picture is shipped. See docs/art/PHOTO_TEXTURE_PIPELINE.md.
const PHOTO_WALL: String = "res://assets/world/kits/photo_fronts/mosque_wall_01.jpg"
const PHOTO_WALL_NIGHT: String = "res://assets/world/kits/photo_fronts/mosque_wall_01_night.jpg"
const PHOTO_SHADER: Shader = preload("res://world/street_fronts/photo_facade.gdshader")
const HALL_HALF_M: float = 10.0
const WALL_TOP_M: float = 15.0
const PHOTO_OFF_M: float = 0.62  ## in front of the window surrounds (0.54 m proud of the glass)
const FOUNDATION_HALF_M: float = 14.8  ## just wider than the kit's 14.6 m plinth edge
const FOUNDATION_DEPTH_M: float = 1.6  ## from the plinth base down past the water plane at -1.2 m
const FOUNDATION_STEPS_M: float = 1.5  ## extra block on the road (+Z) side: the entrance steps reach 15.8 m from the hall centre, still open-bottomed
const PHOTO_END_M: float = 320.0  ## to the end of LOD1
const PHOTO_GLOW: float = 0.94
const HALL_CENTRE_LOCAL: Vector3 = Vector3(0.0, 8.0, -18.0)  ## local (Godot) centre of the prayer hall, at the walls' mid-height
const WARM: Color = Color(1.0, 0.74, 0.5)  ## about 3000 K warm-white flood (was sodium gold 1.0, 0.64, 0.3: the hall read flat orange, lead 2026-12-08)
const DOME_MATERIAL: String = "M_Dome"  ## the lathe-built domes, turret caps, pencil caps and the rib prisms on the dome
const CREASE_COS: float = 0.5  ## faces more than 60 degrees apart keep a hard edge (rib sides, the dome rim)
## Night level of a sunset race (RaceScene). The sunset bounce of a surface (look "bounce", shader bounce) is full there
## and falls to none by day (0) and at twice this level, where the floodlights carry the stone.
const BOUNCE_NIGHT: float = 0.3

## Surface name (glTF material name from the kit) -> look. glow is emission at night in units of the shader.
const MATERIALS: Dictionary = {
	"M_Stone": {"base": Color(0.92, 0.89, 0.83), "rough": 0.55, "metal": 0.0, "glow": 0.0, "flood": 1.5, "course": 0.0, "tex": "sandstone_blocks_05", "tile": 3.0, "tex_sat": 0.5, "glow_color": Color(1.0, 0.76, 0.5)},
	"M_Dome": {"base": Color(0.42, 0.5, 0.5), "rough": 0.35, "metal": 0.5, "glow": 0.0, "flood": 0.45, "glow_color": WARM},  ## a touch darker than the walls
	"M_Glass": {"base": Color(0.12, 0.15, 0.2), "rough": 0.15, "metal": 0.0, "glow": 2.6, "flood": 0.0, "glow_color": Color(1.0, 0.6, 0.24)},  ## the warmest, brightest accent
	"M_Lamp": {"base": Color(1.0, 0.88, 0.6), "rough": 0.3, "metal": 0.0, "glow": 6.0, "flood": 0.0, "glow_color": Color(1.0, 0.85, 0.55)},
	"M_Iron": {"base": Color(0.1, 0.1, 0.11), "rough": 0.4, "metal": 0.8, "glow": 0.0, "flood": 0.1, "glow_color": WARM},
	"M_Paving": {"tex": "large_sandstone_blocks_01", "tile": 3.0, "base": Color(0.8, 0.77, 0.72), "rough": 0.6, "metal": 0.0, "glow": 0.0, "flood": 0.25, "glow_color": WARM},
}

const STONE_MATERIAL: String = "M_Stone"
const STONE_SLICE_MAX_SPAN_M: float = 6.0  ## a triangle longer than this along the road goes to the whole-quay piece, not into a slice
const LOD0_CULL_AXIS_M: float = 10.0  ## m ahead of the camera: a point inside the view, to tell which side of each frustum plane is out
const STONE_SLICE_X: Array = [-20.0, -10.0, 0.0, 10.0, 20.0]  ## model-space x (along the road) where the LOD0 stone is cut: six slices, the hall in four of them

var placed_s: float = PLACE_S_M
## floodlight fall-off height (shader flood_height_m) and the share that reaches the top: the 25 m hall grazes from the
## base, a taller landmark (the 67 m tower) sets its own before setup styles the meshes
var flood_height_m: float = 12.0
var flood_floor: float = 0.3
## night level where the floodlight wash starts (shader flood_start): 0 keeps the old linear ramp (Galata), the mosque sets
## 0.5 in setup so at sunset (night 0.3) the sun alone lights its stone
var flood_start: float = 0.0
## Per-instance changes to MATERIALS (surface -> {key: value}) and to the shader's night values, set before the meshes are
## styled. The quay mosque sets its warm-white night in setup; the Galata tower keeps the table as it is.
var look: Dictionary = {}
var night_tint: Vector3 = Vector3(1.0, 0.8, 0.58)  ## shader night_tint (the shader's default)
var flood_ao: float = 1.0  ## shader flood_ao: power of the baked occlusion in the flood
var light_gain: float = 1.0  ## multiplies the night energy of the landmark's own lights
var light_colour: Color = WARM  ## the real flood lights
var _lod0: Array[MeshInstance3D] = []  ## the LOD0 meshes: the stone slices and the rest, shown together while the camera is inside LOD_RANGES[0]
var _lod0_on: bool = true
var _lod1_ref: MeshInstance3D = null  ## the LOD1 mesh whose box centre decides its range: LOD0 uses the same distance, so the two never show together or leave a hole
var _night: float = 1.0
var _materials: Dictionary = {}  ## surface name -> ShaderMaterial, one set per Landmarks
var _lights: Array[OmniLight3D] = []
var _photo: ShaderMaterial = null


func setup(track: Track) -> void:
	flood_start = 0.5
	# Final production (2026-12-14): the hall was one saturated yellow-orange glow at night. The flood colour 1.0, 0.76, 0.5
	# is an sRGB uniform (linear 1.0, 0.54, 0.21: sodium orange) on stone already tinted 1.0, 0.8, 0.58. Warm white now
	# (linear 1.0, 0.75, 0.48: slight amber), a steeper fall-off from the ground lights (12 m / 0.3 -> 8 m / 0.12) and the
	# baked occlusion to the power 1.6, so the arcade, the window reveals and the upper hall fall darker; amber windows stay.
	look = {
		# bounce (2026-12-14, sunset): shaded stone read 59, 57, 71 against the sunset, courses and arches lost; warm, so the blue shade goes to a neutral stone grey
		"M_Stone": {"glow_color": Color(1.0, 0.82, 0.61), "flood": 2.0, "bounce": Vector3(0.58, 0.57, 0.30)},  # flood 1.5 before: the squared occlusion and the faster fall-off take more than half of it back
		"M_Dome": {"glow_color": Color(1.0, 0.88, 0.72)},
		"M_Glass": {"glow_color": Color(1.0, 0.72, 0.42), "glow": 1.0, "lattice": 0.42},  # 2.6 of 1.0, 0.6, 0.24 clipped every window to yellow-white; 1.5 of 1.0, 0.78, 0.5 still read 255, 250, 211
		"M_Iron": {"glow_color": Color(1.0, 0.88, 0.72)},
		"M_Paving": {"glow_color": Color(1.0, 0.88, 0.72), "flood": 0.15}}  # 0.25: the quay steps clipped under the wall lights
	night_tint = Vector3(1.0, 0.93, 0.84)
	flood_height_m = 11.0
	flood_floor = 0.18
	light_gain = 0.52
	flood_ao = 1.6
	light_colour = Color(1.0, 0.87, 0.72)
	var c: Vector3 = track.get_point_at(placed_s)
	var t: Vector3 = track.get_tangent_at(placed_s)
	t.y = 0.0
	t = t.normalized()
	var r: Vector3 = t.cross(Vector3.UP)  ## right of the race direction, the Track convention (+X when driving -Z)
	global_transform = Transform3D(Basis(t, Vector3.UP, r), c + r * EDGE_LAT_M)
	for i: int in LOD_FILES.size():
		var root: Node3D = (load(DIR + LOD_FILES[i]) as PackedScene).instantiate() as Node3D
		add_child(root)
		root.position = KIT_OFFSET
		for mi: Node in root.find_children("*", "MeshInstance3D", true, false):
			_style(mi as MeshInstance3D, i)
	# no photo walls: they were cut for the v1 hall walls, the v2 kit carries its window relief in geometry
	_add_foundation()
	_add_collider()
	_add_lights()
	set_night(_night)


func _process(_delta: float) -> void:
	# The current camera (chase, replay, capture) must not draw the mirror-only copy; the mirror camera is not current.
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		cam.cull_mask &= ~MIRROR_ONLY_BIT
		if _lod1_ref != null and not _lod0.is_empty():
			var centre: Vector3 = _lod1_ref.global_transform * _lod1_ref.get_aabb().get_center()
			var near: bool = cam.global_position.distance_to(centre) < float(LOD_RANGES[0][1])
			if near != _lod0_on:
				_lod0_on = near
				for m: MeshInstance3D in _lod0:
					m.visible = near
			if near:
				_cull_lod0(cam)


## Draws each LOD0 piece only when its own oriented box is in the camera's view. The renderer culls with the box turned
## into a world-axis box: a slice of this hall, rotated against the Bogaz road, grew to 40 x 50 x 75 m and stayed "visible"
## while the camera passed beside it with every triangle behind the lens. A piece outside the view keeps casting its sun
## shadow (shadows-only), so the shadows on the quay do not change.
func _cull_lod0(cam: Camera3D) -> void:
	var planes: Array[Plane] = cam.get_frustum()
	var inside_pt: Vector3 = cam.global_position - cam.global_transform.basis.z * LOD0_CULL_AXIS_M
	var corners: PackedVector3Array = PackedVector3Array()
	corners.resize(8)
	for m: MeshInstance3D in _lod0:
		var box: AABB = m.get_aabb()
		var xf: Transform3D = m.global_transform
		for k: int in 8:
			corners[k] = xf * Vector3(box.position.x + (box.size.x if k & 1 else 0.0), box.position.y + (box.size.y if k & 2 else 0.0), box.position.z + (box.size.z if k & 4 else 0.0))
		var seen: bool = true
		for p: Plane in planes:
			var out_sign: float = 1.0 if p.distance_to(inside_pt) < 0.0 else -1.0  # the side of the plane the view is not on
			var all_out: bool = true
			for k: int in 8:
				if p.distance_to(corners[k]) * out_sign <= 0.0:
					all_out = false
					break
			if all_out:
				seen = false
				break
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if seen else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## 0 day, 1 night. Emission and the two OmniLights follow it.
func set_night(amount: float) -> void:
	_night = clampf(amount, 0.0, 1.0)
	for m: Variant in _materials.values():
		(m as ShaderMaterial).set_shader_parameter("night", _night)
		(m as ShaderMaterial).set_shader_parameter("bounce_level", bounce_level())
	if _photo != null:
		_photo.set_shader_parameter("night", _night * PHOTO_GLOW)
		_photo.set_shader_parameter("tint", Vector3(0.9, 0.78, 0.6).lerp(Vector3(0.72, 0.5, 0.26), _night))  # by day: the sandstone of the towers
	for l: OmniLight3D in _lights:
		l.visible = _night > 0.0
		l.light_energy = _light_energy(l.name)


## Share of the sunset bounce at the current night level: 1 at BOUNCE_NIGHT, 0 by day and from twice that level on.
func bounce_level() -> float:
	return clampf(1.0 - absf(_night - BOUNCE_NIGHT) / BOUNCE_NIGHT, 0.0, 1.0)


func _add_photo_walls() -> void:
	if not ResourceLoader.exists(PHOTO_WALL):
		return
	_photo = ShaderMaterial.new()
	_photo.shader = PHOTO_SHADER
	_photo.set_shader_parameter("albedo_tex", load(PHOTO_WALL))
	if ResourceLoader.exists(PHOTO_WALL_NIGHT):
		_photo.set_shader_parameter("night_tex", load(PHOTO_WALL_NIGHT))
	if ResourceLoader.exists(PHOTO_WALL.replace(".jpg", "_normal.png")):
		_photo.set_shader_parameter("normal_tex", load(PHOTO_WALL.replace(".jpg", "_normal.png")))
		_photo.set_shader_parameter("relief", 1.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(HALL_HALF_M * 2.0, WALL_TOP_M)
	quad.material = _photo
	for k: int in 4:  # road side, right, sea side, left
		var basis := Basis(Vector3.UP, float(k) * PI / 2.0)
		var wall := MeshInstance3D.new()
		wall.name = "PhotoWall%d" % k
		wall.mesh = quad
		wall.visibility_range_end = PHOTO_END_M
		add_child(wall)
		wall.transform = Transform3D(basis, Vector3(HALL_CENTRE_LOCAL.x, WALL_TOP_M / 2.0, HALL_CENTRE_LOCAL.z) + basis.z * (HALL_HALF_M + PHOTO_OFF_M))


## World position of the prayer hall centre (for cameras and tests).
func hall_centre() -> Vector3:
	return to_global(HALL_CENTRE_LOCAL)


func _style(mi: MeshInstance3D, lod: int) -> void:
	mi.mesh = smooth_dome_mesh(mi.mesh)  ## a new mesh for this instance only: the cached GLB stays as shipped
	mi.visibility_range_begin = float(LOD_RANGES[lod][0])
	mi.visibility_range_end = float(LOD_RANGES[lod][1])
	if lod < 2:
		mi.layers = (mi.layers & ~1) | MIRROR_SKIP_BIT  ## the wet-road mirror leaves LOD0 and LOD1 out (it draws LOD2)
	if lod == 0:
		_split_stone(mi)
	_apply_materials(mi)
	if lod == 1 and _lod1_ref == null:
		_lod1_ref = mi
	if lod == 2:
		## mirror-only copy of LOD2 for the LOD0 and LOD1 ranges: the blurred wet-road mirror needs no more (3k tris, not 11k)
		var mirror: MeshInstance3D = mi.duplicate() as MeshInstance3D
		mirror.layers = MIRROR_ONLY_BIT
		mirror.visibility_range_begin = 0.0
		mirror.visibility_range_end = float(LOD_RANGES[1][1])
		mirror.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.get_parent().add_child(mirror)


func _apply_materials(mi: MeshInstance3D) -> void:
	for i: int in mi.mesh.get_surface_count():
		var src: Material = mi.mesh.surface_get_material(i)
		var surface: String = src.resource_name if src != null else ""
		if not MATERIALS.has(surface):
			push_error("Landmarks: unknown surface material '%s' in %s" % [surface, mi.get_path()])
			continue
		mi.set_surface_override_material(i, _material(surface))


## LOD0 stone (17 432 of the hall's 21 676 triangles) in slices along the road: one mesh was drawn whole while only its
## far end (the quay) reached into the view, 21 700 triangles that showed nothing (Bogaz Low, 4.5 s after GO, camera
## beside the hall). Same vertices, same shader, same transform: the picture does not change, the renderer just culls
## the slices behind the camera. Every LOD0 mesh then switches by script from one distance (_process), as the LOD1 box does.
func _split_stone(mi: MeshInstance3D) -> void:
	var src: ArrayMesh = mi.mesh as ArrayMesh
	var stone: int = -1
	for i: int in src.get_surface_count():
		var mat: Material = src.surface_get_material(i)
		if mat != null and mat.resource_name == STONE_MATERIAL and src.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES:
			stone = i
	if stone < 0:
		return
	var arrays: Array = src.surface_get_arrays(stone)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		return
	var slices: Array[PackedInt32Array] = []
	for k: int in STONE_SLICE_X.size() + 2:
		slices.append(PackedInt32Array())  # the last one takes the long triangles (the quay deck): they would stretch every slice's box
	for t: int in range(0, idx.size(), 3):
		var x0: float = verts[idx[t]].x
		var x1: float = verts[idx[t + 1]].x
		var x2: float = verts[idx[t + 2]].x
		var k: int = STONE_SLICE_X.size() + 1
		if maxf(x0, maxf(x1, x2)) - minf(x0, minf(x1, x2)) <= STONE_SLICE_MAX_SPAN_M:
			k = 0
			while k < STONE_SLICE_X.size() and (x0 + x1 + x2) / 3.0 >= float(STONE_SLICE_X[k]):
				k += 1
		slices[k].append(idx[t])
		slices[k].append(idx[t + 1])
		slices[k].append(idx[t + 2])
	var rest := ArrayMesh.new()
	for i: int in src.get_surface_count():
		if i == stone:
			continue
		rest.add_surface_from_arrays(src.surface_get_primitive_type(i), src.surface_get_arrays(i))
		rest.surface_set_material(rest.get_surface_count() - 1, src.surface_get_material(i))
	var parent: Node = mi.get_parent()
	var n: int = 0
	for part: PackedInt32Array in slices:
		if part.is_empty():
			continue
		var piece := MeshInstance3D.new()
		piece.name = "%s_stone%d" % [mi.name, n]
		piece.mesh = _sub_mesh(arrays, part, src.surface_get_material(stone))
		piece.transform = mi.transform
		piece.layers = mi.layers
		piece.cast_shadow = mi.cast_shadow
		parent.add_child(piece)
		_apply_materials(piece)
		_lod0.append(piece)
		n += 1
	mi.mesh = rest
	_lod0.append(mi)
	# the whole LOD0 follows the script switch: no engine range, so the slices cannot drop out at different distances
	for m: MeshInstance3D in _lod0:
		m.visibility_range_begin = 0.0
		m.visibility_range_end = 0.0


## One mesh with the triangles of `tris` (indices into the surface arrays), vertices renumbered; every attribute kept.
static func _sub_mesh(arrays: Array, tris: PackedInt32Array, material: Material) -> ArrayMesh:
	var remap: Dictionary = {}
	var order := PackedInt32Array()
	var index := PackedInt32Array()
	for v: int in tris:
		if not remap.has(v):
			remap[v] = order.size()
			order.append(v)
		index.append(int(remap[v]))
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var vertex_count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		var a: Variant = arrays[slot]
		var width: int = 4 if slot == Mesh.ARRAY_TANGENT else 1
		if a == null or a.size() != vertex_count * width:
			continue
		var dst: Variant = a.duplicate()
		dst.resize(order.size() * width)
		for j: int in order.size():
			for w: int in width:
				dst[j * width + w] = a[order[j] * width + w]
		out[slot] = dst
	out[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	m.surface_set_material(0, material)
	return m


## The kit builds every triangle with its own vertices, so the dome's normals were the flat face normals (the facets
## read as panels). Same vertices, indices, surfaces and materials: only ARRAY_NORMAL of the DOME_MATERIAL surfaces
## changes, to the average of the faces that share the point and lie within CREASE_COS of this face.
## shortcut: a shared index takes its last corner's normal; the importer only shares corners with identical shipped normals
## (coplanar faces, same weld), so the result is the same; revisit if a kit ships pre-smoothed shared vertices.
static func smooth_dome_mesh(src: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i: int in src.get_surface_count():
		var arrays: Array = src.surface_get_arrays(i)
		var mat: Material = src.surface_get_material(i)
		var kind: int = src.surface_get_primitive_type(i)
		if mat != null and mat.resource_name == DOME_MATERIAL and kind == Mesh.PRIMITIVE_TRIANGLES:
			arrays[Mesh.ARRAY_NORMAL] = _smooth_normals(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX], arrays[Mesh.ARRAY_NORMAL])
		out.add_surface_from_arrays(kind, arrays)
		out.surface_set_material(i, mat)
	return out


static func _smooth_normals(verts: PackedVector3Array, index: Variant, shipped: PackedVector3Array) -> PackedVector3Array:
	var idx := PackedInt32Array()
	if index == null:
		idx.resize(verts.size())
		for k: int in verts.size():
			idx[k] = k
	else:
		idx = index
	var tris: int = idx.size() / 3
	var face_n := PackedVector3Array()  ## area-weighted face normals (cross product, length = twice the area)
	face_n.resize(tris)
	var touching: Dictionary = {}  ## welded position -> triangles that use it
	for t: int in tris:
		var a: Vector3 = verts[idx[3 * t]]
		face_n[t] = (verts[idx[3 * t + 1]] - a).cross(verts[idx[3 * t + 2]] - a)
		if face_n[t].dot(shipped[idx[3 * t]]) < 0.0:  ## face the way the shipped normal does (winding alone pointed them inward)
			face_n[t] = -face_n[t]
		for k: int in 3:
			var key: Vector3i = _weld_key(verts[idx[3 * t + k]])
			if not touching.has(key):
				touching[key] = []
			(touching[key] as Array).append(t)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for t: int in tris:
		var own: Vector3 = face_n[t].normalized()
		for k: int in 3:
			var sum := Vector3.ZERO
			for f: int in touching[_weld_key(verts[idx[3 * t + k]])]:
				if face_n[f].normalized().dot(own) >= CREASE_COS:
					sum += face_n[f]
			normals[idx[3 * t + k]] = sum.normalized() if not sum.is_zero_approx() else shipped[idx[3 * t + k]]  ## zero-area face: keep as shipped
	return normals


static func _weld_key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 10000.0), roundi(p.y * 10000.0), roundi(p.z * 10000.0))


func _material(surface: String) -> ShaderMaterial:
	if _materials.has(surface):
		return _materials[surface] as ShaderMaterial
	var p: Dictionary = (MATERIALS[surface] as Dictionary).duplicate()
	p.merge(look.get(surface, {}), true)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.resource_name = surface
	m.set_shader_parameter("base_color", p.base)
	m.set_shader_parameter("roughness", p.rough)
	m.set_shader_parameter("metallic", p.metal)
	m.set_shader_parameter("glow", p.glow)
	m.set_shader_parameter("flood", p.flood)
	m.set_shader_parameter("course_m", float(p.get("course", 0.0)))
	m.set_shader_parameter("lattice_m", float(p.get("lattice", 0.0)))
	m.set_shader_parameter("flood_height_m", flood_height_m)
	m.set_shader_parameter("flood_floor", flood_floor)
	m.set_shader_parameter("flood_start", flood_start)
	m.set_shader_parameter("flood_ao", flood_ao)
	m.set_shader_parameter("night_tint", night_tint)
	m.set_shader_parameter("tex_sat", float(p.get("tex_sat", 1.0)))
	if p.has("tex"):  # photo-based CC0 set (Poly Haven), projected in model space
		m.set_shader_parameter("albedo_tex", load(CC0_DIR + str(p.tex) + "/basecolor.jpg"))
		m.set_shader_parameter("rough_tex", load(CC0_DIR + str(p.tex) + "/roughness.jpg"))
		m.set_shader_parameter("tex_mix", 1.0)
		m.set_shader_parameter("tex_tile_m", float(p.tile))
	m.set_shader_parameter("glow_color", p.glow_color)
	m.set_shader_parameter("bounce", p.get("bounce", Vector3.ZERO))
	m.set_shader_parameter("bounce_level", bounce_level())
	m.set_shader_parameter("night", _night)
	_materials[surface] = m
	return m


## The v2 hall's plinth has no underside (bottom=False) and the kit has no quay, so the hall hovered over the water with a
## straight edge. A stone block from below the water plane (-1.2) up to the plinth's base closes it and meets the water.
func _add_foundation() -> void:
	var block := MeshInstance3D.new()
	block.name = "Foundation"
	var box := BoxMesh.new()
	box.size = Vector3(FOUNDATION_HALF_M * 2.0, FOUNDATION_DEPTH_M, FOUNDATION_HALF_M * 2.0 + FOUNDATION_STEPS_M)
	block.mesh = box
	block.set_surface_override_material(0, _material(STONE_MATERIAL))
	block.layers = MIRROR_SKIP_BIT  ## like LOD0/LOD1 (the wet-road mirror draws LOD2 only); tests tell it from the LOD0 stone by its name
	block.visibility_range_end = float(LOD_RANGES[2][1])  ## as far as the LOD2 hall, or it hovers again from 320 m
	block.position = Vector3(HALL_CENTRE_LOCAL.x, -FOUNDATION_DEPTH_M * 0.5, HALL_CENTRE_LOCAL.z + FOUNDATION_STEPS_M * 0.5)
	add_child(block)


## Two boxes: the quay (80 x 32 m, top at the kerb height 0.15 m) and the prayer hall. Nothing else blocks a car.
func _add_collider() -> void:
	var body := StaticBody3D.new()
	body.name = "Collider"
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	add_child(body)
	_box(body, Vector3(80.0, 1.75, 32.0), Vector3(0.0, -0.725, -16.0))
	_box(body, Vector3(20.0, 15.85, 20.0), Vector3(0.0, 8.075, -18.0))


func _box(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	body.add_child(cs)


## Two real lights in total: the road-side flood over the square and the sea-side flood on the back of the hall.
func _add_lights() -> void:
	_lights.append(_light("FrontFlood", Vector3(0.0, 9.0, -1.5), 46.0))  ## was (0, 6, -4): 2 m from the portico arches, burnt them out
	_lights.append(_light("SeaFlood", Vector3(0.0, 10.0, -36.0), 40.0))


func _light(light_name: String, at: Vector3, range_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = light_name
	l.position = at
	l.omni_range = range_m
	l.light_color = light_colour
	l.shadow_enabled = false
	add_child(l)
	return l


func _light_energy(light_name: String) -> float:
	var full: float = 0.95 if light_name == "FrontFlood" else 0.9  # 2.2 / 1.6 burnt the stone to white
	return full * _night * light_gain
