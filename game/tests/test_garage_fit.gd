extends "res://tests/test_case.gd"
## Garage framing: the preset views pull back for a longer car so it stays in the free band between the stat column
## and the right panel (GarageOrbit.fit_dist), and the unfitted orbit keeps the written preset distances.

const BAND_1080P: float = 0.469 * 1.2235  ## free band (480..1380 px of 1920) times the visible width per metre at 38 degrees, 16:9


func _orbit(car: Vector2) -> GarageOrbit:
	var o := GarageOrbit.new()
	o.min_dist = 4.6
	o.max_dist = 10.5
	o.car_size = car
	o.band_per_m = BAND_1080P
	return o


func test_presets_fit_a_short_and_a_long_car() -> void:
	var short: GarageOrbit = _orbit(Vector2(1.98, 4.0))
	var long: GarageOrbit = _orbit(Vector2(1.95, 5.4))
	for view: String in ["overview", "rear34", "side", "front"]:
		var yaw: float = float(GarageOrbit.PRESETS[view]["yaw"])
		var ds: float = float(short.preset_pose(view)["dist"])
		var dl: float = float(long.preset_pose(view)["dist"])
		check(ds >= float(GarageOrbit.PRESETS[view]["dist"]) - 0.001, "%s: the fit never moves the camera closer than the preset" % view)
		check(dl >= ds - 0.001, "%s: the 5.4 m car is not framed closer than the 4.0 m car (%.2f, %.2f)" % [view, dl, ds])
		for o: GarageOrbit in [short, long]:
			var d: float = float(o.preset_pose(view)["dist"])
			var wide: float = o.car_size.y * absf(sin(yaw)) + o.car_size.x * absf(cos(yaw))
			# inside the band with air; the side view of the 5.4 m car is held by the 10.5 m orbit limit (2 % short of the air)
			check(wide <= d * BAND_1080P * 1.001 or d >= o.max_dist - 0.001, "%s: a %.1f m car fits the band at %.2f m" % [view, o.car_size.y, d])
	check(float(long.preset_pose("overview")["dist"]) > float(short.preset_pose("overview")["dist"]) + 1.0, "the long car's overview is clearly further back")


func test_orbit_without_a_fit_keeps_the_preset_distances() -> void:
	var o := GarageOrbit.new()
	o.min_dist = 4.6
	o.max_dist = 10.5
	check(o.fit_dist(1.0) == 0.0, "no band set: no fit")
	for view: String in GarageOrbit.PRESETS:
		check(absf(float(o.preset_pose(view)["dist"]) - float(GarageOrbit.PRESETS[view]["dist"])) < 0.001, "%s keeps its written distance" % view)
