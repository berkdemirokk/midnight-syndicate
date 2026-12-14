class_name TouchControls
extends CanvasLayer
## On-screen controls for a PlayerDriver, in the two lower corners where the thumbs rest. Bottom-left: the two steer
## zones side by side. Bottom-right: nitro (bottom corner) with drift above it, and the brake pedal left of them. The
## middle of the frame belongs to the car: both groups stay in the free band beside the chase-framed car (car_half).
## The minimap and the speed cluster sit on top of these groups (thumb_top). Top centre: the pause button and, under
## it, the camera button, beside the lap strip. Nothing sits over the standings plate or the lap clock.
## Tilt steering draws no steer zones.
signal pause_pressed

enum Zone { NONE, STEER_LEFT, STEER_RIGHT, BRAKE, NITRO, DRIFT }

const ZONE_COUNT: int = 6
const MIN_DIV: float = 0.0001  ## divisor floor, not a tunable
const PAUSE_SIDE_PX: float = 88.0  ## the pause button at 1080 px; on a phone the 44 pt target (MSTheme.button_h) is larger
const PAUSE_GAP_PX: float = 16.0  ## between the lap strip and the pause button
const IDLE_FILL_GAIN: float = 0.85  ## drawn alpha of a resting pad, times idle_color's
const IDLE_HAIRLINE_ALPHA: float = 0.42
const IDLE_LABEL_GAIN: float = 0.75
const CHIP_W_FRAC: float = 0.7  ## resting steer / brake chip, share of its zone
const CHIP_H_FRAC: float = 0.4
const CHIP_MAX_PX: Vector2 = Vector2(300.0, 160.0)
## Half the width of the chase-framed car, wing included, measured on the Bogaz chase frames (evidence/screens/hud_wave6):
## 18.6 percent of the width at 19.5:9 (the camera frames the car larger there), 32 percent of the height at 16:9, 30 percent at 4:3.
const CAR_HALF_W_FRAC: float = 0.19
const CAR_HALF_H_FRAC: float = 0.31
const DEFAULT_MARGIN_PX: float = 24.0
const ZONE_HEIGHT_FRAC: float = 0.3
const BUTTON_SIZE_FRAC: float = 0.14
@export var force_visible: bool = false  ## show even when the device reports no touchscreen
@export var margin_px: float = DEFAULT_MARGIN_PX
@export var steer_width_frac: float = 0.17  ## each steer zone, fraction of the usable width (the free band beside the car caps it)
@export var pedal_width_frac: float = 0.14
@export var zone_height_frac: float = ZONE_HEIGHT_FRAC  ## steer zones and pedal, fraction of the usable height
@export var button_size_frac: float = BUTTON_SIZE_FRAC  ## nitro and drift, fraction of the usable height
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
var _race_over: bool = false  ## the player crossed the line: pads and pause button stay hidden until a new race


func _ready() -> void:
	visible = force_visible or DisplayServer.is_touchscreen_available()
	visibility_changed.connect(_on_visibility_changed)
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


## Hides the pads and the pause button once the race is over (and lets go of any held pad), shows them again when a
## new race starts. Stays hidden even if something else turns the layer back on (the replay's exit does).
func set_race_over(over: bool) -> void:
	_race_over = over
	if over:
		visible = false
		_touches.clear()
		_push()
	else:
		visible = force_visible or DisplayServer.is_touchscreen_available()


func _on_visibility_changed() -> void:
	if _race_over and visible:
		visible = false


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


## Top of the thumb zones in viewport pixels for a viewport vp: the minimap and the speed cluster of the HUD sit above it.
static func thumb_top(vp: Vector2) -> float:
	var usable: Rect2 = _usable_rect(vp)
	var btn: float = _button_px(usable, BUTTON_SIZE_FRAC)
	return usable.end.y - DEFAULT_MARGIN_PX - _zone_height(usable, ZONE_HEIGHT_FRAC, btn, DEFAULT_MARGIN_PX)


## Half the width of the car at the default chase framing, in viewport pixels.
static func car_half(usable: Rect2) -> float:
	return maxf(usable.size.x * CAR_HALF_W_FRAC, usable.size.y * CAR_HALF_H_FRAC)


## Nitro and drift square: 44 pt at least on a phone, bigger on a tall screen.
static func _button_px(usable: Rect2, frac: float) -> float:
	return maxf(usable.size.y * frac, MSTheme.button_h())


## Height of the thumb zones: a share of the screen height, and never less than the nitro and drift stack.
static func _zone_height(usable: Rect2, frac: float, btn: float, m: float) -> float:
	return maxf(usable.size.y * frac, btn * 2.0 + m)


func _layout(vp: Vector2) -> void:
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var usable: Rect2 = _usable_rect(vp)
	var m: float = margin_px
	var uw: float = usable.size.x
	var uh: float = usable.size.y
	var k: float = RaceHUD.hud_scale()
	var min_px: float = MSTheme.button_h()
	# The free band beside the car at the default chase framing: both thumb groups live inside it, never over the car.
	var band: float = maxf(uw * 0.5 - car_half(usable) - m * 2.0, min_px * 2.0 + m)
	var btn: float = minf(_button_px(usable, button_size_frac), maxf((band - m) * 0.5, min_px))
	var zone_h: float = _zone_height(usable, zone_height_frac, btn, m)
	var bottom: float = usable.end.y - m
	var steer_y: float = bottom - zone_h
	# Left thumb: the two steer pads side by side in the bottom-left corner.
	var steer_band: float = minf(band, uw * steer_width_frac * 2.0 + m)
	var steer_w: float = maxf((steer_band - m) * 0.5, 0.0)
	var steer_x: float = usable.position.x + m
	# Right thumb: nitro in the bottom-right corner, drift above it, the brake pedal left of the pair.
	var nitro := Rect2(usable.end.x - m - btn, bottom - btn, btn, btn)
	var drift := Rect2(nitro.position.x, nitro.position.y - m - btn, btn, btn)
	var pedal_w: float = maxf(minf(uw * pedal_width_frac, band - btn - m), min_px)
	var brake := Rect2(nitro.position.x - m - pedal_w, steer_y, pedal_w, zone_h)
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
static func _usable_rect(vp: Vector2) -> Rect2:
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
		var px: int = label_size * 2 if z == Zone.STEER_LEFT or z == Zone.STEER_RIGHT else label_size  # the < and > arrows are thin glyphs: they read at twice the word size
		var text: String = _label(z)
		while px > label_size / 2 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > shape.size.x - 12.0:
			px -= 1  # a long word (DERRAPE, DERRAPADA) shrinks to sit inside its pad instead of clipping at the edge
		var label_pos := Vector2(shape.position.x, shape.position.y + shape.size.y * 0.5 + float(px) * 0.35)
		_pad.draw_string(font, label_pos, text, HORIZONTAL_ALIGNMENT_CENTER, shape.size.x, px, label_color if held else Color(label_color, label_color.a * IDLE_LABEL_GAIN))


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
