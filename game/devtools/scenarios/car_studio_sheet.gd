extends "res://devtools/scenarios/car_studio_paint5.gd"
## Paint batch review in ONE launch: every car of --cars=a,b,c on the studio stage, white and metallic grey, front
## three-quarter (the angle that shows lumps on the shoulders); --rear adds the rear three-quarter, --tag=<suffix> names
## a before/after pass. Shots: <car>_<paint>_front34<tag>.

var _sheet_car: String = ""


func _car_scene() -> String:
	return CarCatalog.scene_path(_sheet_car)  # atmaca_modified lives in bosfor_atmaca/


func run() -> void:
	var cars: PackedStringArray = []
	var rear: bool = false
	var tag: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cars="):
			cars = a.trim_prefix("--cars=").split(",", false)
		elif a == "--rear":  # also the rear three-quarter
			rear = true
		elif a.begins_with("--tag="):  # shot name suffix, e.g. _before
			tag = a.trim_prefix("--tag=")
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
	for id: String in cars:
		_sheet_car = id
		for paint: String in ["white", "grey"]:
			_car = _spawn_car(PAINT5[paint], false)
			await cap.wait_frames(SETTLE_FRAMES)
			_aim(EYE_FRONT34)
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("%s_%s_front34%s" % [id, paint, tag])
			if rear:
				_aim(EYE_REAR34)
				await cap.wait_frames(SHOT_SETTLE_FRAMES)
				await cap.shot("%s_%s_rear34%s" % [id, paint, tag])
			_car.queue_free()
			await cap.wait_frames(2)
