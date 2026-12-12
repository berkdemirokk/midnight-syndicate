extends "res://devtools/scenarios/car_studio_yildirim.gd"
## Aurelion gate-1 review in ONE launch (studio stage, silver-grey and candy red): the six views of the evidence sheet plus
## close-ups of the nose, hood, lamps, tail, wheel, cabin and forced LOD1 / LOD2 at the distances a rival is seen from.
## --set=<name> restricts the batch (nose, body, wheel, cabin, tail, lod, all). Shots: <paint>_<view>.

const SILVER_PAINT: Color = Color(0.36, 0.38, 0.42)
const RED_PAINT: Color = Color(0.557, 0.059, 0.118)
const VIEWS: Array = [
	["front34", Vector3(-3.3, 1.1, 4.9), Vector3(0.0, 0.58, 0.0)],
	["rear34", Vector3(3.4, 1.2, -4.5), Vector3(0.0, 0.58, 0.0)],
	["side", Vector3(-5.8, 0.9, 0.0), Vector3(0.0, 0.58, 0.0)],
	["nose", Vector3(-1.5, 0.75, 4.5), Vector3(0.0, 0.42, 2.3)],
	["hood", Vector3(-1.1, 1.25, 3.6), Vector3(0.0, 0.55, 1.7)],
	["lamp", Vector3(-1.3, 0.65, 3.6), Vector3(-0.7, 0.38, 2.1)],
	["front", Vector3(0.0, 0.62, 5.6), Vector3(0.0, 0.42, 2.0)],
	["tail", Vector3(1.6, 1.0, -3.9), Vector3(0.0, 0.62, -2.3)],
	["wheel", Vector3(2.2, 0.55, 2.7), Vector3(0.83, 0.33, 1.32)],
	["flank", Vector3(-3.0, 0.85, 0.2), Vector3(0.0, 0.6, 0.2)],
	["cabin", Vector3(-2.4, 1.45, 1.6), Vector3(0.0, 1.0, -0.3)],
	["hero34", Vector3(-2.5, 0.95, 3.6), Vector3(0.0, 0.55, 0.3)],
]


func run() -> void:
	var which: String = "all"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			which = a.trim_prefix("--set=")
	_root = Node3D.new()
	_root.name = "CarStudio"
	tree.root.add_child(_root)
	var we := WorldEnvironment.new()
	we.environment = ShowroomSet.make_environment()
	_root.add_child(we)
	_set = ShowroomSet.new()
	_root.add_child(_set)
	_set.build_studio()
	_cam = Camera3D.new()
	_cam.fov = CAM_FOV
	_root.add_child(_cam)
	_cam.current = true
	for paint: Array in [["silver", SILVER_PAINT], ["red", RED_PAINT]]:
		if which != "all" and paint[0] == "red" and which != "red":
			continue
		_car = _spawn_car(paint[1], true)
		await cap.wait_frames(SETTLE_FRAMES)
		for v: Array in VIEWS:
			_aim_at(v[1], v[2])
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("%s_%s" % [paint[0], v[0]])
		_car.queue_free()
		await cap.wait_frames(2)
	for lod: int in [1, 2]:
		_car = _spawn_car(RED_PAINT, false)
		await cap.wait_frames(SETTLE_FRAMES)
		_car.set_forced(lod)
		for d: Array in [["close", Vector3(-2.5, 0.95, 3.6), Vector3(0.0, 0.55, 0.3)], ["mid", Vector3(-9.0, 1.3, 14.0), Vector3(0.0, 0.5, 0.0)], ["rear", Vector3(3.4, 1.2, -4.5), Vector3(0.0, 0.58, 0.0)]]:
			_aim_at(d[1], d[2])
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("lod%d_%s" % [lod, d[0]])
		_car.set_forced(-1)
		_car.queue_free()
		await cap.wait_frames(2)
