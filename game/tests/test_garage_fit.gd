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


func test_measured_fit_frames_the_car_in_the_free_rect() -> void:
	# desktop 16:9 and the iPhone 19.5:9 canvas (1080 px base): the car fills the free rect between the stat column, the
	# panel, the top bar and the collection strip in every preset, and never runs under them
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(2341, 1080)]:
		MSTheme.set_phone(size.x > 2000)
		var sv := SubViewport.new()
		sv.size = size
		tree.root.add_child(sv)
		var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
		sv.add_child(g)
		await frames(4)
		var free: Rect2 = g.get_hud().car_rect()
		check(free.size.x > size.x * 0.3, "%s: a free rect is measured (%s)" % [size, free])
		if size.x == 1920:
			check(free.size.x >= size.x * 0.53, "desktop: the free rect leaves the car at least 53 %% of the width (%.0f px)" % free.size.x)
		for view: String in GarageOrbit.PRESETS:
			var r: Rect2 = g.car_screen_rect(view)
			var air: float = free.size.x * 0.03
			var at_limit: bool = float(g.orbit.preset_pose(view)["dist"]) >= g.orbit.max_dist - 0.001
			check(r.position.x >= free.position.x - air and r.end.x <= free.end.x + air and r.position.y >= free.position.y - air and r.end.y <= free.end.y + air, "%s %s: car %s stays in the free rect %s" % [size, view, r, free])
			var fill: float = g.fit_fill(view)  # the front view is framed smaller on purpose (garage.gd FIT_FILL)
			check(at_limit or r.size.x >= free.size.x * fill * 0.9 or r.size.y >= free.size.y * fill * 0.9, "%s %s: car %s fills %.2f of the free rect %s" % [size, view, r, fill, free])
			check(r.size.x <= free.size.x * fill * 1.03 and r.size.y <= free.size.y * fill * 1.03, "%s %s: car %s is larger than %.2f of the free rect %s" % [size, view, r, fill, free])
		sv.queue_free()
		await frames(1)
	MSTheme.set_phone(false)
