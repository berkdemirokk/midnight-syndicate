extends "res://tests/test_case.gd"
## Speed against time from rest, full throttle on flat ground, one car per class (feel-first brief 2026-12-08):
## the early cars (street, muscle) reach the 180-260 km/h band within ~8 s, the speed ranking between classes holds,
## and nitro gives a clear burst. Every number is printed (SPEED ...) and kept as a metric.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const HZ: int = 60
const MARKS_S: Array[float] = [3.0, 8.0, 10.0]
## One car per class, slowest class first. The 8 s speed must not fall as the class rises (ranking).
## 2026-12-15 (directive #055): the free starter is the slowest car off the line (top 240, 0-100 4.8 s, 0-200 13 s), so it sits second, above the
## cheapest car and below every purchase whose 8 s speed is higher.
const CARS: Array[String] = ["atmaca_modified", "noctra_sable", "bosfor_galata", "noctra_vela", "arden_bruiser", "kestrel_lynx", "kestrel_gtr", "kestrel_apex", "bosfor_yildirim"]
const EARLY_CARS: Array[String] = ["noctra_sable", "arden_bruiser"]  ## street and muscle: the first-hour grid
const EARLY_8S_KMH: Array[Vector2] = [Vector2(130.0, 170.0), Vector2(180.0, 260.0)]  ## starter: 0-200 in 13-16 s puts it near 145 km/h at 8 s (was 180-260 at 286 km/h top)
const NITRO_BURST_KMH: Array[float] = [40.0, 60.0]  ## extra speed 3 s into a nitro burn started at 5 s
const NITRO_ON_S: float = 5.0
const NITRO_READ_S: float = 8.0


func _spawn(spec_name: String) -> ArcadeCar:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/%s.tres" % spec_name) as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
	return car


## Speeds (km/h) at MARKS_S from rest; nitro held from NITRO_ON_S when nitro is true. Last entry: speed at NITRO_READ_S.
func _run(spec_name: String, nitro: bool) -> Array[float]:
	var car: ArcadeCar = _spawn(spec_name)
	var out: Array[float] = []
	var at8: float = 0.0
	var last: int = int(MARKS_S[-1] * HZ)
	for tick: int in last:
		car.input.throttle = 1.0
		car.input.nitro = nitro and float(tick) / HZ >= NITRO_ON_S
		await frames(1)
		var t: float = float(tick + 1) / HZ
		for m: float in MARKS_S:
			if is_equal_approx(t, m):
				out.append(car.speed_kmh)
		if is_equal_approx(t, NITRO_READ_S):
			at8 = car.speed_kmh
	out.append(at8)
	await cleanup([car])
	return out


func test_speed_against_time_per_class() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var prev8: float = 0.0
	for spec_name: String in CARS:
		var s: Array[float] = await _run(spec_name, false)
		var n: Array[float] = await _run(spec_name, true)
		var burst: float = n[-1] - s[-1]
		print("SPEED %-16s 3s %5.1f  8s %5.1f  10s %5.1f km/h  nitro +%4.1f at 8s" % [spec_name, s[0], s[1], s[2], burst])
		metric(spec_name + "_kmh_3s", s[0])
		metric(spec_name + "_kmh_8s", s[1])
		metric(spec_name + "_kmh_10s", s[2])
		metric(spec_name + "_nitro_burst_kmh", burst)
		if spec_name in EARLY_CARS:
			var band: Vector2 = EARLY_8S_KMH[EARLY_CARS.find(spec_name)]
			check_range(s[1], band.x, band.y, spec_name + " km/h at 8 s")
			check_range(burst, NITRO_BURST_KMH[0], NITRO_BURST_KMH[1], spec_name + " nitro burst km/h")
		check(s[1] >= prev8, "%s at 8 s %.1f km/h falls below the class before it (%.1f): ranking broken" % [spec_name, s[1], prev8])
		prev8 = s[1]
	await cleanup([ground])


## Directive #055 A: the starter's pace. 0-100 km/h in 4.5-5.0 s, 0-200 in 13-16 s, top speed 240, nitro top speed 260.
func test_starter_pace_targets() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var car: ArcadeCar = _spawn("noctra_sable")
	var t100: float = -1.0
	var t200: float = -1.0
	var top: float = 0.0
	for tick: int in 30 * HZ:
		car.input.throttle = 1.0
		await frames(1)
		var t: float = float(tick + 1) / HZ
		if t100 < 0.0 and car.speed_kmh >= 100.0:
			t100 = t
		if t200 < 0.0 and car.speed_kmh >= 200.0:
			t200 = t
		top = maxf(top, car.speed_kmh)
	metric("starter_0_100_s", snappedf(t100, 0.01))
	metric("starter_0_200_s", snappedf(t200, 0.01))
	metric("starter_top_kmh", snappedf(top, 0.1))
	check_range(t100, 4.5, 5.0, "starter 0-100 km/h seconds")
	check_range(t200, 13.0, 16.0, "starter 0-200 km/h seconds")
	check_range(top, 238.0, 242.0, "starter top speed km/h")
	var nitro_top: float = 0.0
	for tick: int in 6 * HZ:
		car.input.throttle = 1.0
		car.input.nitro = true
		await frames(1)
		nitro_top = maxf(nitro_top, car.speed_kmh)
	metric("starter_nitro_top_kmh", snappedf(nitro_top, 0.1))
	check_range(nitro_top, 256.0, 264.0, "starter nitro top speed km/h")
	await cleanup([car, ground])
