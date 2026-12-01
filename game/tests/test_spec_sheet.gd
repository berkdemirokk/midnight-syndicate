extends "res://tests/test_case.gd"
## The spec sheet the garage shows (res://vehicles/spec_sheet.json: 0-100 km/h and peak power per catalog car) is
## measured, not written by hand: every catalog car launches side by side on flat ground here, and the shipped numbers
## must match what the physics does. Regenerate the file from this test's metrics after a tuning change.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const HZ: float = 60.0
const SPACING_M: float = 8.0
const RUN_S: float = 16.0
const TOL_S: float = 0.25


func test_sheet_matches_measured_launch() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var ids: Array[String] = []
	for c: Dictionary in CarCatalog.DEFAULT_CARS:
		ids.append(str(c["id"]))
	var cars: Array[ArcadeCar] = []
	for i: int in ids.size():
		var car := ArcadeCar.new()
		car.spec = load(CarCatalog.spec_path(ids[i])) as CarSpec
		add(car)
		car.reset_to(Transform3D(Basis.IDENTITY, Vector3((float(i) - float(ids.size()) * 0.5) * SPACING_M, car.spec.wheel_radius_rear + 0.1, 0.0)))
		car.input.throttle = 1.0
		cars.append(car)
	var t100: Array[float] = []
	t100.resize(ids.size())
	t100.fill(-1.0)
	for tick: int in int(RUN_S * HZ):
		await frames(1)
		for i: int in cars.size():
			if t100[i] < 0.0 and cars[i].speed_kmh >= 100.0:
				t100[i] = float(tick + 1) / HZ
	var sheet: Dictionary = SpecSheet.data()
	for i: int in ids.size():
		metric(ids[i] + "_0_100_s", snappedf(t100[i], 0.01))
		metric(ids[i] + "_hp", SpecSheet.peak_hp(cars[i].spec))
		check(t100[i] > 0.0, "%s never reached 100 km/h in %d s" % [ids[i], int(RUN_S)])
		var row: Dictionary = sheet.get(ids[i], {})
		check(not row.is_empty(), "%s has no spec sheet row" % ids[i])
		if not row.is_empty():
			check(absf(float(row["t100"]) - t100[i]) <= TOL_S, "%s: sheet says %.2f s, measured %.2f s" % [ids[i], float(row["t100"]), t100[i]])
	var all: Array[Node] = [ground]
	for car: ArcadeCar in cars:
		all.append(car)
	await cleanup(all)
