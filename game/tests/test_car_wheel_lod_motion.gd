extends "res://tests/test_case.gd"


func test_rival_wheels_follow_the_suspension_and_spin_after_lod_changes() -> void:
	for entry: Dictionary in CarCatalog.DEFAULT_CARS:
		var id := String(entry["id"])
		var spec := load(CarCatalog.spec_path(id)) as CarSpec
		var car := CarFactory.create(CarCatalog.scene_path(id), spec, Color.BLUE)
		add(car)
		var cv := car.get_node("CarVisual") as CarVisual
		var lod := cv._model as CarLod
		lod.script_switch = true
		cv._curr_steer = 0.24
		for i: int in 4:
			cv._curr_pos[i] = car.get_wheel_local_position(i) + Vector3.UP * 0.038
		for level: int in [0, 1, 2, 3, 1, 0]:
			lod.set_forced(level)
			lod.refresh()
			var wheels := lod.get_wheel_nodes()
			var brakes := lod.get_brake_nodes()
			check(wheels.size() == 4, "%s missing wheels at %d" % [id, level])
			cv._curr_spin.fill(0.0)
			cv._place_wheels(1.0)
			var start := wheels[0].basis
			cv._curr_spin.fill(0.8)
			cv._place_wheels(1.0)
			check(not wheels[0].basis.is_equal_approx(start), "%s frozen at %d" % [id, level])
			for i: int in wheels.size():
				var diff := car.to_local(wheels[i].global_position).distance_to(cv._curr_pos[i])
				check(diff < 0.0001, "%s wheel %d off by %.4f m at %d" % [id, i, diff, level])
				if i < brakes.size():
					check(brakes[i].global_position.distance_to(wheels[i].global_position) < 0.0001, "detached brake")
		await cleanup([car])


func test_fast_wheel_keeps_its_direction_across_the_wrap() -> void:
	var car := add(ArcadeCar.new()) as ArcadeCar
	var dt := 1.0 / 60.0
	for direction: float in [1.0, -1.0]:
		var step := direction * 3.8
		car.forward_speed = step * car.spec.wheel_radius_front / dt
		car.wheel_spin_rad[0] = fposmod(5.7 + step, TAU)
		var phase := car.wheel_phase_near(0, 5.7, dt)
		check(is_equal_approx(phase - 5.7, step), "high speed spoke reverses between physics ticks")
	await cleanup([car])
