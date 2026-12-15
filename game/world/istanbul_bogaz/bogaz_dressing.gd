class_name BogazDressing
extends Node3D
## Quay dressing of the Bogaz coast road, beside the carriageway and never on it: cast-iron bollards along the sea-side
## promenade kerb with chains hung between them. The bollards are the builder's own kerb row (RoadsideRhythm), recast
## here on both kerbs as slender iron posts with a ball finial; without a builder above (tests) the promenade gets its
## own row of them. The land-side cafe terrace
## moved to StreetProps (2026-12-10): it is placed per shop front there, and the 16 m grid here put canopies across doors.
## Each chunk is one MultiMesh. Placement reads the centreline JSON (arc length s, position, right vector, road width),
## as BogazWaterfront does. Scenery only, no colliders.

const CENTRE: String = "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"
const QUAY_RANGES: Array = [[120.0, 240.0], [360.0, 780.0]]  ## sea-side chain runs along the open quay, s (m)
const MOSQUE_KEEP_OUT: Array = [[246.0, 354.0], [386.0, 422.0], [626.0, 658.0]]  ## the mosque, its piers and the ferry piers
const BOLLARD_STEP_M: float = 5.0
const LINK_STEP_M: float = 0.21
const LINK_STEP_LOW: float = 1.7  ## Low: longer links, about 60 % of the triangles
const CHAIN_SAG_M: float = 0.22
const CHAIN_H_M: float = 0.72  ## chain height above the kerb, under the bollard cap
const CHAIN_GAP_MAX_M: float = 7.0  ## kerb bollards further apart than this are a gap in the row: no chain across it
const SEA_KERB_M: float = 0.9  ## bollard line beyond the half width (sea side)
const CHUNK_BOLLARD: int = 40
const CHUNK_LINK: int = 240  ## chain links per node (about 10 spans)
const CHUNK_LINK_LOW: int = 128  ## Low: about 8 spans (48 m), so a chunk is in range before the camera reaches it
const LOD_END_M: float = 110.0
const LOD_END_LOW_M: float = 60.0
const LINK_COLOUR: Color = Color(0.035, 0.035, 0.04)  ## cast-iron black: chains and bollards
## Bollard silhouette, [radius, height] in metres, turned on BOLLARD_SIDES sides: plinth, tapered shaft, collar, ball.
## The recoloured stone kit bollard was half as wide as tall and read as a black bin (review 2026-12-11).
const BOLLARD_PROFILE: Array[Vector2] = [Vector2(0.115, 0.0), Vector2(0.115, 0.07), Vector2(0.078, 0.11), Vector2(0.055, 0.72),
	Vector2(0.088, 0.745), Vector2(0.088, 0.79), Vector2(0.045, 0.815), Vector2(0.045, 0.84), Vector2(0.078, 0.875),
	Vector2(0.085, 0.92), Vector2(0.06, 0.965), Vector2(0.0, 0.985)]
const BOLLARD_SIDES: int = 8
const RIM_NIGHT: float = 0.25  ## 0.55 turned far posts into orange glow sticks; warm rim on the iron after dark: plain black posts vanished against the dark kerb
## Iron with a view-angle rim that stands in for the cafe and lamp light the posts would catch (no light per post).
const IRON_SHADER: String = """shader_type spatial;
uniform vec3 base : source_color = vec3(0.035, 0.035, 0.04);
uniform vec3 rim : source_color = vec3(1.0, 0.6, 0.28);
uniform float rim_gain = 0.0;
void fragment() {
	ALBEDO = base;
	METALLIC = 0.5;
	ROUGHNESS = 0.45;
	EMISSION = rim * rim_gain * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
}
"""

var stats: Dictionary = {}  ## counts for tests: nodes, instances per kind
var placed: Array[Transform3D] = []  ## every placed transform, for tests (a headless MultiMesh does not hand its transforms back)
var placed_s: PackedFloat32Array = PackedFloat32Array()  ## arc length s of each placed piece's origin (parallel to placed)
var placed_aabb: Array[AABB] = []  ## local mesh bounds per placed transform (parallel to placed): the footprint for tests
var _centre: Array = []  ## [{s, pos, right, tangent, width}]
var _spacing: float = 2.0
var _low: bool = false


func _ready() -> void:
	_low = Settings.get_preset_id() == "low"
	if not _load_centreline():
		push_warning("BogazDressing: no centreline, nothing placed")
		return
	CityBuilder.after_built(self, _add_quay)  # after the builder's _ready: the chains hang on the kerb bollards it places
	CityBuilder.after_built(self, MaterialLibrary.pave_ground.bind(get_parent()))  # the yards between the houses lay black in the shade
	CityBuilder.after_built(self, GalataDistrict.sink_rails.bind(get_parent()))  # rails and their white edge stones lay on the coast road like planks
	CityBuilder.after_built(self, _ground_parasol_glow)  # after the builder's _ready: StreetProps has placed its terraces


## Night terraces: StreetProps hangs a crossed additive glow at table height under every parasol, which from the race camera
## is a yellow ball round a bare pole (first_minute 32 s, 2026-12-15 review). The lantern halos stay; each parasol gets its
## light as a flat pool on the paving instead. Every terrace_glow node shares one mesh, rebuilt once.
func _ground_parasol_glow() -> void:
	var done: Dictionary = {}
	for n: Node in get_parent().find_children("terrace_glow_*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		var src: ArrayMesh = mm.mesh as ArrayMesh if mm != null else null
		if src == null or src.get_surface_count() == 0:
			continue
		if not done.has(src):
			done[src] = _lantern_and_pools(src)
		mm.mesh = done[src]


## src's triangles above 2 m (the lantern halos) plus a flat pool under each parasol (x +-1.5, z 1.15 in the terrace's frame).
static func _lantern_and_pools(src: ArrayMesh) -> ArrayMesh:
	var arr: Array = src.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(0, index.size() - 2, 3):
		if (verts[index[i]].y + verts[index[i + 1]].y + verts[index[i + 2]].y) / 3.0 < 2.0:
			continue
		for k: int in 3:
			st.set_color(cols[index[i + k]])
			st.set_uv(uvs[index[i + k]])
			st.add_vertex(verts[index[i + k]])
	st.set_color(Color(0.4, 0.4, 0.4))
	for x: float in [-1.5, 1.5]:
		StreetProps._quad(st, Vector3(x, 0.04, 1.15), Vector3(1.1, 0.0, 0.0), Vector3(0.0, 0.0, 1.1))
	var out: ArrayMesh = st.commit()
	out.surface_set_material(0, src.surface_get_material(0))
	return out


func _load_centreline() -> bool:
	if not FileAccess.file_exists(CENTRE):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CENTRE))
	if not data is Dictionary or not (data as Dictionary).has("samples"):
		return false
	for sm: Variant in (data as Dictionary)["samples"]:
		var d: Dictionary = sm
		var p: Array = d["pos"]
		var r: Array = d["right"]
		var t: Array = d["tangent"]
		_centre.append({"s": float(d["offset_m"]), "pos": Vector3(p[0], p[1], p[2]),
			"right": Vector3(r[0], 0.0, r[2]).normalized(), "tangent": Vector3(t[0], 0.0, t[2]).normalized(),
			"width": float(d["width"])})
	_spacing = maxf(float(_centre[1]["s"]) - float(_centre[0]["s"]), 0.1)
	return _centre.size() > 10


## Sample at arc length s: nearest centreline sample (2 m spacing, enough for kerb-side placement).
func _at(s: float) -> Dictionary:
	return _centre[clampi(int(roundf(s / _spacing)), 0, _centre.size() - 1)]


## Frame at s, offset lat metres to the land side (positive) or sea side (negative), on the ground.
func _frame(s: float, lat: float) -> Transform3D:
	var c: Dictionary = _at(s)
	var right: Vector3 = c["right"]
	var tang: Vector3 = c["tangent"]
	return Transform3D(Basis(tang, Vector3.UP, right), (c["pos"] as Vector3) + right * lat)


func _in_ranges(s: float, ranges: Array) -> bool:
	for r: Array in ranges:
		if s >= float(r[0]) and s <= float(r[1]):
			return true
	return false


func _kept_out(s: float) -> bool:
	return _in_ranges(s, MOSQUE_KEEP_OUT)


## Sea side: chains between neighbouring kerb bollards inside the quay ranges. The bollards are the builder's kerb row;
## without one the promenade gets its own row of the same iron posts.
func _add_quay() -> void:
	var links: Array = []
	var posts: Array = _kerb_posts()
	var own: bool = posts.is_empty()
	if own:
		for r: Array in QUAY_RANGES:
			var s: float = float(r[0])
			while s <= float(r[1]):
				if not _kept_out(s):
					posts.append(_piece(s, -(float(_at(s)["width"]) * 0.5 + SEA_KERB_M)))
				s += BOLLARD_STEP_M
		_emit("Bollard", posts, CHUNK_BOLLARD, _iron_material(), _bollard_mesh())
		stats["bollards"] = posts.size()
	for i: int in range(1, posts.size()):
		if own and _low:
			break  # the fallback row keeps its Low node budget: no chains (test_day_bogaz builds this node alone)
		var s0: float = float(posts[i - 1]["s"])
		var s1: float = float(posts[i]["s"])
		if s1 - s0 <= CHAIN_GAP_MAX_M and _in_ranges(s0, QUAY_RANGES) and _in_ranges(s1, QUAY_RANGES) and not _kept_out(s0) and not _kept_out(s1):
			_chain((posts[i - 1]["xf"] as Transform3D).origin, (posts[i]["xf"] as Transform3D).origin, s0, s1, links)
	_emit("Chain", links, CHUNK_LINK_LOW if _low else CHUNK_LINK, _link_material(), _link_mesh())
	stats["chain_links"] = links.size()


## Sea-side posts of the builder's kerb row as pieces ({xf, s}, by s). Every post of that row (both kerbs, the bollards
## and the red and white bend delineators) is recast as an iron post on the way: the kit's pale stone and striped plastic
## read as toy posts beside the Ortakoy concept (2026-12-10); the stone edge barrier still marks the bends.
func _kerb_posts() -> Array:
	var out: Array = []
	var builder: CityBuilder = get_parent() as CityBuilder
	if builder == null or builder.roadside == null:
		return out
	var row: Node = builder.get_node_or_null("Geometry/Roadside")
	if row != null:
		var post: Mesh = _bollard_mesh()
		var iron: Material = _iron_material()
		var seen: Dictionary = {}  # kind + cell -> true: a kit post is two or three meshes per cell, one node per cell is enough
		for n: Node in row.get_children():
			if n is MultiMeshInstance3D and (String(n.name).begins_with("rs_bollard") or String(n.name).begins_with("rs_delineator")):
				var cell: String = String(n.name).get_slice("_", 1) + String(n.name).get_slice("_", 2)
				(n as MultiMeshInstance3D).visible = not seen.has(cell)
				seen[cell] = true
				(n as MultiMeshInstance3D).multimesh.mesh = post
				(n as MultiMeshInstance3D).material_override = iron
	for rec: Dictionary in builder.roadside.records:
		if int(rec["side"]) < 0:
			out.append({"xf": rec["xf"], "s": float(rec["s"])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s"]) < float(b["s"]))  # the records come kind by kind
	return out


## Links of one catenary between two bollard feet (a at s0, b at s1). Each link keeps s0..s1 as its s.
func _chain(a_foot: Vector3, b_foot: Vector3, s0: float, s1: float, out: Array) -> void:
	var a: Vector3 = a_foot + Vector3.UP * CHAIN_H_M
	var b: Vector3 = b_foot + Vector3.UP * CHAIN_H_M
	var n: int = maxi(int(a.distance_to(b) / _link_step()), 2)
	for k: int in n:
		var u0: float = float(k) / float(n)
		var u1: float = float(k + 1) / float(n)
		var p0: Vector3 = _sag(a, b, u0)
		var p1: Vector3 = _sag(a, b, u1)
		var mid: Vector3 = (p0 + p1) * 0.5
		var dir: Vector3 = p1 - p0
		if dir.length() < 0.0001:
			continue
		# every other link turned a quarter: flat and edge-on links alternate, so the run reads as a chain, not a hose
		out.append({"xf": Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP).rotated(dir.normalized(), PI * 0.5 * float(k % 2)), mid),
			"s": lerpf(s0, s1, (u0 + u1) * 0.5)})


func _link_step() -> float:
	return LINK_STEP_M * (LINK_STEP_LOW if _low else 1.0)


func _sag(a: Vector3, b: Vector3, u: float) -> Vector3:
	return a.lerp(b, u) + Vector3.DOWN * CHAIN_SAG_M * 4.0 * u * (1.0 - u)


func _piece(s: float, lat: float) -> Dictionary:
	return {"xf": _frame(s, lat), "s": s}


func _lod_end() -> float:
	return LOD_END_LOW_M if _low else LOD_END_M


## One MultiMeshInstance per chunk of pieces ({xf, s} dictionaries).
func _emit(node_name: String, pieces: Array, chunk: int, mat: Material, mesh: Mesh) -> void:
	if pieces.is_empty() or mesh == null:
		return
	for pc: Dictionary in pieces:
		placed.append(pc["xf"])
		placed_s.append(float(pc["s"]))
		placed_aabb.append(mesh.get_aabb())
	var i: int = 0
	var n: int = 0
	while i < pieces.size():
		var part: Array = pieces.slice(i, mini(i + chunk, pieces.size()))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = part.size()
		for k: int in part.size():
			mm.set_instance_transform(k, (part[k] as Dictionary)["xf"])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s%d" % [node_name, n]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = _lod_end()
		mmi.material_override = mat
		add_child(mmi)
		n += 1
		i += chunk
	stats[node_name.to_lower() + "_nodes"] = int(stats.get(node_name.to_lower() + "_nodes", 0)) + n


func _link_mesh() -> Mesh:
	var box := BoxMesh.new()
	box.size = Vector3(0.022, 0.052, _link_step() * 1.05)  # flat bar links, end to end: with gaps the run read as a dotted line
	return box


func _link_material() -> Material:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = LINK_COLOUR
	mat.metallic = 0.5
	mat.roughness = 0.5
	return mat


func _iron_material() -> Material:
	var sh := Shader.new()
	sh.code = IRON_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("base", LINK_COLOUR)
	mat.set_shader_parameter("rim_gain", 0.0 if StreetProps.tod_of(self) == "day" else RIM_NIGHT)
	return mat


## BOLLARD_PROFILE turned about the vertical axis, foot at the origin: one surface, 168 triangles.
func _bollard_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(1, BOLLARD_PROFILE.size()):
		var a: Vector2 = BOLLARD_PROFILE[i - 1]
		var b: Vector2 = BOLLARD_PROFILE[i]
		var slope: Vector2 = Vector2(b.y - a.y, a.x - b.x).normalized()  # outward (radial, up) normal of this band
		for k: int in BOLLARD_SIDES:
			var d0 := Vector3(cos(TAU * float(k) / float(BOLLARD_SIDES)), 0.0, sin(TAU * float(k) / float(BOLLARD_SIDES)))
			var d1 := Vector3(cos(TAU * float(k + 1) / float(BOLLARD_SIDES)), 0.0, sin(TAU * float(k + 1) / float(BOLLARD_SIDES)))
			for c: Array in [[d0, a], [d1, b], [d0, b], [d0, a], [d1, a], [d1, b]]:  # clockwise seen from outside
				st.set_normal((c[0] as Vector3) * slope.x + Vector3.UP * slope.y)
				st.add_vertex((c[0] as Vector3) * (c[1] as Vector2).x + Vector3.UP * (c[1] as Vector2).y)
	return st.commit()
