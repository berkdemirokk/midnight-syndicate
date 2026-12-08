extends Node3D
## Nisantasi shop light at night: warm light that spills out of every boutique window onto the pavement, and the uplight
## it throws on the stone above the fascia (owner reference docs/art/reference_pack_2026-12-04, 01: warm shop light).
## No light sources: unshaded additive quads with the shared glow_pool shader, one MultiMesh per kind, so the Low preset
## pays two draws and no light budget. Positions come from the shop fascia anchors (anchor_sign_*) of the first-row
## blocks in the kit catalog; the showroom, which has none, uses its glass front. Night full strength, sunset 40 %, day off.

const POOL_RADIUS_M: float = 4.6
const POOL_OUT_M: float = 3.8  ## pool centre in front of the facade: over the 3-4 m pavement and onto the kerb lane, past the barrier the race camera looks over
const POOL_STRENGTH: float = 0.4  ## the pool lights the marble pattern (ns_marble_pool) instead of a flat wash (lead review round 3)
const WASH_RADIUS_M: float = 3.8
const WASH_UP_M: float = 2.0  ## wash centre above the fascia anchor: the stone between the fascia and the first-floor sills
const WASH_STRENGTH: float = 0.34
const TINT: Color = Color(1.0, 0.74, 0.48)  ## warm white shop light (lead review 2026-12-08: the cool round-2 tint was rejected)
## blocks without fascia anchors: local shop-window centres (x, fascia height)
const EXTRA: Dictionary = {"bld_ns_s1r": [Vector2(0.0, 5.0)], "bld_ns_s1": [Vector2(0.0, 5.0)]}

var pools: int = 0  ## for tests and the capture log


func _ready() -> void:
	var track: Node = get_parent()
	var tod: String = String(track.get("time_of_day"))
	var k: float = 1.0 if tod == "night" else (0.4 if tod == "sunset" else 0.0)
	if k <= 0.0:
		return
	var layout_path: String = String(track.get("layout_path"))
	var catalog_path: String = String(track.get("catalog_path"))
	var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	var cat: Variant = JSON.parse_string(FileAccess.get_file_as_string(catalog_path))
	if not (lay is Dictionary and cat is Dictionary):
		push_warning("NisantasiShopLight: cannot read the layout or the catalog")
		return
	var shops: Dictionary = {}  # asset -> Array[Vector2] (x, fascia y) in building space
	for b: Variant in (cat as Dictionary)["buildings"]:
		var bd: Dictionary = b
		var pts: Array = []
		for a: Variant in bd.get("anchors", []):
			var ad: Dictionary = a
			if String(ad["name"]).begins_with("anchor_sign_"):
				pts.append(Vector2(float(ad["position"][0]), float(ad["position"][1])))
		if pts.is_empty() and EXTRA.has(String(bd["id"])):
			pts = EXTRA[String(bd["id"])]
		if not pts.is_empty():
			shops[String(bd["id"])] = pts
	var pool_xf: Array[Transform3D] = []
	var wash_xf: Array[Transform3D] = []
	for v: Variant in (lay as Dictionary)["instances"]:
		var d: Dictionary = v
		if String(d["kind"]) != "building" or not shops.has(String(d["asset"])):
			continue
		var bx := Transform3D(Basis(Vector3.UP, float(d["yaw"])), Vector3(d["position"][0], d["position"][1], d["position"][2]))
		for p: Vector2 in shops[String(d["asset"])]:
			pool_xf.append(bx * Transform3D(Basis.IDENTITY, Vector3(p.x, 0.06, POOL_OUT_M)))
			wash_xf.append(bx * Transform3D(Basis.IDENTITY, Vector3(p.x, p.y + WASH_UP_M, 0.18)))
	pools = pool_xf.size()
	_add("ShopPools", pool_xf, POOL_RADIUS_M, POOL_STRENGTH * k, false)
	_add("ShopWash", wash_xf, WASH_RADIUS_M, WASH_STRENGTH * k, true)


func _add(node_name: String, xfs: Array[Transform3D], radius: float, strength: float, vertical: bool) -> void:
	if xfs.is_empty():
		return
	var mesh: Mesh
	if vertical:
		var q := QuadMesh.new()  # XY plane, faces +Z: the street side of the block
		q.size = Vector2.ONE * radius * 2.0
		mesh = q
	else:
		var pl := PlaneMesh.new()  # XZ plane
		pl.size = Vector2.ONE * radius * 2.0
		mesh = pl
	var sm := ShaderMaterial.new()
	# floor pools light the marble under them (ns_boulevard sets the stone look and the street yaw per pool)
	sm.shader = load("res://shaders/glow_pool.gdshader" if vertical else "res://world/istanbul_nisantasi/ns_marble_pool.gdshader") as Shader
	sm.set_shader_parameter("tint", TINT)
	sm.set_shader_parameter("strength", strength)
	sm.set_shader_parameter("radius_m", radius)
	sm.set_shader_parameter("vertical", vertical)
	sm.set_shader_parameter("out_m", POOL_OUT_M)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not vertical
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i: int in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = sm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
