extends "res://tests/test_case.gd"
## Living parts (Lane B, NFS/Asphalt study 2026-12-08): a dim glow ring on each brake disc's friction zone after hard
## braking from speed only, gone a few seconds later; flat wheel-face plates get none; a model node named "wing" tilts
## up under braking (tested on a synthetic wing; Lumessa has none).

const CARS: PackedStringArray = ["kestrel_strike", "noctra_sable"]
const FLAT_PLATE_CARS: PackedStringArray = ["bosfor_sahil", "bosfor_moda"]  ## added brakes are the flat wheel face

var _spawned: Array[Node] = []


func _build(id: String) -> ArcadeCar:
	var car: ArcadeCar = CarFactory.create(CarCatalog.scene_path(id), load("res://vehicles/specs/%s.tres" % id) as CarSpec, Color.RED)
	car.freeze = true
	add(car)
	_spawned.append(car)
	return car


func _rings(car: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in car.find_children("DiscGlow*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


func _brake(cv: CarVisual, car: ArcadeCar, brake: float, kmh: float, seconds: float) -> void:
	car.input.brake = brake
	for i: int in int(seconds * 10.0):
		car.speed_kmh = kmh
		cv._update_living_parts(0.1)


func test_brake_discs_glow_only_after_hard_braking() -> void:
	for id: String in CARS:
		var car: ArcadeCar = _build(id)
		await frames(2)
		var cv: CarVisual = car.get_node(CarFactory.CAR_VISUAL_NAME) as CarVisual
		var rings: Array[MeshInstance3D] = _rings(car)
		check(rings.size() == 4, "%s: %d disc glow rings, expected 4" % [id, rings.size()])
		check(rings.all(func(r: MeshInstance3D) -> bool: return not r.visible), "%s: cold discs glow" % id)
		_brake(cv, car, 0.3, 150.0, 3.0)
		check(cv.disc_heat() < 0.05, "%s: a light brake heats the discs to %.2f" % [id, cv.disc_heat()])
		_brake(cv, car, 1.0, 60.0, 3.0)
		check(cv.disc_heat() < 0.05, "%s: hard braking at 60 km/h heats the discs to %.2f" % [id, cv.disc_heat()])
		_brake(cv, car, 1.0, 150.0, 2.0)
		metric("%s_heat_after_brake" % id, cv.disc_heat())
		check(cv.disc_heat() > 0.6 and rings.all(func(r: MeshInstance3D) -> bool: return r.visible),
			"%s: 2 s of hard braking from 150 km/h leaves heat %.2f" % [id, cv.disc_heat()])
		_brake(cv, car, 0.0, 40.0, 4.0)
		check(rings.all(func(r: MeshInstance3D) -> bool: return not r.visible), "%s: discs still glow 4 s after braking" % id)
	await cleanup(_spawned)


func test_flat_wheel_face_plates_never_glow() -> void:
	for id: String in FLAT_PLATE_CARS:
		var car: ArcadeCar = _build(id)
		await frames(2)
		check(_rings(car).is_empty(), "%s: the wheel face plate got a glow ring" % id)
	await cleanup(_spawned)


## Posed every frame with the tick fraction in them: the engine must not blend them with the frame before as well, or body and wheels tremble.
func test_posed_parts_are_not_interpolated_twice() -> void:
	for id: String in FLAT_PLATE_CARS:
		var car: ArcadeCar = _build(id)
		await frames(2)
		var visual := car.get_node("Visual") as Node3D
		check(car.is_physics_interpolated() and not visual.is_physics_interpolated(), "%s: the car must be interpolated, its posed body not" % id)
		for n: Node in car.find_children("wheel_*", "MeshInstance3D", true, false):
			check(not n.is_physics_interpolated(), "%s: %s is interpolated twice" % [id, n.name])
	await cleanup(_spawned)


func test_wing_tilts_under_braking() -> void:
	## No catalog car ships a "wing" node any more (Lumessa has none, as its design sheet), so the behaviour is tested on a
	## car with a synthetic wing node added to its model, bound by a CarVisual the way a model wing is bound by name.
	var car: ArcadeCar = _build("kestrel_strike")
	await frames(2)
	var model: Node3D = (car.get_node(CarFactory.CAR_VISUAL_NAME) as CarVisual)._model
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = CarVisual.WING_NAME
	node.mesh = BoxMesh.new()
	model.add_child(node)
	var cv: CarVisual = CarVisual.new()
	car.add_child(cv)
	cv.setup(car, model)
	check(cv._wing == node, "the synthetic wing node is bound by name")
	if cv._wing != node:
		await cleanup(_spawned)
		return
	var wing: Node3D = cv._wing
	car.input.brake = 1.0
	for i: int in 20:
		car.speed_kmh = 150.0
		cv._update_living_parts(0.1)
	var pitch: float = rad_to_deg(wing.basis.get_euler().x)
	check(absf(pitch - cv.wing_brake_deg) < 1.0, "wing at %.1f deg under full braking, expected %.1f" % [pitch, cv.wing_brake_deg])
	await cleanup(_spawned)


func test_lumessa_has_no_wing() -> void:
	var car: ArcadeCar = _build("kestrel_vanta")  # the design sheet has no rear wing
	await frames(2)
	var cv: CarVisual = car.get_node(CarFactory.CAR_VISUAL_NAME) as CarVisual
	check(cv._wing == null, "kestrel_vanta binds a wing node")
	check(car.find_child(CarVisual.WING_NAME, true, false) == null, "kestrel_vanta ships a node named wing")
	await cleanup(_spawned)
