extends "res://tests/test_case.gd"

const Preview = preload("res://ui/menus/store_preview.gd")


func test_preview_isolated_paint_rotation_and_visibility() -> void:
	var saved := GameState.get_setup("arden_havoc")
	var view := Preview.new()
	view.size = Vector2(1056, 630)
	view.hide()
	view.set_car("arden_havoc", Color.RED)
	add(view)
	check(view._stage == null, "hidden previews defer loading")
	view.show()
	await frames(2)
	if view._stage == null or view._stage.car == null:
		check(false, "show loads the requested model")
		await cleanup([view])
		return
	check(not view._stage.camera.is_physics_interpolated(), "single-frame drag must render its final pose")
	var first := view._stage.car
	view.set_car("arden_havoc", Color.BLUE)
	check(first == view._stage.car, "repainting uses the existing model")
	var body := first.get_node("LOD0/body") as MeshInstance3D
	var mat := body.get_active_material(0) as StandardMaterial3D
	check(mat != null and mat.albedo_color.is_equal_approx(Color.BLUE), "paint reached the rendered body")
	check(GameState.get_setup("arden_havoc") == saved, "preview never writes the actual setup")
	check(not view._stage.planar.is_enabled(), "no continuous mirror render")
	var before := view._stage.camera.transform
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(143, 0)
	view._gui_input(drag)
	check(not view._stage.camera.transform.is_equal_approx(before), "mouse drag changes the rendered pose")
	view.hide()
	view.set_car("kestrel_revenant", Color.RED)
	check(view._viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "no hidden rendering")
	check(view._stage.car == first, "hidden changes wait until shown")
	view.size = Vector2(1600, 480)
	view.show()
	await frames(2)
	check(view._stage.car_id == "kestrel_revenant" and not is_instance_valid(first), "model swap releases old car")
	check(view._viewport.size.x <= 1280 and view._viewport.size.y <= 800, "capped preview resolution")
	check(view.find_children("*", "WorldEnvironment", true, false).size() == 1, "one studio")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.index = 1
	view._gui_input(tap)
	var swipe := InputEventScreenDrag.new()
	swipe.index = 1
	swipe.relative = Vector2(300, 12)
	before = view._stage.camera.transform
	view._gui_input(swipe)
	check(not view._stage.camera.transform.is_equal_approx(before), "touch drag rotates")
	for width: float in [720.0, 1056.0, 1600.0]:
		view.size = Vector2(width, 480.0)
		for angle: float in [0.0, 43.0, 90.0, 180.0, 225.0]:
			view._yaw = deg_to_rad(angle)
			view._pose()
			var camera := view._stage.camera
			var rect := Rect2(Vector2.ZERO, Vector2(view._viewport.size))
			var fits := true
			for point: Vector3 in view._fit.points:
				if not rect.has_point(camera.unproject_position(point)):
					fits = false
					break
			check(fits and not view._fit.points.is_empty(), "fit at width %.0f, yaw %.0f" % [width, angle])
	view.set_car("invalid", Color.WHITE)
	check(not view._picture.visible, "unknown cars never display stale content")
	await cleanup([view])


func test_white_lacquer_does_not_receive_dark_grey_light_boost() -> void:
	var base: float = Preview.Stage.MENU_KEY_ENERGY
	check(Preview.Stage.key_energy(Color.WHITE) < base, "white body retains highlight detail")
	check(Preview.Stage.key_energy(Color.DIM_GRAY) > base, "grey body keeps the studio lift")
	check(is_equal_approx(Preview.Stage.key_energy(Color.RED), base), "saturated finish keeps its original key")
