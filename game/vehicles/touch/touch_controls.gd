class_name TouchControls
extends CanvasLayer
## On-screen controls for a PlayerDriver, laid out for two thumbs inside the display safe area.
## Bottom left: two steer zones. Bottom right: the brake pedal, with drift and nitro above it. Top right: pause.
## Bottom centre: RESET, only while the race offers it. Touches are tracked by index in _input, so several
## fingers work together. On a RaceHUD the nitro zone is the HUD's own nitro gauge: the HUD draws it there.

signal pause_pressed
signal reset_pressed

enum Zone { NONE, STEER_LEFT, STEER_RIGHT, BRAKE, NITRO, DRIFT, PAUSE, RESET }

const ZONE_COUNT: int = 8
const LABEL_KEYS: Dictionary = {Zone.BRAKE: "touch.brake", Zone.NITRO: "hud.nitro", Zone.DRIFT: "hud.drift", Zone.RESET: "touch.reset"}
const WIDE: float = 16.0 / 9.0  ## zone sizes follow the height, as if the screen were at least this wide

@export var force_visible: bool = false  ## show even when the device reports no touchscreen
@export var margin_px: float = 24.0
## Zone sizes are fractions of the usable height. A phone in landscape is 375 to 440 pt tall, so 0.13 is 46 pt or more.
@export var steer_size_frac: float = 0.32
@export var pedal_height_frac: float = 0.22
@export var nitro_size_frac: float = 0.22
@export var drift_size_frac: float = 0.2
@export var small_size_frac: float = 0.13  ## pause, and the height of RESET
@export var reset_width_frac: float = 0.3
## Dark plates with a light edge: they read on bright shop fronts and on the dark wet road alike.
@export var idle_color: Color = Color(0.027, 0.039, 0.071, 0.42)
@export var pressed_color: Color = Color(0.098, 0.902, 1.0, 0.35)
@export var edge_color: Color = Color(1.0, 1.0, 1.0, 0.3)
@export var label_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var label_size: int = 36

var _driver: PlayerDriver = null
var _hud: RaceHUD = null  ## the HUD this layer sits on, null when it stands alone
var _pad: Control = null
var _rects: Array[Rect2] = []
var _touches: Dictionary = {}  ## touch index -> Zone
var _held_mask: int = 0  ## bit z set when zone z is held, for the redraw without allocating
var _reset_on: bool = false


func _ready() -> void:
	visible = force_visible or DisplayServer.is_touchscreen_available()
	_rects.resize(ZONE_COUNT)
	_pad = Control.new()
	add_child(_pad)
	_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_on_pad_draw)
	get_viewport().size_changed.connect(_on_viewport_resized)
	Settings.changed.connect(_on_settings_changed)
	_hud = get_parent() as RaceHUD
	if _hud != null:
		_hud.set_touch(self)
		_hud.visibility_changed.connect(_on_hud_visibility_changed)
	_on_viewport_resized()


func _exit_tree() -> void:
	_release_all()


func _notification(what: int) -> void:
	# A finger lifted while the tree is paused is never reported here, so nothing may stay held across a pause.
	if what == NOTIFICATION_PAUSED and _pad != null:
		_release_all()


## Emits to this driver from now on.
func bind(driver: PlayerDriver) -> void:
	_driver = driver
	_push()


## Zone rectangle in viewport pixels (Rect2() before the first layout).
func get_zone_rect(zone: int) -> Rect2:
	return _rects[zone]


## Shows or hides RESET. The race offers it while the car is stuck, flipped, off the road or going the wrong way.
func show_reset(on: bool) -> void:
	if on != _reset_on:
		_reset_on = on
		_pad.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not _pad.visible:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			var z: int = _zone_at(st.position)
			if z == Zone.PAUSE or z == Zone.RESET:
				get_viewport().set_input_as_handled()
				if z == Zone.PAUSE:
					pause_pressed.emit()
				else:
					reset_pressed.emit()
			elif z != Zone.NONE:
				_touches[st.index] = z
				_push()
		elif _touches.erase(st.index):
			_push()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _touches.has(sd.index):
			var z2: int = _zone_at(sd.position)
			var is_steer: bool = z2 == Zone.STEER_LEFT or z2 == Zone.STEER_RIGHT
			if is_steer and _touches[sd.index] != z2:
				_touches[sd.index] = z2
				_push()


func _on_viewport_resized() -> void:
	_layout(get_viewport().get_visible_rect().size)
	_push()


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		_pad.queue_redraw()  # the labels follow the language


## The HUD hides behind the results screen: the controls go with it.
func _on_hud_visibility_changed() -> void:
	_pad.visible = _hud.visible
	_release_all()


func _layout(vp: Vector2) -> void:
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var ins: Vector4 = SafeArea.insets(get_viewport())
	var m: float = margin_px
	var left: float = ins.x + m
	var top: float = ins.y + m
	var right: float = vp.x - ins.z - m
	var bottom: float = vp.y - ins.w - m
	var u: float = minf(vp.y - ins.y - ins.w, (vp.x - ins.x - ins.z) / WIDE)
	var steer: float = u * steer_size_frac
	var nitro: float = u * nitro_size_frac
	var drift: float = u * drift_size_frac
	var pedal_h: float = u * pedal_height_frac
	var small: float = u * small_size_frac
	var pedal_w: float = drift + m + nitro
	var reset_w: float = u * reset_width_frac
	var row_bottom: float = bottom - pedal_h - m  # drift and nitro stand on the pedal
	_rects[Zone.NONE] = Rect2()
	_rects[Zone.STEER_LEFT] = Rect2(left, bottom - steer, steer, steer)
	_rects[Zone.STEER_RIGHT] = Rect2(left + steer + m, bottom - steer, steer, steer)
	_rects[Zone.BRAKE] = Rect2(right - pedal_w, bottom - pedal_h, pedal_w, pedal_h)
	_rects[Zone.NITRO] = Rect2(right - nitro, row_bottom - nitro, nitro, nitro)
	_rects[Zone.DRIFT] = Rect2(right - pedal_w, row_bottom - drift, drift, drift)
	_rects[Zone.PAUSE] = Rect2(right - small, top, small, small)
	_rects[Zone.RESET] = Rect2((left + right - reset_w) * 0.5, bottom - small, reset_w, small)


func _zone_at(p: Vector2) -> int:
	for z: int in range(1, ZONE_COUNT):
		if _rects[z].has_point(p) and (z != Zone.RESET or _reset_on):
			return z
	return Zone.NONE


func _release_all() -> void:
	_touches.clear()
	_push()


## Recomputes the four driver values from the touches held and redraws.
func _push() -> void:
	var left: int = 0
	var right: int = 0
	var brake: bool = false
	var nitro: bool = false
	var drift: bool = false
	_held_mask = 0
	for z: Variant in _touches.values():
		_held_mask |= 1 << int(z)
		match int(z):
			Zone.STEER_LEFT:
				left += 1
			Zone.STEER_RIGHT:
				right += 1
			Zone.BRAKE:
				brake = true
			Zone.NITRO:
				nitro = true
			Zone.DRIFT:
				drift = true
	if _driver != null and is_instance_valid(_driver):
		_driver.set_touch_steer(float(right - left))
		_driver.set_touch_brake(brake)
		_driver.set_touch_nitro(nitro)
		_driver.set_touch_handbrake(drift)
	if _pad != null and is_instance_valid(_pad):
		_pad.queue_redraw()


## Three passes (plates, lines, labels) so each one batches.
func _on_pad_draw() -> void:
	var shown: Array[int] = []
	for z: int in range(1, ZONE_COUNT):
		if _rects[z].size == Vector2.ZERO or (z == Zone.RESET and not _reset_on) or (z == Zone.NITRO and _hud != null):
			continue
		shown.append(z)
		_pad.draw_rect(_rects[z], pressed_color if ((_held_mask >> z) & 1) == 1 else idle_color)
	var pause: Rect2 = _rects[Zone.PAUSE]
	for side: float in [-1.0, 1.0]:  # the pause mark: two bars
		_pad.draw_rect(Rect2(pause.get_center() + Vector2(side * 0.13 - 0.06, -0.2) * pause.size.y, Vector2(0.12, 0.4) * pause.size.y), label_color)
	for z: int in shown:
		_pad.draw_rect(_rects[z], edge_color, false, 2.0)
	for z: int in [Zone.STEER_LEFT, Zone.STEER_RIGHT]:
		var c: Vector2 = _rects[z].get_center()
		var d: float = _rects[z].size.y * (0.12 if z == Zone.STEER_LEFT else -0.12)
		_pad.draw_polyline(PackedVector2Array([c + Vector2(d, -absf(d) * 1.4), c - Vector2(d, 0.0), c + Vector2(d, absf(d) * 1.4)]),
			label_color, _rects[z].size.y * 0.04, true)
	var font: Font = MSTheme.font("bold")
	for z: int in shown:
		if LABEL_KEYS.has(z):
			var r: Rect2 = _rects[z]
			_pad.draw_string(font, Vector2(r.position.x, r.get_center().y + label_size * 0.35), I18n.t(LABEL_KEYS[z]),
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, label_size, label_color)
