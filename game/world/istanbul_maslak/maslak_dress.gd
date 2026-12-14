extends Node3D
## Maslak street level (child of the CityBuilder root of istanbul_maslak.tscn). Real 3D props, each one standing on the
## pavement or bolted to a wall or a pole: nothing emissive hangs in open air.
##   gantries   dark steel truss on two poles with concrete footings, two sign panels bolted to the chord (own wording)
##   plinths    granite and dirty-concrete base strip on the tower facades, weathered at the foot (maslak_plinth.gdshader)
##   planters   photo-concrete troughs with shrubs and a warm LED line in the street face
##   benches    concrete ends and timber slats, facing the road
##   bollards   dark steel with a lit ring, along the kerb
##   glass      every far LOD2 impostor of the track turns into a curtain-wall tower (maslak_glass.gdshader), and a ring of
##              taller glass towers stands far behind them, so the skyline over the street end is a business district
## Meshes: assets/world/istanbul_maslak/props (assets_src/world/tracks/istanbul_maslak/build_props_maslak.py).
## Placement comes from the layout and centreline JSON, with a clearance check against towers and layout props.
## MultiMesh per kind and 80 m chunk, with a visibility range, so the draw count stays small (Low keeps plinths,
## bollards and gantries; planters and benches need Medium or High).

const PROP_DIR: String = "res://assets/world/istanbul_maslak/props/"
const LAYOUT_PATH: String = "res://assets/world/istanbul_maslak/istanbul_maslak_layout.json"
const CENTRE_PATH: String = "res://assets/world/istanbul_maslak/istanbul_maslak_centerline.json"
const TEX_DIR: String = "res://assets/textures/cc0/"
const PLINTH_SHADER: String = "res://world/istanbul_maslak/maslak_plinth.gdshader"
const GLASS_SHADER: String = "res://world/istanbul_maslak/maslak_glass.gdshader"
const CURTAIN_TEX: String = "res://assets/world/kits/photo_fronts/maslak_row_01_curtain.jpg"  ## build_maslak_rows.py
const CURTAIN_NIGHT: String = "res://assets/world/kits/photo_fronts/maslak_row_01_curtain_night.jpg"
const SKYLINE_TOWERS: int = 140  ## far ring, one MultiMesh (1 draw); 12 triangles each; 90 left the street-end sky empty
const SKYLINE_NEAR_M: float = 160.0  ## from the centreline: at 250 m the street-end sightline showed one fogged tower
const SKYLINE_FAR_M: float = 520.0

const CHUNK_M: float = 80.0
const KERB_BOLLARD_LAT: float = 9.75  ## m from the centreline: just outside the 0.3 m kerb
const BOLLARD_EVERY_M: float = 6.0
const GANTRY_S: Array[float] = [150.0, 440.0, 612.0, 1960.0, 2150.0]  ## searched +-40 m for a free spot; 612: in view of the race shot (concept: green signs over the avenue)
const GANTRY_POLE_LAT: float = 10.6
const LOBBY_GAP_M: float = 5.8  ## half width of the lobby section of a facade, kept free of plinth, planters, benches
const DISTRICTS: PackedStringArray = ["Maslak Avenue", "Levent Plaza", "Esentepe Row"]
const PAVEMENT_M: float = 0.15
## kind -> mesh file, visibility range end (m), minimum tier (0 low, 1 medium, 2 high)
const KINDS: Dictionary = {
	"planter": {"file": "maslak_planter.glb", "end": 110.0, "tier": 1},
	"bench": {"file": "maslak_bench.glb", "end": 90.0, "tier": 1},
	"bollard": {"file": "maslak_bollard.glb", "end": 90.0, "tier": 0},
}
## Prop assets that lie flat on the ground or hang high: no clearance needed against them.
const FLAT_PROPS: PackedStringArray = ["street_puddle", "street_glow", "street_manhole", "street_alley_floor", "skyline_card", "street_cables"]
## Low wet night: the road has no mirror, only one streak per lamp, shop or tail lamp (RoadLightFeed); at the shader's
## 1.0 / 0.04 the Maslak road read dry (round 3 score). Brighter, longer streaks on the shared M_Asphalt, put back on exit.
const NIGHT_STREAK_GAIN: float = 4.0
const NIGHT_STREAK_SPREAD: float = 0.085

var stats: Dictionary = {"multimesh": 0, "instances": 0, "gantries": 0, "kinds": {}}
var _tier: int = 0
var _bins: Dictionary = {}  ## "kind|chunk" -> Array[Transform3D]
var _meshes: Dictionary = {}
var _mats: Dictionary = {}
var _samples: Array = []
var _towers: Array = []
var _grid: Dictionary = {}  ## Vector2i cell (4 m) -> Array[Vector2] layout prop positions
var _lamps_at: Array[Vector2] = []
var _tex_cache: Dictionary = {}


func _ready() -> void:
	call_deferred("_build")


func _build() -> void:
	var layout: Dictionary = _json(LAYOUT_PATH)
	var centre: Dictionary = _json(CENTRE_PATH)
	if layout.is_empty() or centre.is_empty():
		push_warning("MaslakDress: layout or centreline missing")
		return
	_samples = centre["samples"]
	_tier = _tier_of(Settings.get_preset_id())
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) == "building":
			_towers.append(d)
		elif String(d["kind"]) == "prop":
			var a: String = String(d.get("asset", ""))
			var flat: bool = false
			for f: String in FLAT_PROPS:
				if a.begins_with(f):
					flat = true
			if not flat:
				var p: Array = d["position"]
				_grid_add(Vector2(float(p[0]), float(p[2])))
	var rhythm: Variant = get_parent().get("roadside")  # the shared kerb bollards stand in the same line: count them as props
	if rhythm is RoadsideRhythm:
		for rec: Dictionary in (rhythm as RoadsideRhythm).records:
			if String(rec["kind"]) == "bollard":
				var o: Vector3 = (rec["xf"] as Transform3D).origin
				_grid_add(Vector2(o.x, o.z))
	_place_gantries()
	_dress_towers()
	_dress_kerb()
	_flush()
	_glass_impostors()
	_paved_ground()
	_tunnel_look()
	_tower_glass_fronts()
	_skyline_ring(layout)
	_wet_streaks()
	stats["tier"] = _tier


static func _tier_of(preset_id: String) -> int:
	if preset_id == "high":
		return 2
	if preset_id == "medium":
		return 1
	return 0


func _json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


# ---------------------------------------------------------------------------------------------------- clearance
func _grid_add(p: Vector2) -> void:
	var c := Vector2i(floori(p.x / 4.0), floori(p.y / 4.0))
	if not _grid.has(c):
		_grid[c] = []
	(_grid[c] as Array).append(p)


## The ground plane between the pavements and the tower plinths drew the bare brown M_Ground (day frames 2026-12-15): the
## pavement's own paving slabs (M_Paving, world-projected) cover it, so the forecourts read as the plaza the pavement leads to.
func _paved_ground() -> void:
	var paving: Material = MaterialLibrary.get_material("M_Paving", "")
	var n: int = 0
	for g: Node in get_parent().find_children("ground*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = g as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(s)
			if m != null and m.resource_name == "M_Ground":
				mi.set_surface_override_material(s, paving)
				n += 1
	stats["paved_ground"] = n


## The underpass (structure_* with a M_TunnelLight surface): the ceiling concrete read as beige plywood and the light strip as
## black and white dashes (the dash run direction is one global vector, wrong for this bend). Neutral grey concrete, and a
## continuous lit strip (a dash longer than its period is always on). Copies, so other districts keep the shared materials.
func _tunnel_look() -> void:
	var grey := StandardMaterial3D.new()
	var src: Material = MaterialLibrary.get_material("M_Concrete_Wall", "")
	if src is StandardMaterial3D:
		grey = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
	grey.albedo_texture = null
	grey.albedo_color = Color(0.3, 0.31, 0.33)
	grey.roughness = 0.92
	var strip: ShaderMaterial = null
	var n: int = 0
	for node: Node in get_parent().find_children("structure_*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var is_tunnel: bool = false
		for i: int in mi.mesh.get_surface_count():
			var m0: Material = mi.get_active_material(i)
			is_tunnel = is_tunnel or (m0 != null and m0.resource_name == "M_TunnelLight")
		if not is_tunnel:
			continue
		for i: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(i)
			if m == null:
				continue
			if m.resource_name == "M_Concrete_Wall":
				mi.set_surface_override_material(i, grey)
			elif m.resource_name == "M_TunnelLight" and m is ShaderMaterial:
				if strip == null:
					strip = (m as ShaderMaterial).duplicate() as ShaderMaterial
					strip.set_shader_parameter("lit_m", 10.0)
					strip.set_shader_parameter("period_m", 0.5)
					strip.set_shader_parameter("energy", float(strip.get_shader_parameter("energy")) * 0.4)  # a continuous strip is a third more lit area, and the bloom made it a white sky
				mi.set_surface_override_material(i, strip)
		n += 1
	stats["tunnel_meshes"] = n


## The tall first-row towers' LOD1 meshes carry big blank M_Concrete_* wall surfaces (streaked slabs, no window, 2026-12-15
## frames at 18, 22 and 46 s). Those surfaces take the same curtain-wall glass as the LOD2 batches (one material per mesh).
func _tower_glass_fronts() -> void:
	var tr: Node = get_parent()
	var n: int = 0
	for node: Node in tr.find_children("LOD1*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_aabb().size.y < 40.0:
			continue
		for i: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(i)
			if m != null and m.resource_name.begins_with("M_Concrete"):
				if not _glass_by_mesh.has(mi.mesh):
					_glass_by_mesh[mi.mesh] = _glass_material(mi.mesh.get_aabb())
				mi.set_surface_override_material(i, _glass_by_mesh[mi.mesh])
				n += 1
	stats["glass_fronts"] = n


## true when no layout prop stands within r metres of p
func _free_of_props(p: Vector2, r: float) -> bool:
	var c := Vector2i(floori(p.x / 4.0), floori(p.y / 4.0))
	var n: int = ceili(r / 4.0)
	for dx: int in range(-n, n + 1):
		for dz: int in range(-n, n + 1):
			var k := Vector2i(c.x + dx, c.y + dz)
			if _grid.has(k):
				for q: Vector2 in _grid[k]:
					if q.distance_to(p) < r:
						return false
	return true


## true when p (xz) lies outside every tower footprint grown by `grow` m. Footprint: facade centre, yaw, width, depth behind it.
func _free_of_towers(p: Vector2, grow: float) -> bool:
	for v: Variant in _towers:
		var d: Dictionary = v
		var pos: Array = d["position"]
		var o := Vector2(float(pos[0]), float(pos[2]))
		var w: float = float(d.get("width_m", 0.0))
		var dep: float = float(d.get("depth_m", 0.0))
		if o.distance_to(p) > w + dep + grow + 4.0:
			continue
		var yaw: float = float(d["yaw"])
		var front := Vector2(sin(yaw), cos(yaw))
		var along := Vector2(cos(yaw), -sin(yaw))
		var rel: Vector2 = p - o
		var u: float = rel.dot(along)
		var f: float = rel.dot(front)  # > 0 in front of the facade, < 0 inside the building
		if absf(u) < w * 0.5 + grow and f < grow and f > -dep - grow:
			return false
	return true


# ---------------------------------------------------------------------------------------------------- towers
func _dress_towers() -> void:
	for v: Variant in _towers:
		var d: Dictionary = v
		var w: float = float(d.get("width_m", 0.0))
		if w < 12.0 or String(d.get("district", "")) == "":
			continue
		var pos: Array = d["position"]
		var yaw: float = float(d["yaw"])
		var o := Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		var bs := Basis(Vector3.UP, yaw)
		var s: float = float(d.get("s_offset_m", 0.0))
		var along: Vector3 = bs * Vector3.RIGHT
		var front: Vector3 = bs * Vector3.BACK
		# plinth strips either side of the lobby (unit box, scaled): 0.2 m high, 0.2 m proud of the facade
		var seg_len: float = w * 0.5 - LOBBY_GAP_M
		if seg_len >= 1.5:
			for sg: float in [-1.0, 1.0]:
				var cu: float = sg * (LOBBY_GAP_M + seg_len * 0.5)
				var xf := Transform3D(bs * Basis.from_scale(Vector3(seg_len, 0.2, 0.26)), o + along * cu + front * 0.08 + Vector3(0.0, 0.1, 0.0))
				_add("plinth", s, xf)
		if seg_len >= 2.4:
			for sg: float in [-1.0, 1.0]:
				var cu: float = sg * (LOBBY_GAP_M + seg_len * 0.62)
				var pp: Vector3 = o + along * cu + front * 0.95
				if _free_of_props(Vector2(pp.x, pp.z), 1.8):
					_add("planter", s, Transform3D(bs, pp))
				var bu: float = sg * (LOBBY_GAP_M + 0.9)
				var bp: Vector3 = o + along * bu + front * 0.7
				if _free_of_props(Vector2(bp.x, bp.z), 1.4):
					_add("bench", s, Transform3D(bs, bp))


# ---------------------------------------------------------------------------------------------------- kerb
func _dress_kerb() -> void:
	var next_s: float = 0.0
	for v: Variant in _samples:
		var sm: Dictionary = v
		var s: float = float(sm["offset_m"])
		if s < next_s or not DISTRICTS.has(String(sm["district_name"])):
			continue
		next_s = s + BOLLARD_EVERY_M
		var pos: Array = sm["pos"]
		var right: Array = sm["right"]
		var rv := Vector3(float(right[0]), 0.0, float(right[2]))
		var base := Vector3(float(pos[0]), float(pos[1]) + PAVEMENT_M, float(pos[2]))
		for sg: float in [-1.0, 1.0]:
			var p: Vector3 = base + rv * (sg * KERB_BOLLARD_LAT)
			if not _free_of_props(Vector2(p.x, p.z), 1.1) or not _free_of_towers(Vector2(p.x, p.z), 0.3):
				continue
			if _near_gantry(p):
				continue
			_add("bollard", s, Transform3D(Basis(), p))


func _near_gantry(p: Vector3) -> bool:
	for g: Transform3D in _gantry_xf:
		for sg: float in [-1.0, 1.0]:
			var pole: Vector3 = g * Vector3(sg * GANTRY_POLE_LAT, 0.0, 0.0)
			if Vector2(pole.x, pole.z).distance_to(Vector2(p.x, p.z)) < 2.0:
				return true
	return false


# ---------------------------------------------------------------------------------------------------- gantries
var _gantry_xf: Array[Transform3D] = []


func _place_gantries() -> void:
	var mesh: Mesh = _mesh("maslak_gantry.glb")
	if mesh == null:
		return
	for target: float in GANTRY_S:
		var best: Variant = null
		var off: float = 0.0
		while off <= 40.0 and best == null:
			for sgn: float in [1.0, -1.0]:
				var s: float = target + sgn * off
				var xf: Variant = _gantry_at(s)
				if xf != null:
					best = xf
					break
			off += 4.0
		if best == null:
			continue
		var t: Transform3D = best
		_gantry_xf.append(t)
		print("MaslakDress: gantry at s=%.0f pos=%s" % [absf(target), str(t.origin)])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.name = "Gantry%d" % _gantry_xf.size()
		mi.transform = t
		mi.visibility_range_end = 480.0
		_galvanise(mi, mesh)
		add_child(mi)
		stats["gantries"] = int(stats["gantries"]) + 1


## Galvanised grey steel on the gantry truss and poles: the dark painted steel (shared with the bollards) vanished against
## the night facades and the signs read as floating (fix round). Surface overrides, so the draw count does not change.
func _galvanise(mi: MeshInstance3D, mesh: Mesh) -> void:
	if not _mats.has("gantry_galv"):
		var g := StandardMaterial3D.new()
		g.resource_name = "M_MasSteelGalv"
		g.albedo_color = Color(0.36, 0.37, 0.38)  # 0.44 read white by day under the grade
		g.metallic = 0.35
		g.roughness = 0.5
		_mats["gantry_galv"] = g
	for i: int in mesh.get_surface_count():
		var sm: Material = mesh.surface_get_material(i)
		if sm != null and sm.resource_name == "M_MasSteel":
			mi.set_surface_override_material(i, _mats["gantry_galv"])


## Transform of a gantry across the road at track offset s, or null when a pole would stand in a tower or beside a layout prop.
func _gantry_at(s: float) -> Variant:
	var sm: Dictionary = _sample_at(s)
	if sm.is_empty() or not DISTRICTS.has(String(sm["district_name"])):
		return null
	var pos: Array = sm["pos"]
	var right: Array = sm["right"]
	var tg: Array = sm["tangent"]
	var rv := Vector3(float(right[0]), 0.0, float(right[2])).normalized()
	var tv := Vector3(float(tg[0]), 0.0, float(tg[2])).normalized()
	var o := Vector3(float(pos[0]), float(pos[1]) + PAVEMENT_M, float(pos[2]))
	for sg: float in [-1.0, 1.0]:
		var p: Vector3 = o + rv * (sg * GANTRY_POLE_LAT)
		if not _free_of_towers(Vector2(p.x, p.z), 1.2) or not _free_of_props(Vector2(p.x, p.z), 1.6):
			return null
	# the next samples must stay on the same grade, so the poles do not meet a ramp
	var s2: Dictionary = _sample_at(s + 12.0)
	if s2.is_empty() or absf(float((s2["pos"] as Array)[1]) - float(pos[1])) > 0.5:
		return null
	# local +X along the road's right, +Z against the travel direction (panels face the oncoming car)
	return Transform3D(Basis(rv, Vector3.UP, -tv), o - Vector3(0.0, 0.1, 0.0))


func _sample_at(s: float) -> Dictionary:
	var i: int = clampi(roundi(s / 2.00014), 0, _samples.size() - 1)
	return _samples[i]


# ---------------------------------------------------------------------------------------------------- glass towers
var _glass_by_mesh: Dictionary = {}  ## Mesh -> ShaderMaterial (bounds differ per kit tower)


## The glass material for a mesh with these model-space bounds, set up for the track's hour.
func _glass_material(box: AABB) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "M_MasGlassTower"  # not M_ImpostorAtlas: TimeOfDay must not retint it, the hour is set here
	m.shader = load(GLASS_SHADER) as Shader
	m.set_shader_parameter("box_min", box.position)
	m.set_shader_parameter("box_max", box.end)
	var tr: Node = get_parent()
	var hour: String = String(tr.get("time_of_day")) if tr != null and tr.get("time_of_day") != null else "night"
	var tod: TimeOfDay = TimeOfDay.preset(hour, String(tr.get("weather")) if tr != null and tr.get("weather") != null else "").for_track(tr.scene_file_path if tr != null else "")
	m.set_shader_parameter("night", 1.0 if hour == "night" else (0.45 if hour == "sunset" else 0.0))
	m.set_shader_parameter("reflect_gain", 1.0 if hour == "night" else 0.6)
	if hour == "night":  # rc-districts 2026-12-12: brighter lit crowns, roof LEDs and beacons so the tower tops read as a skyline (emissive only)
		m.set_shader_parameter("crown_energy", 0.5)
		m.set_shader_parameter("led_energy", 3.4)
		m.set_shader_parameter("beacon_energy", 11.0)
	if ResourceLoader.exists(CURTAIN_TEX) and ResourceLoader.exists(CURTAIN_NIGHT):
		m.set_shader_parameter("facade_tex", _tex(CURTAIN_TEX))
		m.set_shader_parameter("facade_night", _tex(CURTAIN_NIGHT))
		m.set_shader_parameter("tex_mix", 1.0)
		# the picture's 8 bays squeezed into 12.8 m: 3.2 m bays drew about 6 huge lit cells per floor at 0.67 scale (fix round);
		# 1.6 m bays give the concept's fine window columns, floors stay 3.9 m
		m.set_shader_parameter("tile_m", Vector2(12.8, 19.5))
		m.set_shader_parameter("bay_w_m", 1.6)
	if tod.sky_params.has("zenith_colour") and hour != "night":
		m.set_shader_parameter("sky_zenith", tod.sky_params["zenith_colour"])
		m.set_shader_parameter("sky_horizon", tod.sky_params["horizon_colour"])
		m.set_shader_parameter("sun_dir", tod.sun_vector(0.0))
		m.set_shader_parameter("sun_colour", tod.sun_color)
	return m


## Every LOD2 impostor batch of the CityBuilder (punched-window grey boxes) gets the curtain-wall glass. Material swap only.
func _glass_impostors() -> void:
	var tr: Node = get_parent()
	if tr == null:
		return
	var n: int = 0
	for node: Node in tr.find_children("*_LOD2*", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = node
		var mesh: Mesh = mmi.multimesh.mesh if mmi.multimesh != null else null
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var src: Material = mesh.surface_get_material(0)
		if src == null or src.resource_name != "M_ImpostorAtlas":
			continue
		if not _glass_by_mesh.has(mesh):
			_glass_by_mesh[mesh] = _glass_material(mesh.get_aabb())
		mmi.material_override = _glass_by_mesh[mesh]
		n += 1
	stats["glass_impostors"] = n


## A ring of tall glass towers far behind the street rows: the sky over the street end read empty. Unit boxes, one MultiMesh.
func _skyline_ring(layout: Dictionary) -> void:
	var pts: Array[Vector2] = []
	for i: int in range(0, _samples.size(), 8):
		var p: Array = (_samples[i] as Dictionary)["pos"]
		pts.append(Vector2(float(p[0]), float(p[2])))
	var taken: Array[Vector2] = []
	for v: Variant in layout["instances"]:
		var d: Dictionary = v
		if String(d["kind"]).begins_with("building"):
			var bp: Array = d["position"]
			taken.append(Vector2(float(bp[0]), float(bp[2])))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4407  # fixed: the same skyline every run
	var xfs: Array[Transform3D] = []
	var tries: int = 0
	while xfs.size() < SKYLINE_TOWERS and tries < 4000:
		tries += 1
		var c := Vector2(rng.randf_range(lo.x - SKYLINE_FAR_M, hi.x + SKYLINE_FAR_M), rng.randf_range(lo.y - SKYLINE_FAR_M, hi.y + SKYLINE_FAR_M))
		var dmin: float = INF
		for p: Vector2 in pts:
			dmin = minf(dmin, p.distance_to(c))
		if dmin < SKYLINE_NEAR_M or dmin > SKYLINE_FAR_M:
			continue
		var clear: bool = true
		for t: Vector2 in taken:
			if t.distance_to(c) < 70.0:  # closer ring: keep clear of kit back rows
				clear = false
				break
		if not clear:
			continue
		taken.append(c)
		var w: float = rng.randf_range(24.0, 42.0)
		var dep: float = rng.randf_range(24.0, 42.0)
		var h: float = rng.randf_range(150.0, 300.0)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(w, h, dep))
		xfs.append(Transform3D(b, Vector3(c.x, h * 0.5 - 2.0, c.y)))
	if xfs.is_empty():
		return
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = xfs.size()
	for i: int in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "SkylineGlass"
	mmi.multimesh = mm
	var ring_mat: ShaderMaterial = _glass_material(box.get_aabb())
	if float(ring_mat.get_shader_parameter("night")) < 0.5:
		ring_mat.set_shader_parameter("reflect_gain", 0.35)  # darker glass by day: in the haze the ring read as pale ghosts
	if float(ring_mat.get_shader_parameter("night")) >= 0.5:  # far ring: lit windows and bright crowns make the skyline glow over the street end
		ring_mat.set_shader_parameter("window_energy", 0.7)
		ring_mat.set_shader_parameter("crown_energy", 1.1)
	mmi.material_override = ring_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	stats["skyline_towers"] = xfs.size()
	print("MaslakDress: %d glass impostor batches, %d skyline towers" % [int(stats.get("glass_impostors", 0)), xfs.size()])


# ---------------------------------------------------------------------------------------------------- wet road streaks
var _streak_mats: Array[ShaderMaterial] = []


func _wet_streaks() -> void:
	var tr: Node = get_parent()
	if tr == null or String(tr.get("time_of_day")) != "night":
		return
	for n: Node in tr.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for i: int in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var sm: ShaderMaterial = (mi.get_surface_override_material(i) if mi.get_surface_override_material(i) != null else mi.mesh.surface_get_material(i)) as ShaderMaterial
			if sm != null and sm.resource_name == "M_Asphalt" and not _streak_mats.has(sm):
				_streak_mats.append(sm)
	for sm: ShaderMaterial in _streak_mats:
		sm.set_shader_parameter("road_light_gain", NIGHT_STREAK_GAIN)
		sm.set_shader_parameter("road_light_spread", NIGHT_STREAK_SPREAD)
	stats["streak_mats"] = _streak_mats.size()


func _exit_tree() -> void:
	for sm: ShaderMaterial in _streak_mats:  # M_Asphalt is shared by every track: the next track gets the shader's own streaks
		sm.set_shader_parameter("road_light_gain", 1.0)
		sm.set_shader_parameter("road_light_spread", 0.04)


# ---------------------------------------------------------------------------------------------------- batching
func _add(kind: String, s: float, xf: Transform3D) -> void:
	if kind != "plinth" and int((KINDS[kind] as Dictionary)["tier"]) > _tier:
		return
	var key: String = "%s|%d" % [kind, int(s / CHUNK_M)]
	if not _bins.has(key):
		_bins[key] = []
	(_bins[key] as Array).append(xf)


func _flush() -> void:
	for key: String in _bins:
		var parts: PackedStringArray = key.split("|")
		var kind: String = parts[0]
		var xfs: Array = _bins[key]
		var mesh: Mesh = _plinth_mesh() if kind == "plinth" else _mesh((KINDS[kind] as Dictionary)["file"])
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for i: int in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.name = key.replace("|", "_")
		node.visibility_range_end = 110.0 if kind == "plinth" else float((KINDS[kind] as Dictionary)["end"])
		add_child(node)
		stats["multimesh"] = int(stats["multimesh"]) + 1
		stats["instances"] = int(stats["instances"]) + xfs.size()
		var k: Dictionary = stats["kinds"]
		k[kind] = int(k.get(kind, 0)) + xfs.size()


var _plinth: Mesh = null


func _plinth_mesh() -> Mesh:
	if _plinth == null:
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		bm.material = _material("plinth")
		_plinth = bm
	return _plinth


## GLB mesh with its named materials replaced by the Maslak ones.
func _mesh(file: String) -> Mesh:
	if _meshes.has(file):
		return _meshes[file]
	var scene: Variant = load(PROP_DIR + file)
	if not scene is PackedScene:
		push_warning("MaslakDress: %s missing" % file)
		return null
	var root: Node = (scene as PackedScene).instantiate()
	var mi: MeshInstance3D = _first_mesh(root)
	var out: ArrayMesh = null
	if mi != null:
		out = mi.mesh.duplicate(true) as ArrayMesh
		for s: int in out.get_surface_count():
			var src: Material = out.surface_get_material(s)
			out.surface_set_material(s, _material(src.resource_name if src != null else ""))
	root.free()
	_meshes[file] = out
	return out


func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c: Node in n.get_children():
		var r: MeshInstance3D = _first_mesh(c)
		if r != null:
			return r
	return null


func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D
	return _tex_cache[path]


func _material(mat_name: String) -> Material:
	if _mats.has(mat_name):
		return _mats[mat_name]
	var m: Material
	match mat_name:
		"plinth":
			var sm := ShaderMaterial.new()
			sm.shader = load(PLINTH_SHADER) as Shader
			sm.set_shader_parameter("stone_albedo", _tex(TEX_DIR + "granite_tile_03/basecolor.jpg"))
			sm.set_shader_parameter("stone_normal", _tex(TEX_DIR + "granite_tile_03/normal.jpg"))
			sm.set_shader_parameter("stone_rough", _tex(TEX_DIR + "granite_tile_03/roughness.jpg"))
			sm.set_shader_parameter("grime_albedo", _tex(TEX_DIR + "dirty_concrete/basecolor.jpg"))
			m = sm
		"M_MasPodium":
			var c := StandardMaterial3D.new()
			c.albedo_texture = _tex(TEX_DIR + "concrete_slab_wall/basecolor.jpg")
			c.normal_enabled = true
			c.normal_texture = _tex(TEX_DIR + "concrete_slab_wall/normal.jpg")
			c.roughness_texture = _tex(TEX_DIR + "concrete_slab_wall/roughness.jpg")
			c.uv1_scale = Vector3(0.45, 0.45, 1.0)
			c.albedo_color = Color(0.5, 0.5, 0.52)  # photo concrete reads pale at night under the lamps
			c.vertex_color_use_as_albedo = true
			m = c
		"M_MasFoliage":
			var f := StandardMaterial3D.new()
			f.albedo_color = Color(0.1, 0.3, 0.1)
			f.roughness = 0.9
			f.vertex_color_use_as_albedo = true
			m = f
		"M_MasTimber":
			var t := StandardMaterial3D.new()
			t.albedo_color = Color(0.33, 0.19, 0.09)
			t.roughness = 0.65
			m = t
		"M_MasLedWarm":
			var l := StandardMaterial3D.new()
			l.albedo_color = Color(0.1, 0.07, 0.04)
			l.emission_enabled = true
			l.emission = Color(1.0, 0.68, 0.34)
			l.emission_energy_multiplier = 2.2
			m = l
		"M_MasSignA", "M_MasSignB":
			var sg := StandardMaterial3D.new()
			var tex: Texture2D = _tex(PROP_DIR + ("sign_a.png" if mat_name == "M_MasSignA" else "sign_b.png"))
			sg.albedo_texture = tex
			sg.roughness = 0.45
			sg.metallic = 0.1
			# retro-reflective sheeting under the street lamps: a self-light, never a glow (0.3 read dim and muddy at night;
			# 0.7 keeps the white text under the 1.2 glow threshold)
			sg.emission_enabled = true
			sg.emission_texture = tex
			sg.emission_energy_multiplier = 0.7
			m = sg
		_:
			var st := StandardMaterial3D.new()  # M_MasSteel and anything unnamed: dark painted steel
			st.albedo_color = Color(0.06, 0.065, 0.075)
			st.metallic = 0.7
			st.roughness = 0.42
			m = st
	m.resource_name = mat_name
	_mats[mat_name] = m
	return m
