extends "res://tests/test_case.gd"
const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const K: float = 3.6
var st: float = 0.0

func _kb(car: ArcadeCar, target: float) -> void:
	var rate: float = lerpf(6.0, 2.2, clampf(car.speed_kmh / 286.0, 0.0, 1.0))
	if target == 0.0:
		rate *= 2.5
	st = move_toward(st, target, rate / 60.0)
	car.input.steer = st

func _touch(car: ArcadeCar, target: float) -> void:
	st = move_toward(st, target, 14.0 / 60.0)
	car.input.steer = st

func test_all_cars() -> void:
	var g := FlatWorld.make_ground(0.0)
	add(g)
	var d := DirAccess.open("res://vehicles/specs")
	var names: Array[String] = []
	for f: String in d.get_files():
		if f.ends_with(".tres"):
			names.append(f.get_basename())
	names.sort()
	for name: String in names:
		var line := "CARS %s |" % name
		for mode in ["kb", "touch"]:
			for sp: float in [60.0, 120.0, 200.0]:
				var car := ArcadeCar.new()
				car.spec = load("res://vehicles/specs/%s.tres" % name) as CarSpec
				add(car)
				car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0, 0.47, 0)))
				await frames(3)
				car.linear_velocity = -car.global_transform.basis.z * sp / K
				car.input.throttle = 1.0
				st = 0.0
				var slip_pk := 0.0
				var yaw_pk := 0.0
				var dr := false
				for i in 150:
					if mode == "kb":
						_kb(car, 1.0)
					else:
						_touch(car, 1.0)
					await frames(1)
					slip_pk = maxf(slip_pk, absf(car.drift_angle_deg))
					dr = dr or car.is_drifting
				var fin := car.speed_kmh
				line += " %s%d: slip=%.0f%s v=%.0f;" % [mode, int(sp), slip_pk, "D" if dr else "", fin]
				await cleanup([car])
		print("PROBE ", line)
	await cleanup([g])
