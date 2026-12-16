extends "res://tests/test_case.gd"
## Feel-first FX pass (lane B, 2026-12-08): nitro air trail, daylight nitro, impact debris and
## daylight drift smoke. No screen-space effect is added (owner ban on screen-edge and radial blur).


func test_air_trail_shows_with_nitro_and_fades() -> void:
	var car := ArcadeCar.new()
	car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
	add(car)
	var t := AirTrail.new()
	t.car = car
	t.corners = PackedVector3Array([Vector3(-0.8, 0.4, 2.0), Vector3(0.8, 0.4, 2.0)])
	car.add_child(t)
	await frames(1)
	check(not t.is_showing(), "trail visible before nitro")
	t.set_active(true)
	await frames(3)
	check(t.is_showing(), "trail hidden while nitro burns")
	t.set_active(false)
	await frames(int((AirTrail.FADE_S + 0.25) * 60.0))
	check(not t.is_showing(), "trail still visible after the fade")
	await cleanup([car])


## An 18 m ribbon ran past the chase camera as white slabs (fx_feel 2026-12-08): the drawn trail stops at MAX_LEN_M.
func test_air_trail_length_is_capped() -> void:
	var t := AirTrail.new()
	t.corners = PackedVector3Array([Vector3.ZERO])
	add(t)
	await frames(1)
	t._fade = 1.0
	t._active = true
	for k: int in AirTrail.SAMPLES:
		t._hist.append(PackedVector3Array([Vector3(0.0, 0.0, 1.5 * k)]))
	t._build(true)
	var far: float = 0.0
	for v: Vector3 in t._im.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		far = maxf(far, v.z)
	check(far > 0.0 and far <= AirTrail.MAX_LEN_M + 0.001, "trail reaches %.2f m, cap %.2f m" % [far, AirTrail.MAX_LEN_M])
	await cleanup([t])


## Career bot taksim_reverse 2026-12-11: "No vertices were added, surface can't be created" (air_trail.gd _build). Nitro
## on and the car pinned (nose-on against the tram) while still reporting speed: every sample sat on one point and the
## surface closed empty. A trail with only zero-length segments draws no surface.
func test_air_trail_held_still_draws_no_empty_surface() -> void:
	var t := AirTrail.new()
	t.corners = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT])
	add(t)
	await frames(1)
	t._fade = 1.0
	t._active = true
	for k: int in AirTrail.SAMPLES:
		t._hist.append(PackedVector3Array([Vector3(1.0, 0.5, 2.0), Vector3(2.0, 0.5, 2.0)]))
	t._build(true)
	check(t._im.get_surface_count() == 0, "a still trail built %d surface(s)" % t._im.get_surface_count())
	await cleanup([t])


func test_player_car_fx_builds_trail_rivals_do_not() -> void:
	for rival: bool in [false, true]:
		var car := ArcadeCar.new()
		car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
		var fx := CarFx.new()
		fx.lamp_pools = rival
		car.add_child(fx)
		add(car)
		await frames(1)
		check((fx.trail != null) == not rival, "air trail on the wrong car (rival=%s)" % rival)
		if fx.trail != null:
			check(fx.trail.corners.size() == 2 and fx.trail.corners[0].z > 0.0, "trail points are not at the tail (+Z)")
		await cleanup([car])


func test_nitro_flame_burns_brighter_by_day() -> void:
	var f := NitroFlame.new()
	f.with_light = false
	add(f)
	await frames(1)
	f.set_strength(1.0)
	f.set_active(true)
	f.daylight = false
	await frames(2)
	var night_glow: float = f._flame_mat.get_shader_parameter("glow")
	f.daylight = true
	await frames(2)
	var day_glow: float = f._flame_mat.get_shader_parameter("glow")
	check(day_glow > night_glow * 1.5, "daylight flame %.2f not brighter than night %.2f" % [day_glow, night_glow])
	check(NitroFlame.LEN_MAX >= 1.0 and NitroFlame.LEN_MAX <= 1.1, "nitro flame %.2f m: shorter does not read on a phone, longer is a white beam at 200 km/h" % NitroFlame.LEN_MAX)
	await cleanup([f])


func test_hit_burst_adds_debris() -> void:
	var s := Sparks.new()
	add(s)
	await frames(1)
	s.burst(Vector3(1.0, 0.5, 2.0))
	check(s._debris != null and s._debris.emitting, "no debris with the sparks")
	check(s._debris.global_position.is_equal_approx(Vector3(1.0, 0.5, 2.0)), "debris not at the hit")
	check(s._debris.visible, "debris hidden during its burst")
	await frames(int((Sparks.DEBRIS_LIFE_S + 0.3) * 60.0))
	check(not s._debris.visible, "idle debris emitter still drawn")
	await cleanup([s])


## Drift smoke stood still in the world and left the chase view in ~0.1 s at 120 km/h (fx_feel 2026-12-08).
func test_drift_smoke_rides_with_the_car() -> void:
	var sm := TireSmoke.new()
	add(sm)
	await frames(1)
	var pts := PackedVector3Array([Vector3.ZERO, Vector3(1.6, 0.0, 0.0)])
	sm.update_puffs(pts, PackedFloat32Array([1.0, 1.0]), Vector3.RIGHT, 3.0, Vector3(0.0, 0.0, 10.0), Vector3(0.0, 0.0, -34.0))
	check(sm._pms[0].initial_velocity_min > 25.0, "puffs do not ride with the car (%.1f m/s)" % sm._pms[0].initial_velocity_min)
	check(sm._pms[0].direction.z < -0.8, "puffs do not leave along the car's travel")
	check(sm._pms[0].spread <= 5.0, "a wide spread at speed flings puffs sideways")
	var rise: float = sm._pms[0].direction.y * sm._pms[0].initial_velocity_max
	check(rise > 0.3 and rise < 2.0, "plume rises at %.1f m/s at speed: out of the chase view above 2" % rise)
	var side: float = tan(deg_to_rad(sm._pms[0].spread)) * sm._pms[0].initial_velocity_min
	check(side > 1.5, "plume scatters sideways at only %.1f m/s at speed" % side)
	check(sm._pms[0].damping_min > 2.0, "puffs never slow down: they would ride on with the car")
	await cleanup([sm])


func test_nitro_light_settles_through_the_ignition_window() -> void:
	var f := NitroFlame.new()
	f.wet_road = true
	add(f)
	f.set_strength(1.0)
	f.set_active(true)
	f.pop()
	f._process(0.0)
	var peak := f._light.light_energy
	f._process(NitroFlame.POP_TIME * 0.5)
	var mid := f._light.light_energy
	f._process(NitroFlame.POP_TIME * 0.5)
	var burn := f._light.light_energy
	check(peak > mid and mid > burn and is_equal_approx(burn, f.light_energy), "nitro flash must decay before the steady burn")
	metric("nitro_energy", [peak, mid, burn])
	await cleanup([f])


## A big saturated blue nitro pool painted the dry sunset road (Lane A, 2026-12-08): small and faint when dry. Pale and cool
## since 2026-12-14 (the orange wash did not belong to a blue-white jet): blue leads, but never saturated and never violet.
func test_nitro_pool_is_pale_cool_and_faint_on_a_dry_road() -> void:
	var dry := NitroFlame.new()
	var wet := NitroFlame.new()
	wet.wet_road = true
	add(dry)
	add(wet)
	for f: NitroFlame in [dry, wet]:
		f.set_strength(1.0)
		f.set_active(true)
	await frames(3)
	for c: Color in [NitroFlame.POOL_TINT, NitroFlame.LIGHT_COLOUR]:
		check(c.b > c.g and c.g > c.r, "nitro road light %s is not a cool blue-white (or leans violet)" % c)
		check(c.s < 0.4, "nitro road light %s is saturated: it reads as paint on the tarmac" % c)
	var r_dry: float = dry._pool_mat.get_shader_parameter("radius_m")
	var r_wet: float = wet._pool_mat.get_shader_parameter("radius_m")
	check(r_dry < r_wet * 0.7, "dry pool radius %.2f not smaller than wet %.2f" % [r_dry, r_wet])
	var s_dry: float = dry._pool_mat.get_shader_parameter("strength")
	var s_wet: float = wet._pool_mat.get_shader_parameter("strength")
	check(s_dry < s_wet * 0.5, "dry pool strength %.2f not far below wet %.2f" % [s_dry, s_wet])
	await cleanup([dry, wet])


## Grit and dust that rush past at speed (2026-12-14): the player's car only, nothing at town speed, off on the gentle settings.
func test_road_flecks_show_only_at_speed_and_only_for_the_player() -> void:
	check(RoadFlecks.amount_for(90.0) == 0.0 and RoadFlecks.amount_for(200.0) == 1.0, "flecks must start above town speed and be full at 200 km/h")
	var old_style: String = Settings.camera_style
	var old_motion: String = Settings.reduced_motion
	Settings.camera_style = "dynamic"
	Settings.reduced_motion = "high"
	for rival: bool in [false, true]:
		var car := ArcadeCar.new()
		car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
		var fx := CarFx.new()
		fx.lamp_pools = rival
		car.add_child(fx)
		add(car)
		car.set_physics_process(false)
		await frames(2)
		check((fx.flecks != null) == not rival, "flecks on the wrong car (rival=%s)" % rival)
		if fx.flecks != null:
			check(not fx.flecks.visible, "flecks drawn while the car stands")
			car.speed_kmh = 180.0
			fx.flecks._process(0.016)
			check(fx.flecks.visible, "no flecks at 180 km/h")
			Settings.camera_style = "steady"
			fx.flecks._process(0.016)
			check(not fx.flecks.visible, "flecks drawn on the Steady camera style")
			Settings.camera_style = "dynamic"
		await cleanup([car])
	Settings.camera_style = old_style
	Settings.reduced_motion = old_motion
