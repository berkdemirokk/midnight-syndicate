extends Node3D
## Nisantasi boulevard trees (concept 05_Nisantasi): street trees in granite pits on the pavement, a warm in-ground
## uplight at every pit and string lights through the crowns at night. The race's Greenery (race_scene, every preset
## but Low) finds no room on these narrow pavements (its crown probe hits the facades), so this node plants its own:
## one tree on the pier between two neighbouring shop fronts of a first-row block, TREE_OUT_M in front of the facade,
## built by a Greenery of its own (its LOD MultiMeshes and leaf materials, the placements filled here). Lights: three
## MultiMeshes, the ground pool, the trunk haze (two crossed vertical glows) and the bulbs (ns_twinkle.gdshader), no
## light sources; night full, sunset dimmed, day off. Low: no trees, no lights (the race adds no Greenery there either).

const BULBS_PER_TREE: Dictionary = {"plane": 34, "street": 28, "judas": 18, "cypress": 10}
const CROWN: Dictionary = {"plane": Vector3(3.2, 7.0, 2.6), "street": Vector3(1.4, 4.2, 1.2), "judas": Vector3(2.0, 3.6, 1.4), "cypress": Vector3(0.9, 6.0, 3.0)}  ## radius, centre height, half height (m, at scale 1)
const BULB_M: float = 0.2
const POOL_RADIUS_M: float = 2.4
const HAZE_RADIUS_M: float = 3.6
const TINT: Color = Color(1.0, 0.7, 0.4)
const WAIT_FRAMES: int = 240
const TREE_OUT_M: float = 2.6   ## pit centre in front of the facade: the crown (1.5 m) stays clear of the balconies (1 m)
const TREE_SCALE: Vector2 = Vector2(1.25, 1.45)
const MIN_GAP_M: float = 4.0    ## shop fronts closer than this share a pier too narrow for a pit

var trees: int = 0  ## for tests and the capture log
var planted: int = 0  ## trees this node planted itself (0 when the race's Greenery had room)
var bulbs: int = 0
var _k: float = 0.0
var _frames: int = 0


func _ready() -> void:
	var tod: String = String(get_parent().get("time_of_day"))
	_k = 1.0 if tod == "night" else (0.45 if tod == "sunset" else 0.0)
	set_physics_process(Settings.get_preset_id() != "low")


func _physics_process(_delta: float) -> void:
	_frames += 1
	var g: Node = get_tree().root.find_child("Greenery", true, false)
	if g == null and _frames < WAIT_FRAMES:
		return   # the race adds it after the track
	set_physics_process(false)
	if g == null:
		return   # a dev track or a scene without the race: no trees
	var placed: Array = g.get("placements")
	if placed.is_empty():
		placed = _plant()
	if _k > 0.0 and not placed.is_empty():
		_build(placed)


## Pits on the piers between shop fronts (anchor_sign_* of the kit catalog), planted through a Greenery of our own.
func _plant() -> Array:
	var track: Node = get_parent()
	var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get("layout_path"))))
	var cat: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get("catalog_path"))))
	if not (lay is Dictionary and cat is Dictionary):
		return []
	var piers: Dictionary = {}  # asset -> Array[float] local x of the pier centres
	for b: Variant in (cat as Dictionary)["buildings"]:
		var xs: Array[float] = []
		for a: Variant in (b as Dictionary).get("anchors", []):
			if String((a as Dictionary)["name"]).begins_with("anchor_sign_"):
				xs.append(float((a as Dictionary)["position"][0]))
		xs.sort()
		var mids: Array[float] = []
		for i: int in xs.size() - 1:
			if xs[i + 1] - xs[i] >= MIN_GAP_M:
				mids.append((xs[i] + xs[i + 1]) * 0.5)
		if not mids.is_empty():
			piers[String((b as Dictionary)["id"])] = mids
	var rng := RandomNumberGenerator.new()
	rng.seed = 4407
	var out: Array[Dictionary] = []
	for v: Variant in (lay as Dictionary)["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) != "building" or not piers.has(String(d["asset"])):
			continue
		var bx := Transform3D(Basis(Vector3.UP, float(d["yaw"])), Vector3(d["position"][0], d["position"][1], d["position"][2]))
		for x: float in piers[String(d["asset"])]:
			var pos: Vector3 = bx * Vector3(x, 0.0, TREE_OUT_M)
			out.append({"species": "street", "pos": pos, "chunk": int(floor(pos.x / 240.0)) * 100 + int(floor(pos.z / 240.0)),
				"lateral": 0.0, "yaw": rng.randf() * TAU, "scale": rng.randf_range(TREE_SCALE.x, TREE_SCALE.y), "variant": 0})
	if out.is_empty():
		return []
	var own := Greenery.new()
	own.name = "BoulevardTrees"
	add_child(own)
	own.placements = out
	own.call("_build_nodes")   # Greenery's own LOD MultiMeshes and leaf materials; placement is ours
	planted = out.size()
	print("[NisantasiBoulevard] planted %d street trees" % planted)
	return out


func _build(placed: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var pool_xf: Array[Transform3D] = []
	var haze_xf: Array[Transform3D] = []
	var bulb_xf: Array[Transform3D] = []
	for p: Variant in placed:
		var d: Dictionary = p
		var species: String = String(d["species"])
		var pos: Vector3 = d["pos"]
		var sc: float = float(d.get("scale", 1.0))
		pool_xf.append(Transform3D(Basis.IDENTITY, pos + Vector3.UP * 0.05))
		var hz := pos + Vector3.UP * 3.4 * sc   # trunk and crown underside: the uplight reads on the leaves
		haze_xf.append(Transform3D(Basis.IDENTITY, hz))
		haze_xf.append(Transform3D(Basis(Vector3.UP, PI * 0.5), hz))
		var c: Vector3 = CROWN.get(species, CROWN["street"]) * sc
		for i: int in int(BULBS_PER_TREE.get(species, 16)):
			# on a loose shell of the crown (0.75-1 of the radius), so the bulbs read through the leaf edge
			var a: float = rng.randf() * TAU
			var y: float = rng.randf_range(-1.0, 1.0)
			var rr: float = c.x * rng.randf_range(0.75, 1.0) * sqrt(1.0 - y * y * 0.6)
			bulb_xf.append(Transform3D(Basis.IDENTITY, pos + Vector3(cos(a) * rr, c.y + y * c.z, sin(a) * rr)))
		trees += 1
	bulbs = bulb_xf.size()
	_glow("TreeUplightPool", pool_xf, POOL_RADIUS_M, 0.5 * _k, false)
	_glow("TreeUplightHaze", haze_xf, HAZE_RADIUS_M, 0.3 * _k, true)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * BULB_M
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/istanbul_nisantasi/ns_twinkle.gdshader") as Shader
	sm.set_shader_parameter("strength", 3.0 * _k)
	var mmi := _multimesh("TreeStringLights", q, bulb_xf, true)
	mmi.material_override = sm
	for i: int in bulb_xf.size():
		mmi.multimesh.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	print("[NisantasiBoulevard] trees %d, bulbs %d" % [trees, bulbs])


func _glow(node_name: String, xfs: Array[Transform3D], radius: float, strength: float, vertical: bool) -> void:
	var mesh: Mesh
	if vertical:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * radius * 2.0
		mesh = q
	else:
		var pl := PlaneMesh.new()
		pl.size = Vector2.ONE * radius * 2.0
		mesh = pl
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/glow_pool.gdshader") as Shader
	sm.set_shader_parameter("tint", TINT)
	sm.set_shader_parameter("strength", strength)
	sm.set_shader_parameter("radius_m", radius)
	sm.set_shader_parameter("vertical", vertical)
	_multimesh(node_name, mesh, xfs, false).material_override = sm


func _multimesh(node_name: String, mesh: Mesh, xfs: Array[Transform3D], custom: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i: int in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi
