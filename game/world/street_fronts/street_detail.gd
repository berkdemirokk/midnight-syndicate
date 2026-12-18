class_name StreetDetail
extends Node3D
## Real architecture above and beside the shop front of the photo rows (PhotoFronts): a roofscape that a painted
## roof band cannot give - rafter tails under the eave, chimney stacks with pots, gabled dormers, ridge finials and
## roof vents on pitched roofs; parapet walls with coping, water tanks, AC condensers and aerials on flat roofs.
## The pieces are the original Blender kit in assets_src/world/kit_istanbul_ext (shipped to
## assets/world/kits/istanbul/ext). All pieces of one 120 m cell are merged into one mesh with one material, so a
## cell costs one draw call, and the layer is near-field only (RANGE_HIGH_M / RANGE_LOW_M) and kept out of the wet
## road mirror, so the far street pays nothing. Placement is seeded from the house transform: a street always looks
## the same. PhotoFronts calls setup() after the rows are placed.

const DIR: String = "res://assets/world/kits/istanbul/ext/"
const SHADER: Shader = preload("res://world/street_fronts/street_detail.gdshader")
const CELL_M: float = 120.0
const RANGE_HIGH_M: float = 95.0
const RANGE_LOW_M: float = 38.0
const FADE_M: float = 8.0
const MIRROR_SKIP_BIT: int = 1 << 4  ## the planar wet-road mirror leaves this layer out (PlanarReflection.excluded_layers)
const NIGHT_GLOW: Dictionary = {"day": 0.0, "sunset": 0.45, "night": 1.0}
## The sloping roof of the photo house (PhotoFronts._house_mesh): front eave edge at z = -EAVE_M,
## fascia below the wall top, ridge at z = depth / 2 and y = top + rise.
const EAVE_M: float = 0.8
const FASCIA_M: float = 0.22

var placed: Dictionary = {}  ## kind -> instance count (tests, metrics)
var tris: Dictionary = {}  ## "near" -> merged triangles of the whole layer (tests, budget)
var cell_tris: Dictionary = {}  ## Vector2i -> triangles of that cell's merged mesh
var build_us: Dictionary = {"mesh": 0, "append": 0, "commit": 0, "node": 0}  ## devtools: where _build spends its time

var _cells: Dictionary = {}  ## Vector2i -> Array of [kind, Transform3D (world)]
var _meshes: Dictionary = {}  ## kind -> Mesh
var _mat: ShaderMaterial = null
var _low: bool = false


## shops: the PhotoFronts shop info entries: {"xf": Transform3D (street face at z 0 facing -Z),
## "w": width m, "top_m": wall top m, "rise_m": roof rise m, "depth_m": body depth m}.
func setup(shops: Array, time_of_day_id: String, low_preset: bool) -> void:
	_low = low_preset
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("night", float(NIGHT_GLOW.get(time_of_day_id, 0.0)))
	for shop: Dictionary in shops:
		_dress(shop)
	_build()


func _dress(shop: Dictionary) -> void:
	var xf: Transform3D = shop["xf"]
	var w: float = float(shop["w"])
	var top: float = float(shop.get("top_m", 0.0))
	if w < 3.0 or top < 4.5:
		return
	var rise: float = float(shop.get("rise_m", 0.0))
	var depth: float = float(shop.get("depth_m", 7.0))
	var face: Basis = xf.basis * Basis(Vector3.UP, PI)  # asset +Z (out of the wall) -> house -Z (the street)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(roundi(xf.origin.x * 4.0), roundi(xf.origin.y * 4.0), roundi(xf.origin.z * 4.0))) + 1201
	if rise <= 0.01:
		_flat_roof(xf, face, w, top, rng)
	else:
		_pitched_roof(xf, face, w, top, rise, depth, rng)
	if not bool(shop.get("no_podium", false)):  # glass towers: the stone bay ended in mid-air on the upper storeys
		_podium(xf, face, w, top, float(shop.get("shop_m", 0.0)))


## y of the front roof slope at house-space z (z = -EAVE_M at the eave, depth / 2 at the ridge).
static func slope_y(top: float, rise: float, depth: float, z: float) -> float:
	var z0: float = -EAVE_M
	var y0: float = top - FASCIA_M
	var z1: float = depth * 0.5
	var y1: float = top + rise
	return y0 + (y1 - y0) * clampf((z - z0) / maxf(z1 - z0, 0.01), 0.0, 1.0)


func _pitched_roof(xf: Transform3D, face: Basis, w: float, top: float, rise: float, depth: float, rng: RandomNumberGenerator) -> void:
	# Low keeps the silhouette only: sparse chimneys and ridge ornaments, no rafter tails, dormers or vents (the
	# launch peak on Bogaz Low had ~1.7k primitives of headroom).
	if not _low:
		var n: int = clampi(int(w / 1.4), 1, 10)
		for i: int in n:  # rafter tails under the eave
			var x: float = -w * 0.5 + (float(i) + 0.5) * w / float(n)
			_put("ist_eave_bracket", xf, face, Vector3(x, top - FASCIA_M - 0.02, -0.02))
	var z_ch: float = clampf(depth * 0.3, 0.8, depth * 0.45)
	if rng.randf() < (0.08 if _low else 0.22):
		var kind: String = "ist_chimney_a" if rng.randf() < 0.7 else "ist_chimney_b"
		var cx: float = rng.randf_range(-w * 0.5 + 0.8, w * 0.5 - 0.8)
		_put(kind, xf, face, Vector3(cx, slope_y(top, rise, depth, z_ch) - 0.16, z_ch))
	if rng.randf() < (0.03 if _low else 0.1):
		_put("ist_roof_vent", xf, face, Vector3(rng.randf_range(-w * 0.35, w * 0.35), slope_y(top, rise, depth, depth * 0.42) - 0.05, depth * 0.42))
	if rng.randf() < (0.08 if _low else 0.12):  # ridge ornaments at the gable ends
		for s: float in [-1.0, 1.0]:
			_put("ist_ridge_finial", xf, face, Vector3(s * (w * 0.5 - 0.35), slope_y(top, rise, depth, depth * 0.5 - 0.25) - 0.02, depth * 0.5 - 0.25))
	if _low:
		return
	if rng.randf() < 0.18 and w >= 4.6:
		var kind: String = "ist_dormer_a" if w >= 5.6 else "ist_dormer_b"
		var dx: float = rng.randf_range(-w * 0.25, w * 0.25) if kind == "ist_dormer_b" else 0.0
		# small and low on the slope: the roof rises 1.7 m over the body, a full-size dormer would break the ridge
		_put(kind, xf, face, Vector3(dx, slope_y(top, rise, depth, 0.6) - 0.06, 0.6), 0.0, Vector3.ONE * 0.7)


func _flat_roof(xf: Transform3D, face: Basis, w: float, top: float, rng: RandomNumberGenerator) -> void:
	var n: int = clampi(roundi(w / (4.0 if _low else 2.0)), 1, 8)  # Low stretches one module over 4 m
	var seg: float = w / float(n)
	for i: int in n:  # parapet round the street edge, one continuous coping
		var x: float = -w * 0.5 + (float(i) + 0.5) * seg
		_put("ist_parapet_2m", xf, face, Vector3(x, top - 0.04, -0.12), 0.0, Vector3(seg / 2.0, 1.0, 1.0))
	if _low:
		return
	var z_back: float = rng.randf_range(1.2, 2.6)
	if rng.randf() < 0.1:
		_put("ist_roof_tank", xf, face, Vector3(rng.randf_range(-w * 0.3, w * 0.3), top, z_back))
	if rng.randf() < 0.12:
		_put("ist_roof_ac", xf, face, Vector3(rng.randf_range(-w * 0.35, w * 0.35), top, rng.randf_range(0.9, 2.2)))
	if rng.randf() < 0.1:
		_put("ist_antenna", xf, face, Vector3(rng.randf_range(-w * 0.3, w * 0.3), top, z_back))
	if rng.randf() < 0.1:
		_put("ist_roof_vent", xf, face, Vector3(rng.randf_range(-w * 0.35, w * 0.35), top, rng.randf_range(0.9, 2.2)))


## Tower podium over the shop band: a bay of stone pilasters, a mezzanine window and an entablature. Only on the
## tall first-row houses (Maslak towers, downtown), where the photo face has no ground-floor architecture of its own.
func _podium(xf: Transform3D, face: Basis, w: float, top: float, shop_m: float) -> void:
	if top < 30.0 or w < 6.0 or shop_m < 3.0:
		return
	var bays: int = clampi(int(w / 3.2), 1, 6)
	var y: float = shop_m + 0.12
	for i: int in bays:
		var x: float = (float(i) - float(bays - 1) * 0.5) * 3.0
		_put("ist_podium_bay", xf, face, Vector3(x, y, -0.02))


static var _shipped: Dictionary = {}  ## kind -> the glb exists (a file check per piece was 0.3 s of 3,000 pieces)


func _put(kind: String, xf: Transform3D, face: Basis, local: Vector3, yaw: float = 0.0, scale: Vector3 = Vector3.ONE) -> void:
	if not _shipped.has(kind):
		_shipped[kind] = ResourceLoader.exists(DIR + kind + ".glb")
	if not _shipped[kind]:
		return
	var at: Vector3 = xf * local
	var basis: Basis = face * Basis(Vector3.UP, yaw) * Basis.from_scale(scale)
	var cell := Vector2i(floori(at.x / CELL_M), floori(at.z / CELL_M))
	if not _cells.has(cell):
		_cells[cell] = []
	(_cells[cell] as Array).append([kind, Transform3D(basis, at)])
	placed[kind] = int(placed.get(kind, 0)) + 1


func _build() -> void:
	for cell: Vector2i in _cells:
		var centre := Vector3((float(cell.x) + 0.5) * CELL_M, 0.0, (float(cell.y) + 0.5) * CELL_M)
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var cs := PackedColorArray()
		var count: int = 0
		var t_a: int = Time.get_ticks_usec()
		for item: Array in _cells[cell]:
			var kit: Dictionary = _kit_of(String(item[0]))
			if kit.is_empty():
				continue
			var xf: Transform3D = item[1]
			_place_piece(kit, Transform3D(xf.basis, xf.origin - centre), vs, ns, cs)
			count += int(kit["tris"])
		if count == 0:
			continue
		var t_c: int = Time.get_ticks_usec()
		build_us["append"] = int(build_us["append"]) + t_c - t_a
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vs
		arrays[Mesh.ARRAY_NORMAL] = ns
		arrays[Mesh.ARRAY_COLOR] = cs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, _mat)
		var t_n: int = Time.get_ticks_usec()
		build_us["commit"] = int(build_us["commit"]) + t_n - t_c
		var mi := MeshInstance3D.new()
		mi.name = "Detail_%d_%d" % [cell.x, cell.y]
		mi.mesh = mesh
		mi.layers = MIRROR_SKIP_BIT
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = RANGE_LOW_M if _low else RANGE_HIGH_M
		mi.visibility_range_end_margin = FADE_M
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
		mi.global_transform = Transform3D(Basis(), centre)
		cell_tris[cell] = count
		tris["near"] = int(tris.get("near", 0)) + count
		build_us["node"] = int(build_us["node"]) + Time.get_ticks_usec() - t_n


var _kits: Dictionary = {}  ## kind -> {v, n, c (the piece as a plain triangle list, every surface), tris}; {} when the file is missing


## A kit piece read ONCE as flat arrays. Reading a mesh back (surface_get_arrays, SurfaceTool.append_from) is a copy out of the
## renderer's buffers: per piece it was 0.5 s of a Bogaz load (3,000 pieces); per kind it is six reads.
func _kit_of(kind: String) -> Dictionary:
	if _kits.has(kind):
		return _kits[kind]
	if not _meshes.has(kind):
		_meshes[kind] = _mesh_of(DIR + kind + ".glb")
	var mesh: Mesh = _meshes[kind]
	var out: Dictionary = {}
	if mesh != null:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		for sf: int in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(sf)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var order: PackedInt32Array = idx if idx.size() > 0 else PackedInt32Array(range(verts.size()))
			for k: int in order:
				v.append(verts[k])
				n.append(norms[k])
				c.append(cols[k] if cols.size() > k else Color.WHITE)
		out = {"v": v, "n": n, "c": c, "tris": _tris(mesh)}
	_kits[kind] = out
	return out


## One piece into the merged arrays: positions and normals in the cell frame, vertex colours kept (what _append does vertex by vertex).
## A rotation with one scale keeps unit normals under the rotation alone; any other transform normalises each one.
static func _place_piece(kit: Dictionary, xf: Transform3D, vs: PackedVector3Array, ns: PackedVector3Array, cs: PackedColorArray) -> void:
	var b: Basis = xf.basis
	var norms: PackedVector3Array = kit["n"]
	vs.append_array(xf * (kit["v"] as PackedVector3Array))
	var lx: float = b.x.length()
	var ly: float = b.y.length()
	var lz: float = b.z.length()
	if b.determinant() > 0.0 and absf(lx - ly) < 1.0e-4 * lx and absf(lx - lz) < 1.0e-4 * lx and absf(b.x.dot(b.y)) < 1.0e-4 * lx * ly and absf(b.x.dot(b.z)) < 1.0e-4 * lx * lz:
		ns.append_array(Transform3D(b.orthonormalized(), Vector3.ZERO) * norms)
	else:
		var nb: Basis = b.inverse().transposed()
		for nv: Vector3 in norms:
			ns.append((nb * nv).normalized())
	cs.append_array(kit["c"] as PackedColorArray)


## One kit mesh into the merged SurfaceTool: positions and normals in the cell frame, vertex colours kept.
static func _append(st: SurfaceTool, mesh: Mesh, xf: Transform3D) -> void:
	var nb: Basis = xf.basis.inverse().transposed()
	for s: int in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var order: PackedInt32Array = idx if idx.size() > 0 else PackedInt32Array(range(verts.size()))
		for k: int in order:
			st.set_color(cols[k] if cols.size() > k else Color.WHITE)
			st.set_normal((nb * norms[k]).normalized())
			st.add_vertex(xf * verts[k])


static func _tris(mesh: Mesh) -> int:
	var n: int = 0
	for s: int in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		n += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if arr[Mesh.ARRAY_INDEX] != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


static func _mesh_of(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var inst: Node = (load(path) as PackedScene).instantiate()
	var found: Array[Node] = inst.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
	inst.free()
	return mesh
