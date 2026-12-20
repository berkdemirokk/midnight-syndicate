class_name CarBadge
extends RefCounted
## Maker emblem on the car itself: two Decal nodes under LOD0, one on the bonnet just behind the nose (projecting down)
## and one on the tail panel above the plate (projecting forward). Positions come from the LOD0 mesh AABB, no raycasts.
## The decals fade out beyond LOD0's range, only touch the car's own render layers and stay inside the car's AABB.
## Model space: the imported car scene faces +Z, so the nose is the AABB's far z end.

const FRONT_NAME: String = "BadgeFront"
const REAR_NAME: String = "BadgeRear"
const SIZE_M: float = 0.16  ## emblem edge length
const FRONT_BACK_M: float = 0.5  ## emblem centre this far behind the nose tip
const REAR_IN_M: float = 0.2  ## rear decal box centre this far in front of the tail tip (the box reaches 0.05 m behind it)
const DEPTH_M: float = 0.5  ## projection depth of both decals
const FRONT_HEIGHT: float = 0.55  ## fraction of body height where the bonnet decal box is centred
const REAR_HEIGHT: float = 0.6  ## the plate sits lower: the emblem goes above it
## Tails whose plate sits under a nearly flat deck: the box above the plate printed the emblem over the deck and its louvres
## as a long smear. Emblem centre in model space, on the flat lip under the exhaust tips (centre line, y 0.25-0.35 m), smaller
## and with a box only REAR_SPOT_DEPTH_M deep.
const REAR_SPOTS: Dictionary = {"bosfor_yildirim": Vector3(0.0, 0.3, -2.115), "kestrel_vanta": Vector3(0.0, 0.715, -2.081)}
const REAR_SPOT_SIZE_M: float = 0.1
const REAR_SPOT_DEPTH_M: float = 0.12
const LUMESSA_DEPTH_M: float = 0.018  ## the black backing is 36 mm behind the badge mount and caught a second decal
const FADE_BEGIN_M: float = 18.0  ## LOD0 ends at 22 m: the decal is gone before the far LODs show
const FADE_LEN_M: float = 4.0
const CAR_LAYERS: int = 1 | CarLod.DETAIL_LAYER_BIT  ## LOD0 meshes: the default bit, or the detail bit once the mirror copies exist


## Catalog car id of a car scene root ("" for police, traffic and the dev mule).
static func car_id_of(root: Node) -> String:
	if root == null or root.scene_file_path == "":
		return ""
	for c: Dictionary in CarCatalog.ALL_CARS:
		if CarCatalog.scene_path(str(c["id"])) == root.scene_file_path:
			return str(c["id"])
	return ""


## Adds the two decals under root's LOD0 and returns them (empty when the maker has no emblem, there is no LOD0, or the
## Low preset is on and force is false). Replaces decals from an earlier call.
static func attach(root: Node3D, car_id: String, force: bool = false) -> Array[Decal]:
	var out: Array[Decal] = []
	var lod: Node3D = root.get_node_or_null("LOD0") as Node3D
	var tex: Texture2D = CarBrands.emblem(car_id)
	if lod == null or tex == null or (not force and Settings.get_preset_id() == "low"):
		return out
	for nm: String in [FRONT_NAME, REAR_NAME]:
		var old: Node = lod.get_node_or_null(nm)
		if old != null:
			old.free()
	var box: AABB = body_aabb(lod)
	if box.size == Vector3.ZERO:
		return out
	var cx: float = box.position.x + box.size.x * 0.5
	var front := _decal(FRONT_NAME, tex)
	front.size = Vector3(SIZE_M, DEPTH_M, SIZE_M)
	front.position = Vector3(cx, box.position.y + box.size.y * FRONT_HEIGHT, box.end.z - FRONT_BACK_M)
	lod.add_child(front)
	var rear := _decal(REAR_NAME, tex)
	rear.size = Vector3(SIZE_M, DEPTH_M, SIZE_M)
	var rear_y: float = box.position.y + box.size.y * REAR_HEIGHT
	var rear_x: float = cx
	var plate: AABB = _plate_aabb(lod)
	if plate.size != Vector3.ZERO and plate.position.z < box.position.z + box.size.z * 0.5:  # a plate on the tail: sit just above it
		rear_y = plate.end.y + SIZE_M * 0.75
		rear_x = plate.position.x + plate.size.x * 0.5
	rear.position = Vector3(rear_x, rear_y, box.position.z + REAR_IN_M)
	if REAR_SPOTS.has(car_id):
		rear.position = REAR_SPOTS[car_id]
		var depth := LUMESSA_DEPTH_M if car_id == "kestrel_vanta" else REAR_SPOT_DEPTH_M
		rear.size = Vector3(REAR_SPOT_SIZE_M, depth, REAR_SPOT_SIZE_M)
	rear.basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, PI)  # local -Y (the projection) points forward, +Z; the picture's top (local -Z) up
	lod.add_child(rear)
	out.append(front)
	out.append(rear)
	return out


## Union of the visible body meshes of lod, in lod's local space (collision proxies "col_*" left out).
static func body_aabb(lod: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for n: Node in lod.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.visible or String(mi.name).begins_with("col"):
			continue
		var xf: Transform3D = mi.transform
		var p: Node = mi.get_parent()
		while p != null and p != lod:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var b: AABB = xf * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Bounds of the M_Plate surfaces in lod's local space (zero size when the car has none).
static func _plate_aabb(lod: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for n: Node in lod.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or String(mi.name).begins_with("col"):
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if m == null or m.resource_name != "M_Plate":
				continue
			var xf: Transform3D = mi.transform
			var p: Node = mi.get_parent()
			while p != null and p != lod:
				xf = (p as Node3D).transform * xf
				p = p.get_parent()
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v: Vector3 in verts:
				var w: Vector3 = xf * v
				box = AABB(w, Vector3.ZERO) if first else box.expand(w)
				first = false
	return box


static func _decal(nm: String, tex: Texture2D) -> Decal:
	var d := Decal.new()
	d.name = nm
	d.texture_albedo = tex
	d.cull_mask = CAR_LAYERS
	d.normal_fade = 0.4  # steep surfaces (the nose, the roof pillars) keep the paint
	d.distance_fade_enabled = true
	d.distance_fade_begin = FADE_BEGIN_M
	d.distance_fade_length = FADE_LEN_M
	return d
