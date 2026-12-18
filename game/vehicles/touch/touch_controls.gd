class_name TouchControls
extends CanvasLayer
## On-screen controls for a PlayerDriver, in the two lower corners where the thumbs rest. Bottom-left: the two steer
## zones side by side. Bottom-right: nitro (bottom corner) with drift above it, and the brake pedal left of them. The
## middle of the frame belongs to the car: both groups stay in the free band beside the chase-framed car (car_half).
## The minimap and the speed cluster sit on top of these groups (thumb_top). Top centre: the pause button and, under
## it, the camera button, beside the lap strip. Nothing sits over the standings plate or the lap clock.
## Tilt steering draws no steer zones.
## Look (2026-12-14): held pedals (steer, brake) are dark plates leaning like PLAY, tapped buttons (nitro, drift, pause,
## camera) are dark discs; every one carries a drawn icon and fills with the accent (the brake with red) while held. The
## nitro disc shows the tank as a lime ring and lights up whole when the tank is full. All of it is one triangle array.
signal pause_pressed

enum Zone { NONE, STEER_LEFT, STEER_RIGHT, BRAKE, NITRO, DRIFT }

const ZONE_COUNT: int = 6
const MIN_DIV: float = 0.0001  ## divisor floor, not a tunable
const PAUSE_SIDE_PX: float = 88.0  ## the pause button at 1080 px; on a phone the 44 pt target (MSTheme.button_h) is larger
const PAUSE_GAP_PX: float = 16.0  ## between the lap strip and the pause button
const EDGE_COL: Color = Color(0.945, 0.953, 0.949, 0.62)  ## pearl rim of a resting button (R8: 0.34 let the pads melt into the road)
const GRID_ALPHA: float = 0.35  ## the pads wait this faint on the grid, clear of the car, and come to full at GO
const EDGE_PX: float = 2.5
const FEATHER: float = HudTris.FEATHER_PX
const CAPTION_PX: int = 24  ## the word under the brake and drift icons
const CAPTION_MIN_PX: int = 16
const NITRO_STEPS: int = 60  ## the ring moves in this many steps: the pad is redrawn on a step, not every frame
const NITRO_RING_PX: float = 12.0
const CHIP_W_FRAC: float = 0.7  ## resting steer / brake chip, share of its zone
const CHIP_H_FRAC: float = 0.4
const STEER_HIT_W: float = 0.4  ## the steer hit areas reach this far across the screen,
const STEER_HIT_TOP: float = 0.45  ## and from this height down to the bottom edge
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
@export var idle_color: Color = MSTheme.tint(MSTheme.GRAPHITE, 0.8)  ## translucent carbon: the icon reads on a bright street through it
@export var pressed_color: Color = MSTheme.tint(MSTheme.ACCENT, 0.88)  ## the brand accent while held
@export var brake_color: Color = MSTheme.tint(MSTheme.RED, 0.88)  ## the brake pedal while held

var _driver: PlayerDriver = null
var _pad: Control = null
var _pause_btn: Button = null
var _cam_btn: Button = null
var _rects: Array[Rect2] = []
var _hit_rects: Array[Rect2] = []  ## the drawn zones grown by half the margin: a thumb between two pads still lands on one
var _touches: Dictionary = {}  ## touch index -> Zone
var _held_mask: int = 0  ## bit z set when zone z is held, for the redraw without allocating
var _tris := HudTris.new()
var _nitro: float = 1.0  ## tank 0..1 the ring shows
var _nitro_firing: bool = false
var _nitro_min: float = 0.0  ## least tank that starts the nitro: under it the bolt is grey
var _nitro_key: int = -1
var _grid: bool = false  ## countdown on: the pads are drawn faint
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
	_pause_btn.process_mode = Node.PROCESS_MODE_ALWAYS  # its touch-up comes after the pause: missed, it took no second finger for the rest of the race
	_strip_styles(_pause_btn)
	_pause_btn.draw.connect(_on_pause_draw)
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	add_child(_pause_btn)
	_cam_btn = Button.new()
	_cam_btn.name = "CameraButton"
	_cam_btn.focus_mode = Control.FOCUS_NONE
	_strip_styles(_cam_btn)
	_cam_btn.draw.connect(_on_cam_draw)
	_cam_btn.pressed.connect(_on_camera_pressed)
	add_child(_cam_btn)
	get_viewport().size_changed.connect(_on_viewport_resized)
	Settings.changed.connect(_on_settings_changed)
	_on_viewport_resized()


## Pause and camera draw their own disc: the button keeps only its hit area and its press.
func _strip_styles(b: Button) -> void:
	for state: String in ["normal", "hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _process(_delta: float) -> void:
	if not visible or _driver == null or not is_instance_valid(_driver):
		return
	var car: ArcadeCar = _driver.get_parent() as ArcadeCar
	if car != null:
		set_nitro(car.nitro_amount, car.nitro_active, car.spec.nitro_min_to_start if car.spec != null else 0.0)


## The tank the nitro button shows. Redraws only when the ring moves a step or the state changes.
func set_nitro(amount: float, firing: bool, min_to_start: float = 0.0) -> void:
	_nitro = clampf(amount, 0.0, 1.0)
	_nitro_firing = firing
	_nitro_min = min_to_start
	var key: int = floori(_nitro * float(NITRO_STEPS)) * 4 + (2 if firing else 0) + (1 if _nitro >= min_to_start else 0)
	if key != _nitro_key:
		_nitro_key = key
		if _pad != null:
			_pad.queue_redraw()


## Hides the pads and the pause button once the race is over (and lets go of any held pad), shows them again when a
## new race starts. Stays hidden even if something else turns the layer back on (the replay's exit does).
func set_race_over(over: bool) -> void:
	_race_over = over
	if over:
		visible = false
		_touches.clear()
		_push(true)
	else:
		visible = force_visible or DisplayServer.is_touchscreen_available()


## The grid before GO: the pads are faint so they never sit on the car, full at GO. One modulate, no redraw.
func set_grid(on: bool) -> void:
	_grid = on
	if _pad != null:
		_pad.modulate.a = GRID_ALPHA if on else 1.0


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
	_push(true)


## A paused tree stops _input, so releases during the pause menu or in the background are lost: drop every held touch.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_touches.clear()
		_push(true)


func _input(event: InputEvent) -> void:
	if not visible or _driver == null:
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			var z: int = _zone_at(st.position)
			if z != Zone.NONE:
				_touches[st.index] = z
				_push()
		elif _touches.has(st.index):
			var zone: int = _touches[st.index]
			_touches.erase(st.index)
			_push()
			if st.canceled:
				_driver.cancel_touch_taps(zone == Zone.BRAKE, zone == Zone.NITRO)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		var z2: int = _zone_at(sd.position)  # a finger that came down beside the pads and slides in counts too
		var is_steer: bool = z2 == Zone.STEER_LEFT or z2 == Zone.STEER_RIGHT
		var from_zone: int = _touches.get(sd.index, Zone.NONE)
		if from_zone == z2:
			return
		var steering_finger := from_zone == Zone.NONE or from_zone == Zone.STEER_LEFT or from_zone == Zone.STEER_RIGHT
		if is_steer and steering_finger:
			_touches[sd.index] = z2
			_push()
		elif (from_zone == Zone.BRAKE and z2 == Zone.DRIFT) or (from_zone == Zone.DRIFT and z2 == Zone.BRAKE):
			# Require the inner pad on a slide. A graze or crossing NITRO keeps the current pedal.
			var target: Rect2 = _rects[z2]
			if target.grow(-0.15 * minf(target.size.x, target.size.y)).has_point(sd.position):
				_touches[sd.index] = z2
				_push()
				_driver.cancel_brake_tap()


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
	# Right thumb: nitro in the bottom-right corner, drift above it, the brake pedal left of the pair. The first launch says so in words: i18n onboard.controls_body.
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
	# Wider than the drawn plates (2026-12-14, they were the zones alone): a thumb anywhere low on the left side steers.
	if Settings.steering_mode != "tilt":
		var split: float = steer_x + steer_w + m * 0.5
		var top: float = minf(vp.y * STEER_HIT_TOP, steer_y)
		_hit_rects[Zone.STEER_LEFT] = Rect2(0.0, top, split, vp.y - top)
		_hit_rects[Zone.STEER_RIGHT] = Rect2(split, top, vp.x * STEER_HIT_W - split, vp.y - top)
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
func _push(interrupted: bool = false) -> void:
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
		if interrupted:
			_driver.cancel_touch_taps()
	if _pad != null and is_instance_valid(_pad):
		_pad.queue_redraw()


func _on_pad_draw() -> void:
	var t: HudTris = _tris
	var words: Array = []  # [text, centre x, baseline y, width, size limit, colour], drawn after the one triangle array
	for z: int in range(1, ZONE_COUNT):
		var r: Rect2 = _rects[z]
		if r.size == Vector2.ZERO:
			continue
		var held: bool = ((_held_mask >> z) & 1) == 1
		var ink: Color = MSTheme.PEARL if not held or z == Zone.BRAKE else MSTheme.ACCENT_INK
		if z == Zone.NITRO:
			_draw_nitro(t, r, held)
			continue
		if z == Zone.DRIFT:
			var rad: float = _draw_disc(t, r.get_center(), minf(r.size.x, r.size.y) * 0.5, held)
			_icon_drift(t, r.get_center() - Vector2(0.0, rad * 0.17), rad * 1.25, ink, pressed_color if held else idle_color)
			words.append([_label(z), r.get_center().x, r.get_center().y + rad * 0.74, rad * 1.3, ink])
			continue
		# The big steer and brake zones draw a plate at their bottom edge instead of the whole zone: the zones are 36 %
		# of the screen height and their outlines ran across the player's car (the hit areas are the whole zones).
		# The two steer plates lean on each other, one margin apart (2026-12-14: centred in their zones, a thumb had to travel).
		var plate: Rect2 = _chip_rect(r, 1.0 if z == Zone.STEER_LEFT else (0.0 if z == Zone.STEER_RIGHT else 0.5))
		var skew: float = plate.size.y * MSTheme.SKEW_RATIO
		t.slant(plate, skew, (brake_color if z == Zone.BRAKE else pressed_color) if held else idle_color)
		t.outline(HudTris.slant_points(plate.grow(-EDGE_PX * 0.5), skew), MSTheme.tint(MSTheme.PEARL, 0.9) if held else EDGE_COL, EDGE_PX)
		var c: Vector2 = plate.get_center()
		if z == Zone.BRAKE:
			_icon_brake(t, c - Vector2(0.0, plate.size.y * 0.12), plate.size.y * 0.56, ink)
			words.append([_label(z), c.x - skew * 0.4, plate.end.y - plate.size.y * 0.1, plate.size.x - skew * 2.0 - 12.0, ink])
		else:
			_icon_chevron(t, c, plate.size.y * 0.6, -1.0 if z == Zone.STEER_LEFT else 1.0, ink)
	t.flush(_pad)
	var font: Font = MSTheme.font("tracked")
	for w: Array in words:
		var px: int = CAPTION_PX
		while px > CAPTION_MIN_PX and font.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > float(w[3]):
			px -= 1  # a long word (DERRAPE, DERRAPADA) shrinks to sit inside its button
		_pad.draw_string(font, Vector2(float(w[1]) - 150.0, w[2]), w[0], HORIZONTAL_ALIGNMENT_CENTER, 300.0, px, w[4])


## The dark disc of a tapped button, lime while held. Returns its radius.
func _draw_disc(t: HudTris, c: Vector2, half: float, held: bool) -> float:
	var rad: float = half - FEATHER
	t.disc(c, rad, pressed_color if held else idle_color)
	t.arc(c, rad - EDGE_PX * 0.5, EDGE_PX, 0.0, TAU, MSTheme.tint(MSTheme.PEARL, 0.9) if held else EDGE_COL)
	return rad


## Nitro: a ring that fills clockwise from the top with the tank, round the bolt. Under the least charge that starts it
## the bolt is grey, above it lime; a full tank or a firing one lights the whole disc, with a soft halo.
func _draw_nitro(t: HudTris, r: Rect2, held: bool) -> void:
	var c: Vector2 = r.get_center()
	var rad: float = minf(r.size.x, r.size.y) * 0.5 - FEATHER
	var lit: bool = _nitro_firing or _nitro >= NitroBar.FULL_EPS
	var usable: bool = lit or (_nitro > 0.0 and _nitro >= _nitro_min)
	if lit:
		t.disc(c, rad, MSTheme.tint(MSTheme.ACCENT, 0.4), 12.0)
	t.disc(c, rad, idle_color)
	var ring_r: float = rad - NITRO_RING_PX * 0.5 - 2.0
	t.arc(c, ring_r, NITRO_RING_PX, 0.0, TAU, MSTheme.tint(MSTheme.PEARL, 0.2))
	if _nitro > 0.0:
		t.arc(c, ring_r, NITRO_RING_PX, -PI * 0.5, TAU * _nitro, MSTheme.PEARL if _nitro_firing else (MSTheme.ACCENT if usable else MSTheme.TITANIUM))
	if lit or held:
		t.disc(c, ring_r - NITRO_RING_PX * 0.5 - 4.0, MSTheme.tint(MSTheme.ACCENT, 1.0 if usable else 0.35))
	var col: Color = MSTheme.ACCENT_INK if lit or (held and usable) else (MSTheme.ACCENT if usable else MSTheme.tint(MSTheme.TITANIUM, 0.7))
	NitroBar.bolt(t, c, rad * 1.02, col)


## A heavy chevron, h tall, pointing dir (-1 left, 1 right).
func _icon_chevron(t: HudTris, c: Vector2, h: float, dir: float, col: Color) -> void:
	var q := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.4, -0.5), Vector2(0.0, -0.5), Vector2(0.4, 0.0), Vector2(0.0, 0.0), Vector2(0.0, 0.5), Vector2(-0.4, 0.5)]:
		q.append(c + Vector2(p.x * dir, p.y) * h)
	t.convex(PackedVector2Array([q[0], q[1], q[2], q[3]]), col)
	t.convex(PackedVector2Array([q[3], q[2], q[4], q[5]]), col)
	t.outline(PackedVector2Array([q[0], q[1], q[2], q[4], q[5], q[3]]), col, 2.0)


## The brake sign of a dashboard, h tall: a ring with an exclamation mark between two shoes.
func _icon_brake(t: HudTris, c: Vector2, h: float, col: Color) -> void:
	t.arc(c, h * 0.36, h * 0.1, 0.0, TAU, col)
	for side: float in [0.0, PI]:
		t.arc(c, h * 0.56, h * 0.1, side - 0.85, 1.7, col)
	t.soft(_box(c - Vector2(0.0, h * 0.06), Vector2(h * 0.1, h * 0.26)), col)
	t.soft(_box(c + Vector2(0.0, h * 0.15), Vector2(h * 0.1, h * 0.09)), col)


## A car seen from above, turned out of the two marks its tyres leave.
func _icon_drift(t: HudTris, c: Vector2, h: float, col: Color, ground: Color) -> void:
	var xf := Transform2D(deg_to_rad(38.0), c + Vector2(h * 0.1, -h * 0.1))
	for side: float in [-1.0, 1.0]:  # the marks: two arcs that sweep away under the car
		t.arc(c + Vector2(h * 0.46, h * 0.5), h * (0.62 + side * 0.11), h * 0.07, PI * 1.02, PI * 0.26, Color(col, col.a * 0.8))
	t.soft(xf * PackedVector2Array([Vector2(-0.13, -0.4) * h, Vector2(0.13, -0.4) * h, Vector2(0.19, -0.28) * h, Vector2(0.19, 0.32) * h,
		Vector2(0.14, 0.4) * h, Vector2(-0.14, 0.4) * h, Vector2(-0.19, 0.32) * h, Vector2(-0.19, -0.28) * h]), col)
	var glass: Color = Color(ground, 1.0)
	t.soft(xf * PackedVector2Array([Vector2(-0.13, -0.17) * h, Vector2(0.13, -0.17) * h, Vector2(0.1, -0.05) * h, Vector2(-0.1, -0.05) * h]), glass, 0.5)
	t.soft(xf * PackedVector2Array([Vector2(-0.1, 0.18) * h, Vector2(0.1, 0.18) * h, Vector2(0.12, 0.27) * h, Vector2(-0.12, 0.27) * h]), glass, 0.5)


static func _box(c: Vector2, s: Vector2) -> PackedVector2Array:
	return HudTris.slant_points(Rect2(c - s * 0.5, s), 0.0)


## The resting look of a big zone: a chip on its bottom edge, at align (0 left, 0.5 centre, 1 right).
func _chip_rect(r: Rect2, align: float = 0.5) -> Rect2:
	var w: float = minf(r.size.x * CHIP_W_FRAC, CHIP_MAX_PX.x)
	var h: float = minf(r.size.y * CHIP_H_FRAC, CHIP_MAX_PX.y)
	return Rect2(r.position.x + (r.size.x - w) * align, r.end.y - h, w, h)


## The words under the icons go through I18n; steering and nitro are icons alone.
func _label(zone: int) -> String:
	match zone:
		Zone.BRAKE:
			return I18n.t("touch.brake")
		Zone.DRIFT:
			return I18n.t("touch.drift")
	return ""


## Two bars and no text, so the pause glyph needs no translation.
func _on_pause_draw() -> void:
	var t := HudTris.new()
	var c: Vector2 = _pause_btn.size * 0.5
	var held: bool = _pause_btn.button_pressed or _pause_btn.is_pressed()
	var rad: float = _draw_disc(t, c, minf(c.x, c.y), held)
	for side: float in [-1.0, 1.0]:
		t.soft(_box(c + Vector2(side * rad * 0.24, 0.0), Vector2(rad * 0.26, rad * 0.8)), MSTheme.ACCENT_INK if held else MSTheme.PEARL)
	t.flush(_pause_btn)


## Camera glyph: a body, its viewfinder hump and a lens, no text.
func _on_cam_draw() -> void:
	var t := HudTris.new()
	var c: Vector2 = _cam_btn.size * 0.5
	var held: bool = _cam_btn.is_pressed()
	var rad: float = _draw_disc(t, c, minf(c.x, c.y), held)
	var ink: Color = MSTheme.ACCENT_INK if held else MSTheme.PEARL
	var ground: Color = Color(pressed_color if held else idle_color, 1.0)
	t.soft(PackedVector2Array([c + Vector2(-0.18, -0.42) * rad, c + Vector2(0.18, -0.42) * rad, c + Vector2(0.28, -0.24) * rad, c + Vector2(-0.28, -0.24) * rad]), ink)
	t.soft(_box(c + Vector2(0.0, rad * 0.07), Vector2(rad * 1.06, rad * 0.66)), ink)
	t.disc(c + Vector2(0.0, rad * 0.07), rad * 0.25, ground)
	t.disc(c + Vector2(0.0, rad * 0.07), rad * 0.14, ink)
	t.flush(_cam_btn)


## Same action the keyboard C key and pad Y send, so the chase camera needs no touch code of its own.
func _on_camera_pressed() -> void:
	var ev := InputEventAction.new()
	ev.action = "camera_toggle"
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()  # matching release, so the action is not left held
	up.action = "camera_toggle"
	Input.parse_input_event(up)
