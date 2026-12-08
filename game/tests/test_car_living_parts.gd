extends "res://tests/test_case.gd"
## Living parts (Lane B, NFS/Asphalt study 2026-12-08): brake discs glow after hard braking from speed and cool down
## again; every M_BrakeDisc surface a built car draws (brake nodes and the wheel batch rig) wears the car's own
## emissive disc material; a model node named "wing" tilts up under braking.

const CARS: PackedStringArray = ["kestrel_strike", "noctra_sable"]
const FLAT_PLATE_CARS: PackedStringArray = ["bosfor_sahil", "bosfor_moda"]  ## added brakes are the flat wheel face

var _spawned: Array[Node] = []


func _build(id: String) -> ArcadeCar:
	var car: ArcadeCar = CarFactory.create(CarCatalog.scene_path(id), load("res://vehicles/specs/%s.tres" % id) as CarSpec, Color.RED)
	car.freeze = true
	add(car)
	_spawned.append(car)
	return car


func _discs(car: Node) -> Array[Material]:
	var out: Array[Material] = []
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_active_material(s)
			if m != null and m.resource_name == CarVisual.MAT_BRAKE_DISC and not out.has(m):
				out.append(m)
	return out


func test_brake_discs_glow_and_cool() -> void:
	for id: String in CARS:
		var car: ArcadeCar = _build(id)
		await frames(2)
		var cv: CarVisual = car.get_node(CarFactory.CAR_VISUAL_NAME) as CarVisual
		var discs: Array[Material] = _discs(car)
		check(discs.size() == 1, "%s: %d disc materials drawn, expected the car's one" % [id, discs.size()])
		var disc: StandardMaterial3D = discs[0] as StandardMaterial3D if discs.size() > 0 else null
		check(disc != null and disc.emission_enabled and disc.emission_energy_multiplier == 0.0, "%s: cold discs glow" % id)
		car.input.brake = 1.0
		for i: int in 30:  # 3 s of full braking from 150 km/h
			car.speed_kmh = 150.0
			cv._update_living_parts(0.1)
		metric("%s_heat_after_brake" % id, cv.disc_heat())
		check(cv.disc_heat() > 0.6 and disc != null and disc.emission_energy_multiplier > 1.0,
			"%s: 3 s of hard braking leaves heat %.2f" % [id, cv.disc_heat()])
		car.input.brake = 0.0
		for i: int in 100:  # 10 s off the brake
			cv._update_living_parts(0.1)
		check(cv.disc_heat() < 0.1 and disc != null and disc.emission_energy_multiplier < 0.05,
			"%s: discs still at heat %.2f 10 s after braking" % [id, cv.disc_heat()])
	await cleanup(_spawned)


func test_flat_wheel_face_plates_never_glow() -> void:
	for id: String in FLAT_PLATE_CARS:
		var car: ArcadeCar = _build(id)
		await frames(2)
		var cv: CarVisual = car.get_node(CarFactory.CAR_VISUAL_NAME) as CarVisual
		car.input.brake = 1.0
		for i: int in 30:
			car.speed_kmh = 150.0
			cv._update_living_parts(0.1)
		for m: Material in _discs(car):
			var sm: StandardMaterial3D = m as StandardMaterial3D
			check(sm != null and (not sm.emission_enabled or sm.emission_energy_multiplier == 0.0), "%s: the wheel face plate glows" % id)
	await cleanup(_spawned)


func test_wing_tilts_under_braking() -> void:
	var car: ArcadeCar = _build("kestrel_strike")
	var model: Node3D = car.find_children("*", "CarLod", true, false)[0] as Node3D
	await frames(2)
	var cv: CarVisual = car.get_node(CarFactory.CAR_VISUAL_NAME) as CarVisual
	var wing := Node3D.new()
	wing.name = CarVisual.WING_NAME
	model.add_child(wing)
	cv._wing = wing  # bound in setup() for a model that ships the node; attached here by hand
	cv._wing_rest = wing.basis
	car.input.brake = 1.0
	for i: int in 20:
		car.speed_kmh = 150.0
		cv._update_living_parts(0.1)
	var pitch: float = rad_to_deg(wing.basis.get_euler().x)
	check(absf(pitch - cv.wing_brake_deg) < 1.0, "wing at %.1f deg under full braking, expected %.1f" % [pitch, cv.wing_brake_deg])
	await cleanup(_spawned)
