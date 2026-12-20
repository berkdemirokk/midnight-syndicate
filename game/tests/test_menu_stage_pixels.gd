extends "res://tests/test_case.gd"
## The 3D car on the main menu is rendered at the physical pixels of the window (MainMenu._fit_box).
## Project stretch is canvas_items + expand on a 1920x1080 base, so one canvas unit is 1.333 px at 2560x1440 and
## 2.0 px at 4K. The engine's stretch SubViewportContainer sizes its SubViewport in canvas units: the first test
## proves that, the others prove the menu no longer has that size. Headless: the root window is resized (Window
## computes the canvas scale from its own size, no display needed) and the showroom is switched on for the test.

const MAIN_MENU: String = "res://ui/menus/main_menu.tscn"
const EPS: float = 0.01  ## canvas units / pixels: float error of size * scale

var _size0: Vector2i
var _factor0: float = 1.0
var _showroom0: bool = false


func _begin(phone: bool) -> void:
	_size0 = tree.root.size
	_factor0 = tree.root.content_scale_factor
	_showroom0 = MainMenu.showroom_enabled
	MainMenu.showroom_enabled = true
	MSTheme.set_phone(phone)


func _end() -> void:
	MSTheme.set_phone(false)
	MainMenu.showroom_enabled = _showroom0
	tree.root.content_scale_factor = _factor0
	tree.root.size = _size0
	await frames(1)


func test_phone_recovery_keeps_car_without_3d() -> void:
	_begin(true)
	var old := FlightLog.recover_menu
	FlightLog.recover_menu = true
	var menu := await _menu()
	var art := menu.get_node_or_null("RecoveryCar") as TextureRect
	check(menu.stage == null and not menu._stage_pending, "no showroom during recovery")
	check(art != null and art.texture != null, "selected car visible in recovery")
	await cleanup([menu])
	FlightLog.recover_menu = old
	await _end()


func _window(size: Vector2i) -> void:
	tree.root.size = size
	await frames(1)


func _menu() -> MainMenu:
	var menu: MainMenu = add((load(MAIN_MENU) as PackedScene).instantiate()) as MainMenu
	await frames(2)
	return menu


func _stage_vp(menu: MainMenu) -> SubViewport:
	var box: SubViewportContainer = menu.get("_stage_box")
	return box.get_child(0) as SubViewport if box != null else null


func test_static_hidden_and_obscured_menu_stop_both_cameras_and_wake_on_input() -> void:
	_begin(false)
	var old_motion: String = Settings.reduced_motion
	var old_save: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_reduced_motion("off")
	var menu: MainMenu = await _menu()
	var vp: SubViewport = _stage_vp(menu)
	check(vp != null and menu.stage != null, "menu stage built")
	if vp != null and menu.stage != null:
		var mirror: PlanarReflection = menu.stage.get_node("FloorMirror") as PlanarReflection
		await frames(7)
		check(not menu.stage.is_processing() and not mirror.is_processing(), "still frame stops both camera updates")
		check(vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "menu keeps the last still frame")
		Settings.set_reduced_motion("high")
		await frames(2)
		check(menu.stage.is_processing() and mirror.is_processing(), "changing motion wakes the still showroom")
		Settings.set_reduced_motion("off")
		await frames(7)
		check(not menu.stage.is_processing() and not mirror.is_processing(), "switching back to still mode settles again")
		menu.stage.call("orbit_drag", Vector2(40, 0))
		await frames(2)
		check(menu.stage.is_processing() and mirror.is_processing(), "orbit wakes both cameras")
		Settings.set_reduced_motion("high")
		menu.open_profile()
		await frames(3)
		check(not menu.stage.is_processing() and not mirror.is_processing(), "profile keeps just the last frame")
		menu._close_profile()
		await frames(2)
		check(menu.stage.is_processing() and mirror.is_processing(), "closing the profile restores motion")
		menu._stage_box.hide()
		await frames(2)
		check(vp.render_target_update_mode == SubViewport.UPDATE_DISABLED and not mirror.is_processing(), "hidden stage and mirror stop drawing")
		menu._stage_box.show()
		await frames(2)
		check(menu.stage.is_processing() and mirror.is_processing(), "visible menu resumes")
		menu.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		check(not menu.stage.is_processing() and not mirror.is_processing(), "background stops both cameras")
		menu.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		await frames(2)
		check(menu.stage.is_processing() and mirror.is_processing(), "foreground restores both cameras")
	await cleanup([menu])
	Settings.set_reduced_motion(old_motion)
	Settings.autosave = old_save
	await _end()


## The box must cover the menu's rect: in canvas units, and as window pixels through the final transform.
func _check_covers(menu: MainMenu, box: SubViewportContainer, tag: String) -> void:
	var want: Rect2 = menu.get_global_rect()
	var got: Rect2 = box.get_global_rect()
	check(got.position.distance_to(want.position) < EPS and got.size.distance_to(want.size) < EPS, "%s: the 3D box covers %s, the menu rect is %s" % [tag, got, want])
	var to_px: Transform2D = box.get_viewport_transform() * box.get_global_transform()
	var px: Rect2 = to_px * Rect2(Vector2.ZERO, box.size)
	var win: Rect2 = Rect2(Vector2.ZERO, Vector2(tree.root.size))
	check(px.position.distance_to(win.position) < 0.5 and px.size.distance_to(win.size) < 0.5, "%s: the 3D box is drawn on %s px, the window is %s" % [tag, px, win.size])


## Baseline (the reason for the fix): Godot 4.7.2 scene/gui/subviewport_container.cpp recalc_force_viewport_sizes()
## does set_size_force(get_size() / shrink), the control size in canvas units. If this test fails the engine changed
## and MainMenu._fit_box may no longer be needed.
func test_engine_stretch_container_is_sized_in_canvas_units() -> void:
	_begin(false)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := SubViewport.new()
	box.add_child(vp)
	add(box)
	for win: Vector2i in [Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(2796, 1290)]:
		await _window(win)
		var canvas: Vector2i = Vector2i(tree.root.get_visible_rect().size)
		check(vp.size == canvas, "%s: a stretch SubViewport is %s, the canvas is %s" % [win, vp.size, canvas])
		metric("engine_stretch_%dx%d" % [win.x, win.y], "%dx%d" % [vp.size.x, vp.size.y])
		if win.y != 1080:
			check(vp.size != win, "%s: the engine already sizes a stretch SubViewport in window pixels" % win)
	await cleanup([box])
	await _end()


## Desktop: SubViewport size == window pixels at canvas scale 1.0, above it, below it, on a wide and on an odd window,
## and it follows every resize of the same menu. The box still covers the full rect each time.
func test_desktop_stage_has_the_window_pixels() -> void:
	_begin(false)
	await _window(Vector2i(1920, 1080))
	var menu: MainMenu = await _menu()
	var box: SubViewportContainer = menu.get("_stage_box")
	check(box != null and menu.stage != null, "the showroom was not built")
	if box == null:
		await cleanup([menu])
		await _end()
		return
	var vp: SubViewport = _stage_vp(menu)
	check(is_equal_approx(menu.stage_px_per_unit().x, 1.0), "1920x1080 is canvas scale 1.0, got %s" % menu.stage_px_per_unit())
	check(vp.size == Vector2i(1920, 1080), "scale 1.0: the stage is %s, the window is 1920x1080" % vp.size)
	_check_covers(menu, box, "1920x1080")
	for win: Vector2i in [Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(1280, 720), Vector2i(3440, 1440), Vector2i(1366, 768), Vector2i(1920, 1080)]:
		tree.root.size = win
		check(vp.size == win, "%s: the stage did not follow the resize at once, it is %s" % [win, vp.size])
		await frames(1)
		var tag: String = "%dx%d" % [win.x, win.y]
		check(vp.size == win, "%s: the stage SubViewport is %s" % [tag, vp.size])
		check(vp.size != Vector2i(menu.size) or is_equal_approx(menu.stage_px_per_unit().y, 1.0), "%s: the stage is still sized in canvas units (%s)" % [tag, menu.size])
		_check_covers(menu, box, tag)
		metric("desktop_%s" % tag, "%dx%d at %.4f px/unit" % [vp.size.x, vp.size.y, menu.stage_px_per_unit().y])
	# The content scale factor (not used by the game today) is part of the same transform.
	tree.root.content_scale_factor = 1.25
	await frames(1)
	check(vp.size == Vector2i(1920, 1080), "content scale factor 1.25: the stage is %s, the window is 1920x1080" % vp.size)
	check(is_equal_approx(menu.stage_px_per_unit().y, 1.25), "content scale factor 1.25 gives %s px per unit" % menu.stage_px_per_unit())
	_check_covers(menu, box, "factor 1.25")
	tree.root.content_scale_factor = 1.0
	# Settings.apply_showroom_to_viewport still decides scale and MSAA (Low keeps its 0.8 cap).
	var ref := SubViewport.new()
	Settings.apply_showroom_to_viewport(ref)
	var want_scale: float = minf(ref.scaling_3d_scale, 0.8) if Settings.get_preset_id() == "low" else ref.scaling_3d_scale
	check(is_equal_approx(vp.scaling_3d_scale, want_scale) and vp.msaa_3d == ref.msaa_3d, "the stage keeps the showroom profile: scale %.2f (want %.2f), msaa %d (want %d)" % [vp.scaling_3d_scale, want_scale, vp.msaa_3d, ref.msaa_3d])
	ref.free()
	await cleanup([menu])
	await _end()


## Dragging over the car still orbits it, through the real input path, on a scaled canvas: the drag is read by the
## menu's orbit area in canvas units, so the same hand movement turns the car as far as before.
func test_orbit_drag_still_turns_the_car_on_a_scaled_canvas() -> void:
	_begin(false)
	await _window(Vector2i(2560, 1440))
	var menu: MainMenu = await _menu()
	if menu.stage == null:
		check(false, "the showroom was not built")
		await cleanup([menu])
		await _end()
		return
	var at: Vector2 = Vector2(1500.0, 620.0)  # window pixels: on the car, clear of the nav column and the cards
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	press.global_position = at
	tree.root.push_input(press)
	var yaw0: float = menu.stage.call("camera_yaw_deg")
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = at + Vector2(120.0, 0.0)
	drag.global_position = drag.position
	drag.relative = Vector2(120.0, 0.0)
	tree.root.push_input(drag)
	var turned: float = float(menu.stage.call("camera_yaw_deg")) - yaw0
	var want: float = -rad_to_deg(120.0 / menu.stage_px_per_unit().x * float(menu.stage.get("DRAG_YAW_PER_PX")))
	check(absf(turned - want) < 0.05, "a 120 px drag at 2560x1440 turned the car %.2f deg, expected %.2f" % [turned, want])
	metric("orbit_120px_at_1440p_deg", snappedf(turned, 0.01))
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = drag.position
	release.global_position = drag.position
	tree.root.push_input(release)
	await cleanup([menu])
	await _end()


## set_backdrop(): the 3D scene a caller puts behind the UI gets the same treatment and follows a resize.
func test_backdrop_scene_has_the_window_pixels() -> void:
	_begin(false)
	MainMenu.showroom_enabled = false  # the hook also works without the showroom (the headless default)
	await _window(Vector2i(2560, 1440))
	var menu: MainMenu = await _menu()
	menu.set_backdrop(Node3D.new())
	await frames(1)
	var holder: Control = menu.get("_holder")
	check(holder.get_child_count() == 1 and holder.get_child(0) is SubViewportContainer, "set_backdrop adds one SubViewport container")
	if holder.get_child_count() == 1:
		var box: SubViewportContainer = holder.get_child(0) as SubViewportContainer
		var vp: SubViewport = box.get_child(0) as SubViewport
		check(vp.size == Vector2i(2560, 1440), "2560x1440: the backdrop SubViewport is %s" % vp.size)
		_check_covers(menu, box, "backdrop 2560x1440")
		await _window(Vector2i(3840, 2160))
		check(vp.size == Vector2i(3840, 2160), "3840x2160: the backdrop SubViewport is %s" % vp.size)
		_check_covers(menu, box, "backdrop 3840x2160")
	await cleanup([menu])
	await _end()


## A menu inside a parent Control (not the top control of the window): the parent grows while the window and its canvas
## scale stay the same, so only MainMenu.resized can refit the stage (the viewport's size_changed does not fire).
func test_stage_follows_a_parent_resize_without_a_window_resize() -> void:
	_begin(false)
	await _window(Vector2i(2560, 1440))
	var parent := Control.new()
	parent.size = Vector2(960.0, 540.0)
	add(parent)
	var menu: MainMenu = (load(MAIN_MENU) as PackedScene).instantiate() as MainMenu
	parent.add_child(menu)
	await frames(2)
	var box: SubViewportContainer = menu.get("_stage_box")
	check(box != null, "the showroom was not built")
	if box != null:
		var vp: SubViewport = _stage_vp(menu)
		check(vp.size == Vector2i(1280, 720), "960x540 units at 2560x1440: the stage is %s" % vp.size)
		parent.size = Vector2(1200.0, 600.0)
		check(vp.size == Vector2i(1600, 800), "the parent grew to 1200x600 units: the stage is %s" % vp.size)
		check(box.get_global_rect().is_equal_approx(menu.get_global_rect()), "the 3D box covers %s, the menu rect is %s" % [box.get_global_rect(), menu.get_global_rect()])
	await cleanup([parent])
	await _end()


## Phone build: the SubViewport has the window pixels (one resample); the 3D pixels (SubViewport x scale^2) never grow past
## STAGE_PHONE_MAX_PIXEL_GROWTH times the count the stage rendered while it was sized in canvas units (canvas x 0.8^2),
## and never fall below that count on a screen under the 1080 canvas, up to native. Sizes: iPhone 2796x1290, 2868x1320,
## 2556x1179, XR 1792x828, SE 1334x750 and two tablets (2732x2048, 2360x1640).
func test_phone_stage_pixels_stay_under_the_clamp() -> void:
	_begin(true)
	var clamp_k: float = MainMenu.STAGE_PHONE_MAX_PIXEL_GROWTH
	await _window(Vector2i(2796, 1290))
	var menu: MainMenu = await _menu()
	var box: SubViewportContainer = menu.get("_stage_box")
	check(box != null, "the showroom was not built")
	if box == null:
		await cleanup([menu])
		await _end()
		return
	var vp: SubViewport = _stage_vp(menu)
	var base: float = float(menu.get("_stage_base_scale"))
	check(base <= 0.8 + 0.0001, "the phone stage keeps the 0.8 cap, it is %.2f" % base)
	for win: Vector2i in [Vector2i(2796, 1290), Vector2i(2868, 1320), Vector2i(2556, 1179), Vector2i(1792, 828), Vector2i(1334, 750), Vector2i(2732, 2048), Vector2i(2360, 1640)]:
		await _window(win)
		var tag: String = "%dx%d" % [win.x, win.y]
		var canvas: Vector2 = menu.size
		var before_3d: float = canvas.x * canvas.y * base * base
		var s: float = vp.scaling_3d_scale
		var now_3d: float = float(vp.size.x) * float(vp.size.y) * s * s
		var physical: float = float(win.x) * float(win.y)
		check(vp.size == win, "%s: the stage SubViewport has the window pixels, it is %s" % [tag, vp.size])
		check(s <= 1.0001, "%s: the 3D scale %.3f is above native" % [tag, s])
		check(now_3d <= before_3d * clamp_k * 1.001, "%s: %.0f 3D px, the clamp is %.2f x %.0f" % [tag, now_3d, clamp_k, before_3d])
		if physical < canvas.x * canvas.y:
			check(now_3d >= before_3d * 0.999 or s >= 0.9999, "%s: a small screen lost 3D pixels: %.0f, it had %.0f" % [tag, now_3d, before_3d])
		elif physical * base * base <= before_3d * clamp_k:
			check(is_equal_approx(s, base), "%s: under the clamp the stage keeps the base scale %.2f, it is %.3f" % [tag, base, s])
		else:
			check(now_3d >= before_3d * clamp_k * 0.99, "%s: a clamped stage uses the allowance, %.0f of %.0f 3D px" % [tag, now_3d, before_3d * clamp_k])
		_check_covers(menu, box, tag)
		metric("phone_%s" % tag, "canvas %dx%d, stage %dx%d at scale %.3f: x%.3f 3D pixels (physical x%.3f)" % [int(canvas.x), int(canvas.y), vp.size.x, vp.size.y, s, now_3d / before_3d, physical / (canvas.x * canvas.y)])
	await cleanup([menu])
	# The rule itself, without a window.
	check(MainMenu.stage_pixel_size(Vector2(1920.0, 1080.0), Vector2(2.0, 2.0)) == Vector2i(3840, 2160), "4K gets 3840x2160")
	check(is_equal_approx(MainMenu.stage_3d_scale(1.0, Vector2(1920.0, 1080.0), Vector2i(3840, 2160), false), 1.0), "desktop 4K keeps its scale")
	var held: float = MainMenu.stage_3d_scale(0.8, Vector2(1920.0, 1080.0), Vector2i(3840, 2160), true)
	check(absf(3840.0 * 2160.0 * held * held - 1920.0 * 1080.0 * 0.64 * clamp_k) < 1000.0, "a phone at 2.0 px per unit is held to the clamp, scale %.3f" % held)
	check(is_equal_approx(MainMenu.stage_3d_scale(0.8, Vector2(1921.0, 1080.0), Vector2i(1334, 750), true), 1.0), "the SE renders native, not 0.8 of its own pixels")
	var low: float = MainMenu.stage_3d_scale(0.67, Vector2(1920.0, 1080.0), Vector2i(1366, 768), false)
	check(absf(1366.0 * 768.0 * low * low - 1920.0 * 1080.0 * 0.67 * 0.67) < 1000.0, "desktop Low at 1366x768 keeps its old 3D pixel count, scale %.3f" % low)
	await _end()


func test_immediate_exit_does_not_pin_the_desktop_car() -> void:
	_begin(false)
	var old_async := MainMenu.stage_async
	MainMenu.stage_async = true
	Router.drop_held()
	var path := CarCatalog.scene_path(CarCatalog.race_car_id())
	var menu := (load(MAIN_MENU) as PackedScene).instantiate() as MainMenu
	tree.root.add_child(menu)
	check(menu._stage_pending, "desktop showroom build started")
	menu.free()
	MainMenu.stage_async = old_async
	await frames(5)
	var status := ResourceLoader.load_threaded_get_status(path)
	check(status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "abandoned menu must not pin the car loader task")
	if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_get(path)
	await _end()
