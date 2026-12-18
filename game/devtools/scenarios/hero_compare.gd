extends "res://devtools/scenarios/car_studio_sheet.gd"
## Hero comparison in ONE launch: every car of --cars=a,b,c (default the three heroes) on the studio stage in the SAME
## neutral silver-grey paint, the SAME rim and caliper colour and with every lamp dark (no emission anywhere on the car),
## from the same five camera marks: side, front34, rear34, front, rear. Judges silhouette and form, not livery or lights.
## Shots: <car>_<view>.

const HEROES: PackedStringArray = ["noctra_sable", "kestrel_vanta", "bosfor_yildirim"]
const SILVER: Color = Color(0.52, 0.53, 0.55)
const RIM: Color = Color(0.16, 0.16, 0.17)  ## dark gunmetal: the wheel design reads against the silver body
const CALIPER: Color = Color(0.22, 0.22, 0.23)


func run() -> void:
	var cars: PackedStringArray = HEROES
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cars="):
			cars = a.trim_prefix("--cars=").split(",", false)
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
		_car = _spawn_car(SILVER, false)
		CarMaterials.set_paint(_car, SILVER)
		CarMaterials.set_rim_color(_car, RIM)
		CarMaterials.set_caliper(_car, CALIPER)
		_lamps_dark(_car)
		await cap.wait_frames(SETTLE_FRAMES)
		for view: Array in [["side", EYE_SIDE], ["front34", EYE_FRONT34], ["rear34", EYE_REAR34], ["front", EYE_FRONT], ["rear", EYE_REAR]]:
			_aim(view[1])
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			await cap.shot("%s_%s" % [id, view[0]])
		_car.queue_free()
		await cap.wait_frames(2)


## Every emissive surface of this car gets its own copy with the emission off (head, tail, any glowing trim), and every
## decal its emission at zero. Copies only: the shared lamp materials of other cars are untouched.
func _lamps_dark(car: Node) -> void:
	var dark_of: Dictionary = {}
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m == null or not m.emission_enabled:
				continue
			if not dark_of.has(m):
				var d: StandardMaterial3D = m.duplicate() as StandardMaterial3D
				d.emission_enabled = false
				dark_of[m] = d
			mi.set_surface_override_material(s, dark_of[m])
	for n: Node in car.find_children("*", "Decal", true, false):
		(n as Decal).emission_energy = 0.0
	print("[hero_compare] %s: %d emissive materials switched off" % [_sheet_car, dark_of.size()])
