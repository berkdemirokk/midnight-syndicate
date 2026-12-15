extends "res://tests/test_case.gd"


func test_launch_turn_brake_and_curb_keep_wheels_in_arch() -> void:
	var id := "noctra_azure"
	var spec := load(CarCatalog.spec_path(id)) as CarSpec
	var car := CarFactory.create(CarCatalog.scene_path(id), spec, Color.BLUE)
	add(car)
	var cv := car.get_node("CarVisual") as CarVisual
	var batch := cv._model.get_node("LOD0").find_child(CarWheelBatch.BATCH_NAME, true, false) as CarWheelBatch
	check(batch != null and batch._tyre_parts.size() == 4, "tyre and rim must follow the same render frame")
	if batch == null:
		await cleanup([car])
		return
	var rest := cv._tilt_rest
	var origin := car.transform
	var centres: Array[Vector3] = []
	for i: int in 4:
		var p := car.get_wheel_local_position(i)
		p.y = cv._wheel_rest_y[i]
		centres.append(p)
		cv._prev_pos[i] = p
		cv._curr_pos[i] = p
	check(cv._body_pose(0.0).is_equal_approx(rest), "rest stance changed")
	for load_case: Vector3 in [Vector3(0.077, 0, 0), Vector3(0.07, 0, 0.042), Vector3(-0.074, 0.11, 0.002)]:
		cv._pitch = load_case.x
		cv._roll = load_case.z
		cv._curr_pos[0].y = centres[0].y + load_case.y
		for fraction: float in [0.0, 0.5, 1.0]:
			var pose := cv._body_pose(fraction)
			cv._tilt_node.transform = pose
			cv._place_wheels(fraction)
			batch._process(0.0)
			for pair: Array in batch._tyre_parts:
				var drawn := pair[1] as MeshInstance3D
				var source := pair[0] as MeshInstance3D
				check(drawn.global_transform.is_equal_approx(source.global_transform), "tyre lags the rim")
			check(not pose.basis.is_equal_approx(rest.basis), "body should still lean")
			for i: int in 4:
				var wheel := cv.wheel_car_origin(i)
				var target := cv._prev_pos[i].lerp(cv._curr_pos[i], fraction)
				check(wheel.distance_to(target) < 0.0001, "wheel displaced from contact")
				var delta := pose.affine_inverse() * wheel - rest.affine_inverse() * centres[i]
				check(delta.y <= 0.045, "wheel %d exceeds arch travel at %s by moving %.4f m" % [i, load_case, delta.y])
	check(car.transform.is_equal_approx(origin), "physical chassis moved")
	await cleanup([car])
