extends "res://devtools/scenarios/car_studio_vanta.gd"
## Catalog audit: one car per run on the Vanta studio stage, four angles at LOD0 (LOD forced, so the pictures and the
## draw counts are the close-up model). Camera distance and height scale with the car's own bounds, so a small car and
## a long one fill the frame alike. Run once per car:
##   -- --capture=car_audit --car=<id> [--paint=<hex> | --factory-paint] [--views=review]
## Shots (evidence/screens/car_audit/): <id>_empty (car hidden, stage baseline), <id>_front34, <id>_side, <id>_rear34,
## <id>_top (high front). Each json carries perf.draw_calls and perf.primitives: the car's own cost is the angle shot
## minus the empty shot. Front is +z, as in car_studio_vanta.gd.

const AUDIT_LENGTHS: float = 1.35  ## camera distance in car lengths, or in car widths x2 when the car is wider
const LOD_FORCED: int = 0

## name, azimuth degrees (0 = front, negative = driver side in these scenes), elevation degrees
const ANGLES: Array[Array] = [
	["front34", -34.0, 10.0],
	["side", -90.0, 8.0],
	["rear34", 143.0, 10.0],
	["top", -25.0, 50.0],
]

## --views=review: the views of the final before/after sheets (front, front 3/4, side, rear 3/4, rear and roof) instead of ANGLES.
const REVIEW_ANGLES: Array[Array] = [
	["front", 0.0, 6.0],
	["front34", -34.0, 10.0],
	["side", -90.0, 8.0],
	["rear34", 143.0, 10.0],
	["rear", 180.0, 6.0],
	["roof", 0.0, 89.8],
]


func run() -> void:
	var id: String = _car_id()
	if id.is_empty():
		cap.fail("car_audit needs --car=<id>")
		return
	_root = Node3D.new()
	_root.name = "CarAudit"
	tree.root.add_child(_root)
	var we := WorldEnvironment.new()
	we.environment = ShowroomSet.make_environment()
	_root.add_child(we)
	_set = ShowroomSet.new()
	_root.add_child(_set)
	_set.build_studio(60.0, OS.get_cmdline_user_args().has("--views=review"))
	_cam = Camera3D.new()
	_cam.fov = CAM_FOV
	_root.add_child(_cam)
	_cam.current = true
	_car = _spawn_car(_audit_paint(), false)
	_car.set_forced(LOD_FORCED)
	for a: String in OS.get_cmdline_user_args():  # --hide=name,name: measurement only, hides those nodes of the car
		if a.begins_with("--nocast="):  # measurement only: these nodes stop casting shadows
			for nm: String in a.trim_prefix("--nocast=").split(","):
				for n: Node in _car.find_children(nm, "", true, false):
					(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if a.begins_with("--hide="):
			for nm: String in a.trim_prefix("--hide=").split(","):
				for n: Node in _car.find_children(nm, "", true, false):
					(n as Node3D).visible = false
	await cap.wait_frames(SETTLE_FRAMES)

	var box: AABB = _lod0_box(_car)
	var centre: Vector3 = box.get_center()
	var dist: float = AUDIT_LENGTHS * maxf(box.size.z, box.size.x * 2.0)
	print("[CAR_AUDIT] %s box size %s centre %s" % [id, box.size, centre])

	# The empty stage keeps its contact shadow, so the car's own draws are the difference from the car shots.
	_car.visible = false
	_aim_at(_eye(centre, dist, -34.0, 10.0), centre)
	await cap.wait_frames(SHOT_SETTLE_FRAMES)
	await cap.shot(id + "_empty")
	_car.visible = true

	for angle: Array in (REVIEW_ANGLES if OS.get_cmdline_user_args().has("--views=review") else ANGLES):
		var reach := dist * 1.24 if angle[0] == "roof" else dist
		_aim_at(_eye(centre, reach, angle[1], angle[2]), centre)
		await cap.wait_frames(SHOT_SETTLE_FRAMES)
		await cap.shot("%s_%s" % [id, angle[0]])

	_car.queue_free()
	await cap.wait_frames(SHOT_SETTLE_FRAMES)


## The paint from --paint=<hex> (the catalog sheet gives every car its own) or, with --factory-paint, the colour the
## shop shows the car in; the Vanta scenario's first paint otherwise.
func _audit_paint() -> Color:
	for a: String in OS.get_cmdline_user_args():
		if a == "--factory-paint":
			return BrandPaint.maker_paint(_car_id(), PAINTS[0])
		if a.begins_with("--paint="):
			return Color.from_string(a.trim_prefix("--paint="), PAINTS[0])
	return PAINTS[0]


## The car id from --car=<id>; empty when missing.
func _car_id() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--car="):
			return a.trim_prefix("--car=")
	return ""


func _car_scene() -> String:
	return CarCatalog.scene_path(_car_id())  # catalog path: atmaca_modified lives under bosfor_atmaca/


## Eye position for an azimuth and elevation around centre at the given distance.
func _eye(centre: Vector3, dist: float, azimuth_deg: float, elevation_deg: float) -> Vector3:
	var az: float = deg_to_rad(azimuth_deg)
	var el: float = deg_to_rad(elevation_deg)
	return centre + Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * dist


## Bounds of the LOD0 meshes in the car's own space.
func _lod0_box(car: CarLod) -> AABB:
	var lod0: Node = car.get_node_or_null("LOD0")
	if lod0 == null:
		cap.fail("no LOD0 node in " + car.scene_file_path)
		return AABB(Vector3(-1, 0, -1), Vector3(2, 1.4, 4.5))
	var box := AABB()
	var first: bool = true
	var inv: Transform3D = car.global_transform.affine_inverse()
	for n: Node in lod0.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var part: AABB = (inv * mi.global_transform) * mi.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box
