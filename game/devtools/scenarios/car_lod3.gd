extends "res://devtools/scenarios/car_audit.gd"
## LOD3 distance check of all 30 catalog cars: ten cars per row, three rows, seen from far away with a narrow lens
## (so each car fills about the same pixels as at close range). Per row: LOD2 forced, LOD3 forced, and automatic
## distance switching at 130 m (LOD2) and 150 m (LOD3). A car that pops, shrinks or disappears at the switch shows as
## a gap or a size jump between the forced shots and the automatic one. Prints the active LOD per car.
##   -- --capture=car_lod3
## Shots (evidence/screens/car_draws/): lod3_row<r>_<mode>.

const PER_ROW: int = 10
const SPACING_M: float = 5.6
const FAR_M: float = 150.0
const NEAR_M: float = 130.0
const LENS_FOV: float = 12.5


func run() -> void:
	_root = Node3D.new()
	_root.name = "CarLod3"
	tree.root.add_child(_root)
	var we := WorldEnvironment.new()
	we.environment = ShowroomSet.make_environment()
	_root.add_child(we)
	_set = ShowroomSet.new()
	_root.add_child(_set)
	_set.build_studio()
	var sun := DirectionalLight3D.new()  # the studio lamps are local: a far car needs a sun to be seen at all
	sun.light_energy = 2.0
	sun.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
	_root.add_child(sun)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.55, 0.65)
	we.environment.ambient_light_energy = 0.8
	var floor_mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120.0, 40.0)
	floor_mi.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.18, 0.18, 0.2)
	floor_mi.material_override = floor_mat
	floor_mi.position.y = -0.02
	_root.add_child(floor_mi)
	_cam = Camera3D.new()
	_cam.fov = LENS_FOV
	_cam.far = 400.0
	_root.add_child(_cam)
	_cam.current = true
	var ids: Array[String] = []
	for d: Dictionary in CarCatalog.DEFAULT_CARS:
		ids.append(String(d["id"]))
	var cars: Array[CarLod] = []
	for i: int in ids.size():
		var car: CarLod = (load(CarCatalog.scene_path(ids[i])) as PackedScene).instantiate() as CarLod
		car.position = Vector3((float(i % PER_ROW) - (PER_ROW - 1) * 0.5) * SPACING_M, 0.0, 0.0)
		_root.add_child(car)
		cars.append(car)
	await cap.wait_frames(SETTLE_FRAMES)
	for row: int in 3:
		for i: int in cars.size():
			cars[i].visible = i / PER_ROW == row
		var eye := func(d: float) -> Vector3: return Vector3(0.0, 2.2, d)
		for mode: Array in [["lod2", FAR_M, 2], ["lod3", FAR_M, 3], ["auto130", NEAR_M, -1], ["auto150", FAR_M, -1]]:
			_aim_at(eye.call(mode[1]), Vector3(0.0, 0.7, 0.0))
			for car: CarLod in cars:
				car.set_forced(mode[2])
			await cap.wait_frames(SHOT_SETTLE_FRAMES)
			var lods: PackedInt32Array = []
			for i: int in range(row * PER_ROW, mini((row + 1) * PER_ROW, cars.size())):
				lods.append(cars[i].get_active_lod())
			print("[CAR_LOD3] row %d %s active LODs %s" % [row, mode[0], lods])
			await cap.shot("lod3_row%d_%s" % [row, mode[0]])
	for car: CarLod in cars:
		car.queue_free()
	await cap.wait_frames(SHOT_SETTLE_FRAMES)
