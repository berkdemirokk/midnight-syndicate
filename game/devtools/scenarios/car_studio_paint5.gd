extends "res://devtools/scenarios/car_studio_any.gd"
## Final premium paint review: one car (--car=<id>) on the studio stage in five paints (white, black, metallic grey,
## red, blue), each from the front, side, rear and front three-quarter. Shots: <paint>_<angle>, e.g. white_front34.
## Shots land in evidence/screens/car_studio_paint5 (copy them out between cars).

const PAINT5: Dictionary = {
	"white": Color(0.86, 0.86, 0.84),
	"black": Color(0.025, 0.025, 0.028),
	"grey": Color(0.36, 0.37, 0.39),
	"red": Color(0.557, 0.059, 0.118),
	"blue": Color(0.04, 0.09, 0.36),
}
const EYE_FRONT: Vector3 = Vector3(0.0, 1.05, 6.4)
const EYE_REAR: Vector3 = Vector3(0.0, 1.15, -6.4)


func run() -> void:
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
	for paint: String in PAINT5.keys():
		_car = _spawn_car(PAINT5[paint], false)
		await cap.wait_frames(SETTLE_FRAMES)
		for angle: Array in [["front", EYE_FRONT], ["side", EYE_SIDE], ["rear", EYE_REAR], ["front34", EYE_FRONT34]]:
			_aim(angle[1])
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("%s_%s" % [paint, angle[0]])
		_car.queue_free()
		await cap.wait_frames(2)
