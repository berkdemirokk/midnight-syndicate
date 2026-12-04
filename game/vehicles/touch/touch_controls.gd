class_name TouchControls
extends CanvasLayer
## On-screen controls for a PlayerDriver. Bottom-left: two steer zones right of the minimap, bottom-aligned with it.
## Bottom-right: brake pedal left of the tachometer, nitro and drift stacked left of the pedal. Top centre: the pause
## button and, under it, the camera button, beside the lap strip. Nothing sits over the standings plate or the lap clock.
## Tilt steering draws no steer zones.
signal pause_pressed

enum Zone { NONE, STEER_LEFT, STEER_RIGHT, BRAKE, NITRO, DRIFT }

const ZONE_COUNT: int = 6
const MIN_DIV: float = 0.0001  ## divisor floor, not a tunable
const PAUSE_SIDE_PX: float = 88.0  ## the pause button at 1080 px; on a phone the 44 pt target (MSTheme.button_h) is larger
const PAUSE_GAP_PX: float = 16.0  ## between the lap strip and the pause button
const IDLE_FILL_GAIN: float = 0.6  ## drawn alpha of a resting pad, times idle_color's
const IDLE_HAIRLINE_ALPHA: float = 0.28
const IDLE_LABEL_GAIN: float = 0.75
const CHIP_W_FRAC: float = 0.55  ## resting steer / brake chip, share of its zone
const CHIP_H_FRAC: float = 0.34
const CHIP_MAX_PX: Vector2 = Vector2(280.0, 120.0)
@export var force_visible: bool = false  ## show even when the device reports no touchscreen
@export var margin_px: float = 24.0
@export var steer_width_frac: float = 0.22  ## each steer zone, fraction of the usable width
@export var pedal_width_frac: float = 0.2
@export var zone_height_frac: float = 0.36  ## steer zones and pedal, fraction of the usable height
@export var button_size_frac: float = 0.12  ## nitro and drift, fraction of the smaller usable side
@export var idle_color: Color = MSTheme.tint(MSTheme.GRAPHITE_2, 0.42)  ## translucent graphite
@export var pressed_color: Color = MSTheme.tint(MSTheme.RED, 0.55)  ## racing red while held
@export var label_color: Color = MSTheme.tint(MSTheme.PEARL, 0.9)
@export var label_size: int = 28

var _driver: PlayerDriver = null
var _pad: Control = null
var _pause_btn: Button = null
var _cam_btn: Button = null
var _rects: Array[Rect2] = []
var _hit_rects: Array[Rect2] = []  ## the drawn zones grown by half the margin: a thumb between two pads still lands on one
var _touches: Dictionary = {}  ## touch index -> Zone
var _held_mask: int = 0  ## bit z set when zone z is held, for the redraw without allocating


func _ready() -> void:
	visible = force_visible or DisplayServer.is_touchscreen_available()
	_rects.resize(ZONE_COUNT)
	_hit_rects.resize(ZONE_COUNT)
	_pad = Control.new()
	add_child(_pad)
	_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_on_pad_draw)
	_pause_btn = Button.new()
	_pause_btn.name = "PauseButton"
	_pause_btn.tooltip_text = I18n.t("touch.pause")
	_pause_btn.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "focus"]:
		_pause_btn.add_theme_stylebox_override(state, MSTheme.card(MSTheme.PLATE_BG, MSTheme.tint(MSTheme.TITANIUM, 0.5), 2))
	_pause_btn.add_theme_stylebox_override("pressed", MSTheme.card(MSTheme.tint(MSTheme.RED, 0.85), MSTheme.RED, 2))
	_pause_btn.draw.connect(_on_pause_draw)
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	add_child(_pause_btn)
	_cam_btn = Button.new()
	_cam_btn.name = "CameraButton"
	_cam_btn.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "focus"]:
		_cam_btn.add_theme_stylebox_override(state, MSTheme.card(MSTheme.PLATE_BG, MSTheme.tint(MSTheme.TITANIUM, 0.5), 2))
	_cam_btn.add_theme_stylebox_override("pressed", MSTheme.card(MSTheme.tint(MSTheme.RED, 0.85), MSTheme.RED, 2))
	_cam_btn.draw.connect(_on_cam_draw)
	_cam_btn.pressed.connect(_on_camera_pressed)
	add_child(_cam_btn)
	get_viewport().size_changed.connect(_on_viewport_resized)
	Settings.changed.connect(_on_settings_changed)
	_on_viewport_resized()


## Emits to this driver from now on.
func bind(driver: PlayerDriver) -> void:
	_driver = driver
	_push()


## Zone rectangle in viewport pixels (Rect2() before the first layout).
func get_zone_rect(zone: int) -> Rect2:
	return _rects[zone]


## Pause button rectangle in viewport pixels.
func get_pause_rect() -> Rect2:
	return _pause_btn.get_rect()


## Camera button rectangle in viewport pixels.
func get_camera_rect() -> Rect2:
	return _cam_btn.get_rect()


func _exit_tree() -> void:
	if Settings.changed.is_connected(_on_settings_changed):
		Settings.changed.disconnect(_on_settings_changed)
	_touches.clear()
	_push()


## A paused tree stops _input, so releases during the pause menu or in the background are lost: drop every held touch.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_touches.clear()
		_push()


func _input(event: InputEvent) -> void:
	if not visible or _driver == null:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			var z: int = _zone_at(st.position)
			if z != Zone.NONE:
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


func _on_settings_changed(_section: String) -> void:
	_on_viewport_resized()  # steering mode may have changed: tilt drops the pads


func _layout(vp: Vector2) -> void:
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var usable: Rect2 = _usable_rect(vp)
	var m: float = margin_px
	var uw: float = usable.size.x
	var uh: float = usable.size.y
	var k: float = RaceHUD.hud_scale()
	# HUD gauge boxes in viewport pixels, from the RaceHUD offsets (they scale with the HUD frame).
	var mm_w: float = (RaceHUD.MM_PAD * 2.0 + RaceHUD.MM_R * 2.0) * k  ## minimap, bottom left, a square
	var tach_w: float = (RaceHUD.TACH_OFF_X + RaceHUD.TACH_PLATE_R) * k  ## tachometer plate, bottom right, from the right edge
	var zone_h: float = uh * zone_height_frac
	var pedal_w: float = uw * pedal_width_frac
	var btn: float = minf(uw, uh) * button_size_frac
	var brake := Rect2(usable.end.x - tach_w - m - pedal_w, usable.end.y - m - zone_h, pedal_w, zone_h)
	# Nitro and drift stack left of the pedal, bottom-aligned with it.
	var nitro := Rect2(brake.position.x - m - btn, brake.end.y - btn, btn, btn)
	var drift := Rect2(nitro.position.x, nitro.position.y - m - btn, btn, btn)
	# Steer pads right of the minimap, bottom-aligned with it; the width shrinks so they never reach the nitro stack.
	var steer_x: float = usable.position.x + m + mm_w + m
	var steer_w: float = maxf(0.0, minf(uw * steer_width_frac, (nitro.position.x - m - steer_x - m) * 0.5))
	var steer_y: float = usable.end.y - m - zone_h
	_rects[Zone.NONE] = Rect2()
	_rects[Zone.STEER_LEFT] = Rect2(steer_x, steer_y, steer_w, zone_h)
	_rects[Zone.STEER_RIGHT] = Rect2(steer_x + steer_w + m, steer_y, steer_w, zone_h)
	if Settings.steering_mode == "tilt":  # tilt steers by the device: no pads to draw or hit
		_rects[Zone.STEER_LEFT] = Rect2()
		_rects[Zone.STEER_RIGHT] = Rect2()
	_rects[Zone.BRAKE] = brake
	_rects[Zone.NITRO] = nitro
	_rects[Zone.DRIFT] = drift
	for z: int in ZONE_COUNT:
		_hit_rects[z] = _rects[z].grow(m * 0.5) if _rects[z].size != Vector2.ZERO else Rect2()
	# Beside the lap strip, right of centre; the position board and the clock keep the two top corners.
	var side: float = maxf(PAUSE_SIDE_PX, MSTheme.button_h())
	var strip_edge: float = (RaceHUD.STRIP_W * 0.5 + RaceHUD.PLATE_PAD + PAUSE_GAP_PX) * k
	_pause_btn.position = Vector2(vp.x * 0.5 + strip_edge, usable.position.y + m * 0.5)
	_pause_btn.size = Vector2(side, side)
	_cam_btn.position = _pause_btn.position + Vector2(0.0, side + PAUSE_GAP_PX * k)  # under pause: beside it, it ran 30 px into the lap plate at 19.5:9
	_cam_btn.size = Vector2(side, side)


## The display safe area in viewport pixels; the whole pad when the platform reports none.
func _usable_rect(vp: Vector2) -> Rect2:
	var screen: Vector2 = Vector2(DisplayServer.screen_get_size())
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if screen.x <= 0.0 or screen.y <= 0.0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2(Vector2.ZERO, vp)
	var k: Vector2 = vp / screen
	return Rect2(Vector2(safe.position) * k, Vector2(safe.size) * k)


func _zone_at(p: Vector2) -> int:
	for z: int in range(1, ZONE_COUNT):
		if _hit_rects[z].has_point(p):
			return z
	return Zone.NONE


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


func _on_pad_draw() -> void:
	var font: Font = MSTheme.font("tracked")
	for z: int in range(1, ZONE_COUNT):
		var r: Rect2 = _rects[z]
		if r.size == Vector2.ZERO:
			continue
		var held: bool = ((_held_mask >> z) & 1) == 1
		# At rest the big steer and brake zones draw a small chip at their bottom edge instead of the whole zone: the zones
		# are 36 % of the screen height and their outlines ran across the player's car (the hit areas are unchanged).
		var shape: Rect2 = r if held or z == Zone.NITRO or z == Zone.DRIFT else _chip_rect(r)
		var fill: Color = pressed_color if held else Color(idle_color, idle_color.a * IDLE_FILL_GAIN)
		_pad.draw_rect(shape, fill)
		_pad.draw_rect(shape, MSTheme.RED if held else MSTheme.tint(MSTheme.TITANIUM, IDLE_HAIRLINE_ALPHA), false, 2.0)  # titanium hairline
		var label_pos := Vector2(shape.position.x, shape.position.y + shape.size.y * 0.5 + label_size * 0.35)
		_pad.draw_string(font, label_pos, _label(z), HORIZONTAL_ALIGNMENT_CENTER, shape.size.x, label_size, label_color if held else Color(label_color, label_color.a * IDLE_LABEL_GAIN))


## The resting look of a big zone: a chip centred on its bottom edge.
func _chip_rect(r: Rect2) -> Rect2:
	var w: float = minf(r.size.x * CHIP_W_FRAC, CHIP_MAX_PX.x)
	var h: float = minf(r.size.y * CHIP_H_FRAC, CHIP_MAX_PX.y)
	return Rect2(r.position.x + (r.size.x - w) * 0.5, r.end.y - h, w, h)


## Steer arrows stay as glyphs; the pedal labels go through I18n.
func _label(zone: int) -> String:
	match zone:
		Zone.STEER_LEFT:
			return "<"
		Zone.STEER_RIGHT:
			return ">"
		Zone.BRAKE:
			return I18n.t("touch.brake")
		Zone.NITRO:
			return I18n.t("touch.nitro")
		Zone.DRIFT:
			return I18n.t("touch.drift")
	return ""


## Two bars and no text, so the pause glyph needs no translation.
func _on_pause_draw() -> void:
	var s: Vector2 = _pause_btn.size
	var bar: Vector2 = Vector2(s.x * 0.14, s.y * 0.42)
	var y: float = s.y * 0.29
	_pause_btn.draw_rect(Rect2(Vector2(s.x * 0.31, y), bar), MSTheme.PEARL)
	_pause_btn.draw_rect(Rect2(Vector2(s.x * 0.55, y), bar), MSTheme.PEARL)


## Camera glyph: a body and a lens ring, no text.
func _on_cam_draw() -> void:
	var s: Vector2 = _cam_btn.size
	_cam_btn.draw_rect(Rect2(s * Vector2(0.2, 0.32), s * Vector2(0.6, 0.42)), MSTheme.PEARL, false, 2.0)
	_cam_btn.draw_arc(s * 0.5, s.x * 0.12, 0.0, TAU, 24, MSTheme.PEARL, 2.0)


## Same action the keyboard C key and pad Y send, so the chase camera needs no touch code of its own.
func _on_camera_pressed() -> void:
	var ev := InputEventAction.new()
	ev.action = "camera_toggle"
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()  # matching release, so the action is not left held
	up.action = "camera_toggle"
	Input.parse_input_event(up)
