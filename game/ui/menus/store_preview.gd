extends Control
## One static, relightable showroom. Redraw only when the player changes the view.
const Stage = preload("res://ui/showroom/showroom_stage.gd")
const AIM := Vector3(0.0, 0.68, 0.0)
const MAX_WIDTH := 1280.0
const MAX_HEIGHT := 800.0

var _viewport: SubViewport
var _picture: TextureRect
var _stage: Stage
var _fit := GarageFraming.new()
var _id := ""
var _paint := Color.WHITE
var _yaw := deg_to_rad(43.0)
var _pitch := 12.0
var _touch := -1


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	resized.connect(_refresh)
	visibility_changed.connect(_refresh)
	_refresh()


func set_car(car_id: String, paint: Color) -> void:
	if _id == car_id and _paint == paint:
		return
	_id = car_id
	_paint = paint
	_refresh()


func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.gui_disable_input = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Settings.apply_showroom_to_viewport(_viewport)
	add_child(_viewport)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture = _viewport.get_texture()
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Stage.new("lite" if Settings.get_preset_id() == "low" else "full")
	_stage.autoshow = false
	_viewport.add_child(_stage)
	# Keep the contact shadow, room lights and studio paint reflection. No second camera running at idle.
	_stage.set_process(false)
	_stage.planar.set_enabled(false)
	# UPDATE_ONCE must draw the final pose even on a drag spanning several physics ticks.
	_stage.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stage.camera.h_offset = 0.0
	_stage.camera.v_offset = 0.0
	_stage.floor_material.set_shader_parameter("concrete_gain", 0.35)
	_stage.floor_material.set_shader_parameter("roughness_base", 0.38)


func _refresh() -> void:
	if not is_node_ready() or not is_visible_in_tree() or size.x < 2.0 or size.y < 2.0:
		_touch = -1
		if _viewport != null:
			_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if not CarCatalog.is_available(_id):
		if _viewport != null:
			_picture.hide()
			_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	if _stage == null:
		_build()
	_picture.show()
	var pixels := (size * get_global_transform_with_canvas().get_scale().abs()).maxf(2.0)
	var factor := minf(1.0, minf(MAX_WIDTH / pixels.x, MAX_HEIGHT / pixels.y))
	_viewport.size = Vector2i((pixels * factor).round()).maxi(2)
	if _stage.car_id != _id or _stage.car == null:
		_stage.show_car(_id)
		if _stage.car == null:
			_picture.hide()
			return
		# Garage uses a rotated base. Keep this upright projection out of its cached hull.
		_fit.points = GarageFraming.cached("store/" + _id, _stage.car, Transform3D.IDENTITY, CarLod.MIRROR_LAYER_BIT)
	CarMaterials.set_paint(_stage.car, _paint)
	CarMaterials.set_finish(_stage.car, "metallic" if IapCatalog.is_vip_paint(_paint) else "gloss")
	_stage.key.light_energy = Stage.key_energy(_paint)
	_fit.configure(_fit.points, size, _stage.camera.fov, AIM, 0.0, Rect2(Vector2.ZERO, size))
	_pose()


func _pose() -> void:
	var shot := _fit.solve(_yaw, _pitch, "w", 0.86, 6.0)
	_stage.camera.transform = GarageFraming.pose_xform(AIM, 0.0, _yaw, _pitch, shot.x, Vector2(shot.y, shot.z))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _gui_input(event: InputEvent) -> void:
	if _stage == null or _stage.car == null or not _picture.is_visible_in_tree() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _touch < 0:
			_touch = event.index
		elif not event.pressed and _touch == event.index:
			_touch = -1
		return
	var shift: Vector2
	if event is InputEventScreenDrag and event.index == _touch:
		shift = event.relative
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		shift = event.relative
	else:
		return
	_yaw -= shift.x * TAU / maxf(size.x, 1.0)
	_pitch = clampf(_pitch + shift.y * 30.0 / maxf(size.y, 1.0), 4.0, 26.0)
	_pose()
	accept_event()
