class_name GarageHud
extends Control
## 2D layer of the garage over the 3D view, in the style of a car-maker configurator. Top bar: BACK, camera presets, REP
## and CASH. Left: car name, class, ownership chip, four stat bars in real units (the upgrade gain in GO) and the BUY /
## SELECT button. Right: PAINT / RIMS / UPGRADES text tabs and RACE. Bottom: the collection strip. A car or upgrade
## purchase opens a confirmation first; CONFIRM then emits the signal the old button emitted. It only emits signals and
## shows what garage.gd hands it; GameState and CarMaterials are touched by garage.gd. Strings go through I18n.t.
## Layout rules: docs/design/GARAGE.md.

signal back_pressed
signal race_pressed
signal view_pressed(view: String)
signal paint_previewed(colour: Color)
signal paint_committed(colour: Color)
signal rim_pressed(colour: Color)
signal upgrade_pressed(part: String)
signal preview_requested(part: String)  ## a BUY row was touched or hovered: its gain shows on the stat bars
signal car_step_pressed(dir: int)  ## collection: -1 previous car, +1 next car (a card jumps by repeating this)
signal car_action_pressed  ## BUY, SELECT (after the confirmation for a purchase)

const PAINTS: Array[Color] = [
	Color("8E0F1E"), Color("0A1A5C"), Color("33363B"), Color("E8E9EE"), Color("0B0D12"), Color("1F5F7A"),
	Color("6B2D4A"), Color("FFC23D"), Color("0F4D2E"), Color("A9AFBA"), Color("4B1E8C"), Color("C4501B"),
]
const RIM_KEYS: PackedStringArray = [
	"garage.rim_gunmetal", "garage.rim_silver", "garage.rim_graphite", "garage.rim_chrome", "garage.rim_white", "garage.rim_bronze",
]
const RIM_COLOURS: Array[Color] = [
	Color(0.314, 0.333, 0.369), Color(0.75, 0.77, 0.8), Color(0.2, 0.21, 0.23), Color(0.92, 0.93, 0.95), Color(0.95, 0.95, 0.92), Color(0.55, 0.36, 0.18),
]
const PARTS: PackedStringArray = ["engine", "tires", "nitro", "weight"]
const PART_KEYS: Dictionary = {"engine": "garage.part_engine", "tires": "garage.part_tires", "nitro": "garage.part_nitro", "weight": "garage.part_weight"}
const PART_STAT: Dictionary = {"engine": "speed", "tires": "handling", "nitro": "nitro", "weight": "accel"}  ## the stat each part moves
const STATS: PackedStringArray = ["speed", "accel", "handling", "nitro"]
const STAT_KEYS: Dictionary = {"speed": "garage.stat_speed", "accel": "garage.stat_accel", "handling": "garage.stat_handling", "nitro": "garage.stat_nitro"}
const STAT_UNIT_KEYS: Dictionary = {"speed": "garage.unit_kmh", "accel": "garage.unit_ms2", "handling": "garage.unit_grip", "nitro": "garage.unit_kmh"}  ## nitro: the speed a full tank adds
const VIEWS: PackedStringArray = ["front", "side", "rear34", "overview"]
const VIEW_KEYS: Dictionary = {"front": "garage.view_front", "side": "garage.view_side", "rear34": "garage.view_rear", "overview": "garage.view_overview"}
const PAGES: PackedStringArray = ["paint", "rims", "upgrades"]
const PAGE_KEYS: Dictionary = {"paint": "garage.tab_paint", "rims": "garage.tab_rims", "upgrades": "garage.tab_upgrades"}
const MARGIN_PX: float = 40.0
const TOP_BAR_H: float = 64.0
const LEFT_W: float = 240.0  ## phone identity column (240: the compact stat card gives the car more width, lead 2026-12-08), before MSTheme.px (the phone stat block sits right of it, not under the car)
const PANEL_W: float = 340.0  ## right panel, before MSTheme.px (460 kept the car under half the width; the brief is 55-60 %)
const PANEL_W_PHONE: float = 348.0  ## phone: 4 swatches of 124 px + gaps = 522 px; the car gets the rest
const PANEL_PAD_PX: float = 64.0  ## the right panel's own padding on top of PANEL_W (its plate is this much wider)
const LEFT_W_DESKTOP: float = 320.0  ## slimmer stat column on desktop: the car gets the room
const FREE_GAP_PX: float = 8.0  ## air between the car's bounding box and the HUD blocks
const PANEL_GAP_PX: float = 24.0  ## gap between the collection strip and the right panel
const SWATCH_PX: float = 64.0
const SWATCH_COLS_DESKTOP: int = 6  ## six swatches a row fill the 380 px desktop panel
const PAGE_H_PHONE: float = 524.0  ## phone page area height in px: 4 upgrade rows of 124 px + 8 px gaps
const PIP_PX: float = 24.0
const PIP_GAP_PX: float = 7.0
const TOUCH_H: float = 88.0  ## BUY and car action buttons: touch targets at 1080 px (the test checks this value)
const CARD_W: float = 262.0  ## collection card, before MSTheme.px
const CARD_H: float = 136.0
const CARD_H_PHONE: float = 160.0  ## phone cards do not take the 1.5 boost: the strip must leave room for the stat block
const CAPTION_H: float = 22.0
const BAR_PX: float = 8.0  ## stat bar height, scaled for the phone (6 unscaled px read as a hairline on a 2556x1179 screen)
const GRADIENT_H: float = 40.0  ## hue and value strips: touch height (the drawn track is TRACK_H)
const TRACK_H: float = 8.0
const STEP_SATURATION: float = 0.85
const VALUE_FLOOR: float = 0.1
const SHAKE_S: float = 0.36
const SHAKE_RAD: float = 0.035
const MSG_HOLD_S: float = 1.6
const GUIDE_HOLD_S: float = 8.0  ## the guided-upgrade line stays while the player finds the lit BUY
const ICON: Script = preload("res://ui/theme/ui_icon.gd")
const THUMB_DIR: String = "res://assets/ui/car_thumbs/"  ## collection thumbnails (devtools/scenarios/ui_car_thumbs.gd)
const STAT_ICONS: Dictionary = {"speed": "speed", "accel": "accel", "handling": "grip", "nitro": "nitro"}
const PAGE_ICONS: Dictionary = {"paint": "brush", "rims": "rim", "upgrades": "upgrade"}
const CLASS_LETTER: Dictionary = {"street": "S", "classic": "C", "hatch": "H", "muscle": "M", "gt": "GT", "sport": "SP", "super": "SS", "hyper": "HY"}
const MSG_FADE_S: float = 0.4
## Selection entrance (play_select_entrance): the maker block fades in, the class letter pops, the stat bars sweep up.
const SELECT_FADE_S: float = 0.3
const SELECT_BAR_S: float = 0.4
const SELECT_BAR_STAGGER: float = 0.05
const SELECT_POP_S: float = 0.34

const SETTINGS_SCENE: String = "res://ui/menus/settings_menu.tscn"

var _settings: Node = null  ## the settings overlay while it is open
var _keyed: Array = []  ## [node, i18n key, prefix] for static text
var _state: Dictionary = {}
var _msg_key: String = ""
var _msg_error: bool = false
var _car_name: Label  ## the model line of _brand
var _brand: BrandBadge
var _brand_tag: Label
var _car_class: Label
var _spec_line: Label
var _tagline: Label
var _class_badge: Label
var _chip_box: PanelContainer
var _chip: Label
var _hint: Label
var _cash_caption: Label
var _cash_value: Label
var _rep_value: Label
var _stat_labels: Dictionary = {}
var _stat_values: Dictionary = {}
var _stat_deltas: Dictionary = {}
var _stat_units: Dictionary = {}
var _bars: Dictionary = {}
var _ghosts: Dictionary = {}  ## stat -> ProgressBar under the live bar; its fill is the gain of the previewed upgrade
var _tabs: Dictionary = {}
var _pages: Dictionary = {}
var _swatch_buttons: Array[Button] = []
var _rim_buttons: Array[Button] = []
var _rows: Dictionary = {}
var _views: Dictionary = {}
var _cards: Dictionary = {}  ## car id -> {button, state}
var _strip_ids: Array[String] = []
var _collection_count: Label = null  ## "owned / total" beside the collection caption (desktop)
var _strip_row: HBoxContainer
var _strip_scroll: ScrollContainer
var _msg: Label
var _msg_tw: Tween = null
var _shake_tw: Tween = null
var _select_tw: Tween = null  ## the selection entrance; a new pick restarts it
var _hue_strip: GradientStrip
var _value_strip: GradientStrip
var _back_btn: Button
var _race_btn: Button
var _car_prev: Button
var _car_next: Button
var _car_action: Button
var _confirm: Control
var _confirm_item: Label
var _confirm_brand: BrandBadge  ## car purchases: maker emblem and model instead of the plain name
var _confirm_price: Label
var _confirm_balance: Label
var _confirm_ok: Button
var _confirm_cancel: Button
var _pending: Dictionary = {}  ## the purchase waiting for CONFIRM: kind car or upgrade, part, item, cost, balance
var _return_focus: Control = null
var _hue: float = 0.0
var _value: float = 1.0
var _built: bool = false


## Inner control: a gradient strip (hue or value) that reports a 0..1 position while dragged and when released.
class GradientStrip extends Control:
	signal changed(t: float)
	signal released(t: float)
	var mode: String = "hue"
	var t: float = 0.0
	var base_hue: float = 0.0
	var _drag: bool = false
	var _tex: ImageTexture = null

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(0.0, MSTheme.px(GarageHud.GRADIENT_H))

	func set_position_t(v: float) -> void:
		t = clampf(v, 0.0, 1.0)
		queue_redraw()

	func _colour_at(v: float) -> Color:
		if mode == "hue":
			return Color.from_hsv(v, GarageHud.STEP_SATURATION, 1.0)
		return Color.from_hsv(base_hue, GarageHud.STEP_SATURATION, GarageHud.VALUE_FLOOR + (1.0 - GarageHud.VALUE_FLOOR) * v)

	func _draw() -> void:
		var img := Image.create(128, 1, false, Image.FORMAT_RGBA8)
		for x: int in 128:
			img.set_pixel(x, 0, _colour_at(float(x) / 127.0))
		_tex = ImageTexture.create_from_image(img)
		var th: float = MSTheme.px(GarageHud.TRACK_H)
		draw_texture_rect(_tex, Rect2(0.0, (size.y - th) * 0.5, size.x, th), false)
		var c := Vector2(clampf(t * size.x, th, size.x - th), size.y * 0.5)
		draw_circle(c, th * 1.35, MSTheme.GRAPHITE)
		draw_circle(c, th * 1.05, MSTheme.PEARL)
		draw_circle(c, th * 0.6, _colour_at(t))

	func _gui_input(e: InputEvent) -> void:
		var mb: InputEventMouseButton = e as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag = true
				_set_from_x(mb.position.x)
			elif _drag:
				_drag = false
				released.emit(t)
			accept_event()
			return
		var mm: InputEventMouseMotion = e as InputEventMouseMotion
		if mm != null and _drag:
			_set_from_x(mm.position.x)
			accept_event()
			return
		if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
			var step: float = 0.02 if e.is_action_pressed("ui_right") else -0.02
			set_position_t(t + step)
			changed.emit(t)
			released.emit(t)
			accept_event()

	func _set_from_x(x: float) -> void:
		set_position_t(x / maxf(size.x, 1.0))
		changed.emit(t)


## Screen rect the car may fill (canvas px): right of the identity column, left of the panel, under the top bar,
## above the collection strip, FREE_GAP_PX of air on each side. Read after the layout settled (garage.gd _fit_orbit).
func car_rect() -> Rect2:
	var head: Control = find_child("CarHead", false, false) as Control
	var panel: Control = find_child("Panel", false, false) as Control
	var bar: Control = find_child("TopBar", false, false) as Control
	var strip: Control = find_child("Collection", false, false) as Control
	if head == null or panel == null or bar == null or strip == null:
		return Rect2()
	var gap: float = MSTheme.px(FREE_GAP_PX)
	var l: float = head.get_global_rect().end.x + gap
	var r: float = panel.get_global_rect().position.x - gap
	var t: float = bar.get_global_rect().end.y + gap
	var b: float = strip.get_global_rect().position.y - gap
	return Rect2(l, t, maxf(r - l, 0.0), maxf(b - t, 0.0))


## Width of the identity and stats column. The phone keeps the wider one (two stat columns side by side).
static func panel_w() -> float:
	return PANEL_W_PHONE if MSTheme.phone else PANEL_W


static func left_w() -> float:
	return LEFT_W if MSTheme.phone else LEFT_W_DESKTOP


func _ready() -> void:
	build()


## Builds the whole layer once. Safe to call again; it does nothing after the first build.
func build() -> void:
	if _built:
		return
	_built = true
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ins: Vector4 = MSTheme.safe_insets()
	_build_scrims()
	_build_top_bar(ins)
	_build_identity(ins)
	_build_panel(ins)
	_build_strip(ins)
	_build_confirm()
	apply_language()


# --- layout ------------------------------------------------------------------

## Multiplier that turns the white thumbnail body to the paint's hue; value lifted so dark paints do not go black.
static func _paint_tint(paint: Color) -> Color:
	return Color.from_hsv(paint.h, minf(paint.s * 0.9, 0.9), 1.0)


## Graphite gradients behind the left column and the collection strip: type stays readable over the bright city view.
func _build_scrims() -> void:
	for side: String in ["left", "bottom"]:
		var g := Gradient.new()
		g.set_color(0, Color(MSTheme.GRAPHITE, 0.86 if side == "left" else 0.8))
		g.set_color(1, Color(MSTheme.GRAPHITE, 0.0))
		if side == "left":  # holds its darkness under the column text, then fades out before the car's free rect
			g.add_point(0.7, Color(MSTheme.GRAPHITE, 0.74))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2.ZERO if side == "left" else Vector2(0.0, 1.0)
		gt.fill_to = Vector2(1.0, 0.0) if side == "left" else Vector2.ZERO
		var tr := TextureRect.new()
		tr.name = "Scrim_" + side
		tr.texture = gt
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if side == "left":  # the column's width plus a short fade (0.46 of the screen darkened the car's nose)
			tr.anchor_bottom = 1.0
			tr.offset_right = MSTheme.safe_insets().x + MARGIN_PX + MSTheme.px(left_w()) + MSTheme.px(56.0)
		else:  # from just above the collection strip (0.68 dimmed the wheels)
			tr.anchor_top = 0.74 if MSTheme.phone else 0.77
			tr.anchor_right = 1.0
			tr.anchor_bottom = 1.0
		add_child(tr)


## Section caption with the two red slashes of the brand ("GARAJ", "ARAC KOLEKSIYONU").
func _section(key: String, px: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	row.add_child(ICON.new("slashes", float(px) * 0.9, MSTheme.RED))
	row.add_child(_keyed_label(key, "tracked", px, MSTheme.PEARL))
	return row

func _bar_h() -> float:
	return maxf(maxf(TOP_BAR_H, MSTheme.button_h()), MSTheme.px(TOUCH_H) if MSTheme.phone else 0.0)  # phone: the camera tabs are 132 px touch targets


func _touch_h() -> float:
	return maxf(TOUCH_H, MSTheme.button_h())


func _top_y(ins: Vector4) -> float:
	return ins.y + MARGIN_PX


func _content_y(ins: Vector4) -> float:
	return ins.y + MARGIN_PX + _bar_h() + MARGIN_PX


func _spacer() -> Control:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _build_top_bar(ins: Vector4) -> void:
	var bar := HBoxContainer.new()
	bar.name = "TopBar"
	bar.add_theme_constant_override("separation", MSTheme.GRID_PX * (1 if MSTheme.phone else 3))  # phone: weighted Inter tabs left no room for the gear
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: float = _top_y(ins)
	var bar_right: float = ins.z + MARGIN_PX
	if MSTheme.phone:  # the phone panel starts at the top margin: the view labels must end before its plate, not run under it
		bar_right += MSTheme.px(panel_w() + PANEL_PAD_PX + PANEL_GAP_PX)
	_place(bar, 0.0, 0.0, 1.0, 0.0, ins.x + MARGIN_PX, top, -bar_right, top + _bar_h())

	var logo := Logotype.new((0.32 if MSTheme.phone else 0.42) * MSTheme.k(), true)  # phone: BACK shares the bar, the camera tabs must end before the panel
	logo.name = "Logo"
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.visible = not MSTheme.phone  # no phone bar has room for BACK, the logo, four 132 px camera tabs and the gear (D1 2026-12-07: the gear ran under the panel); the wall sign carries the brand
	bar.add_child(logo)
	bar.add_child(_spacer())

	var views := HBoxContainer.new()
	views.name = "Views"
	views.add_theme_constant_override("separation", MSTheme.GRID_PX)
	views.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for v: String in VIEWS:
		var b: Button = _button(VIEW_KEYS[v], Vector2(MSTheme.px(TOUCH_H) if MSTheme.phone else 0.0, _bar_h()))
		b.theme_type_variation = &"GhostButton"
		b.add_theme_font_override("font", MSTheme.font("tracked"))
		b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(15)))
		var view: String = v
		b.pressed.connect(func() -> void: view_pressed.emit(view))
		views.add_child(b)
		_views[v] = b
	if true:  # bare text over the concrete and the city photo was unreadable (phone: 11 pt type): a plate on every layout
		var plate: PanelContainer = _plate(views, "ViewsPlate")
		var sb: StyleBoxFlat = plate.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		sb.set_content_margin_all(2.0)
		plate.add_theme_stylebox_override("panel", sb)
		views.add_theme_constant_override("separation", 0)
		bar.add_child(plate)
	else:
		bar.add_child(views)  # quiet text row: the studio is dark, no plate needed
	if MSTheme.phone:  # the wallet is in the phone panel, so the settings gear closes the bar here; on desktop it follows the wallet plate
		bar.add_child(_settings_button())


## Gear at the end of the top bar, on a plate like the camera tabs: opens the existing settings screen as an overlay and
## BACK there returns to the garage. There is no notification system in the game, so no bell is drawn.
func _settings_button() -> Control:
	var side: float = maxf(_bar_h(), MSTheme.button_h())
	var b := Button.new()
	b.name = "SettingsButton"
	b.theme_type_variation = &"GhostButton"
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = I18n.t("menu.settings")
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(ICON.new("gear", side * 0.46, MSTheme.PEARL))
	b.add_child(centre)
	b.pressed.connect(_open_settings)
	var plate: PanelContainer = _plate(b, "SettingsPlate")
	var sb: StyleBoxFlat = plate.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	sb.set_content_margin_all(2.0)
	plate.add_theme_stylebox_override("panel", sb)
	return plate


func _open_settings() -> void:
	if _settings != null or not ResourceLoader.exists(SETTINGS_SCENE):
		return
	var s: SettingsMenu = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsMenu
	s.overlay = true
	s.closed.connect(func() -> void: _settings = null)
	_settings = s
	add_child(s)



## Dark plate behind top-bar text: the room's ceiling lights wash out bare labels.
func _plate(inner: Control, plate_name: String) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.name = plate_name
	plate.add_theme_stylebox_override("panel", MSTheme.box(MSTheme.PLATE_BG, MSTheme.BORDER))
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.add_child(inner)
	return plate


func _build_identity(ins: Vector4) -> void:
	var col := VBoxContainer.new()
	col.name = "CarHead"
	col.add_theme_constant_override("separation", MSTheme.GRID_PX)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: float = _content_y(ins)
	_place(col, 0.0, 0.0, 0.0, 0.0, ins.x + MARGIN_PX, top, ins.x + MARGIN_PX + MSTheme.px(left_w()), top)
	col.custom_minimum_size.x = MSTheme.px(left_w())  # fixed width: the car's free rect (car_rect) must not change with BUY / SELECT

	_back_btn = _button("common.back", Vector2(MSTheme.px(180.0), maxf(MSTheme.px(48.0), MSTheme.button_h())))
	_back_btn.name = "Back"
	_back_btn.theme_type_variation = &"GhostButton"
	_back_btn.icon = _icon_tex("back", MSTheme.px(22))
	_back_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_back_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back_btn.pressed.connect(func() -> void: back_pressed.emit())
	if MSTheme.phone:  # the top bar has room left of the logo; the column needs the row for the stat block
		var bar: HBoxContainer = find_child("TopBar", false, false) as HBoxContainer
		_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_back_btn.custom_minimum_size.x = 0.0
		bar.add_child(_back_btn)
		bar.move_child(_back_btn, 0)
	else:
		col.add_child(_back_btn)
	_brand = BrandBadge.new(MSTheme.px(42 if MSTheme.phone else 54), MSTheme.px(18), MSTheme.px(28))  # phone: the stat rows sit under the name, BUY / SELECT must end above the strip
	_brand.name = "BrandBadge"
	_car_name = _brand.model_label()
	col.add_child(_brand)
	_brand_tag = MSTheme.make_label("", "tracked", MSTheme.px(15), MSTheme.TITANIUM)
	_brand_tag.name = "BrandTag"
	_brand_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long maker line ran past the column over the wall sign
	_brand_tag.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
	_brand.add_child(_brand_tag)  # inside the badge: no extra row gap
	var class_row := HBoxContainer.new()
	class_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	class_row.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	var badge := PanelContainer.new()
	var bsb: StyleBoxFlat = MSTheme.box(MSTheme.RED, MSTheme.RED, 0)
	bsb.content_margin_left = MSTheme.px(10)
	bsb.content_margin_right = MSTheme.px(10)
	bsb.content_margin_top = 2.0
	bsb.content_margin_bottom = 2.0
	badge.add_theme_stylebox_override("panel", bsb)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_class_badge = MSTheme.make_label("S", "slant", MSTheme.px(24), MSTheme.PEARL)
	badge.add_child(_class_badge)
	class_row.add_child(badge)
	_car_class = MSTheme.make_label("", "tracked", MSTheme.px(16), MSTheme.TITANIUM)
	_car_class.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_car_class.visible = not MSTheme.phone  # the letter badge carries the class on the phone; the full name widened the column into the car
	class_row.add_child(_car_class)
	col.add_child(class_row)
	# the car's own numbers (SpecSheet: power from its force curve, measured 0-100, weight, the engine the audio plays)
	_spec_line = MSTheme.make_label("", "tracked", MSTheme.px(16), MSTheme.PEARL)
	_spec_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # the weighted Inter line widened the column into the car
	_spec_line.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
	col.add_child(_spec_line)
	_tagline = MSTheme.make_label("", "tracked", MSTheme.px(15), MSTheme.STEEL)
	_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tagline.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
	col.add_child(_tagline)
	_chip_box = PanelContainer.new()
	_chip_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chip = MSTheme.make_label("", "tracked", MSTheme.px(18), MSTheme.PEARL)
	_chip_box.add_child(_chip)
	_chip_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	class_row.add_child(_chip_box)  # class and ownership chip share one row: the column ends above the strip with BUY / SELECT shown
	_hint = _keyed_label("garage.hint", "tracked", MSTheme.px(16), MSTheme.STEEL)
	col.add_child(_hint)

	# one column of four rows under the name on both layouts: at 19.5:9 the old 2x2 block sat over the car's roof
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", MSTheme.GRID_PX / 2 if MSTheme.phone else MSTheme.GRID_PX + 4)  # desktop: BUY / SELECT ends above the strip caption
	stats.name = "Stats"
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stat_card: PanelContainer = _plate(stats, "StatCard")  # lead brief 2026-12-08: the stats read as one compact card
	var sb: StyleBoxFlat = (stat_card.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	for side: int in 4:
		sb.set_content_margin(side, float(MSTheme.px(10)))
	stat_card.add_theme_stylebox_override("panel", sb)
	stat_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stat_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stat_card)
	_build_stats(stats)

	_car_action = Button.new()
	_car_action.name = "CarAction"
	_car_action.custom_minimum_size = Vector2(MSTheme.px(left_w()), _touch_h())
	_car_action.focus_mode = Control.FOCUS_ALL
	_car_action.pressed.connect(_on_car_action)
	# red outline: the default dark slab read as a stray panel under the stat bars (GPU run 20261203_191912)
	_car_action.add_theme_stylebox_override("normal", MSTheme.box(MSTheme.GRAPHITE_2, MSTheme.RED, 2))
	_car_action.add_theme_stylebox_override("hover", MSTheme.box(MSTheme.tint(MSTheme.RED, 0.25), MSTheme.RED, 2))
	_car_action.add_theme_color_override("font_color", MSTheme.PEARL)
	col.add_child(_car_action)


func _build_stats(box: Container) -> void:
	for s: String in STATS:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", MSTheme.GRID_PX / 2)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", MSTheme.GRID_PX)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not MSTheme.phone:
			head.add_child(ICON.new(STAT_ICONS[s], float(MSTheme.px(24)), MSTheme.TITANIUM))
		var lab: Label = _keyed_label(STAT_KEYS[s], "tracked", MSTheme.px(17), MSTheme.TITANIUM)
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(lab)
		var delta := MSTheme.make_label("", "digits", MSTheme.px(20), MSTheme.GO)
		delta.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(delta)
		var value := MSTheme.make_label("", "slant", MSTheme.px(20 if MSTheme.phone else 32), MSTheme.PEARL)
		value.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(value)
		var unit: Label = _keyed_label(STAT_UNIT_KEYS[s], "tracked", MSTheme.px(14), MSTheme.TITANIUM)
		unit.size_flags_vertical = Control.SIZE_SHRINK_END
		unit.visible = not MSTheme.phone
		head.add_child(unit)
		row.add_child(head)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# the live bar sits on top of a ghost bar that carries the track and, in preview, the gain
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(0.0, MSTheme.px(BAR_PX))
		holder.name = "StatBar_" + s
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ghost := ProgressBar.new()
		ghost.show_percentage = false
		ghost.max_value = 1.0
		ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.add_theme_stylebox_override("background", _track_box())
		holder.add_child(ghost)
		for f: float in [0.25, 0.5, 0.75]:  # quarter ticks: the bar reads as a scale, not a plain strip
			var tick := ColorRect.new()
			tick.color = MSTheme.tint(MSTheme.GRAPHITE, 0.9)
			tick.anchor_left = f
			tick.anchor_right = f
			tick.anchor_top = 0.0
			tick.anchor_bottom = 1.0
			tick.offset_right = 1.0
			tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(tick)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		bar.add_theme_stylebox_override("fill", _fill_box(MSTheme.RED))
		holder.add_child(bar)
		row.add_child(holder)
		box.add_child(row)
		_stat_labels[s] = lab
		_stat_values[s] = value
		_stat_deltas[s] = delta
		_stat_units[s] = unit
		_ghosts[s] = ghost
		_bars[s] = bar


## Collection strip along the bottom, left of the right panel: [<] cards [>]. A card jumps to its car.
func _build_strip(ins: Vector4) -> void:
	var wrap := VBoxContainer.new()
	wrap.name = "Collection"
	wrap.add_theme_constant_override("separation", MSTheme.GRID_PX)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bottom: float = -(ins.w + MARGIN_PX)
	var strip_h: float = _card_h() + (0.0 if MSTheme.phone else MSTheme.px(CAPTION_H) + MSTheme.GRID_PX * 2)
	_place(wrap, 0.0, 1.0, 1.0, 1.0, ins.x + MARGIN_PX, bottom - strip_h, -(ins.z + MARGIN_PX + MSTheme.px(panel_w() + PANEL_PAD_PX + PANEL_GAP_PX)), bottom)
	if not MSTheme.phone:  # the phone strip gives the caption's row to the car
		var sec: HBoxContainer = _section("garage.collection", MSTheme.px(17))
		_collection_count = MSTheme.make_label("", "digits", MSTheme.px(15), MSTheme.STEEL)
		_collection_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sec.add_child(_collection_count)
		wrap.add_child(sec)

	var row := HBoxContainer.new()
	row.name = "Carousel"
	row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	wrap.add_child(row)
	_car_prev = _arrow("<", "CarPrev", -1)
	row.add_child(_car_prev)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_strip_scroll = scroll
	scroll.resized.connect(_fit_cards)
	_strip_row = HBoxContainer.new()
	_strip_row.name = "Cards"
	_strip_row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	scroll.add_child(_strip_row)
	for id: String in CarCatalog.garage_ids():
		if CarCatalog.is_heritage(id) and _strip_row.find_child("ClassicsDivider", false, false) == null:
			_strip_row.add_child(_classics_divider())
		_strip_card(id)
	_car_next = _arrow(">", "CarNext", 1)
	row.add_child(_car_next)


## Class line of a car: the heritage cars (Nightforge) read as 1930s classics, not as the tuner class they race in.
func _class_text(id: String, cls: String) -> String:
	return GarageText.t("garage.class_heritage" if CarCatalog.is_heritage(id) else "garage.class_" + cls)


## Section card in front of the heritage cars: card-sized (the strip still shows whole cards), graphite with a red edge
## and the CLASSICS label. Not a button: the arrows and cards step over it.
func _classics_divider() -> Control:
	var p := PanelContainer.new()
	p.name = "ClassicsDivider"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(_card_min_w(), _card_h())
	p.add_theme_stylebox_override("panel", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE, 0.9), MSTheme.RED, 3))
	var lab: Label = MSTheme.make_label(GarageText.t("garage.classics"), "display", MSTheme.px(22), MSTheme.PEARL)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(lab)
	return p


## Whole cards only: the strip shows n cards that share its width, so none is cut mid-word at the arrow button.
func _fit_cards() -> void:
	var sep: float = float(MSTheme.GRID_PX)
	var min_w: float = _card_min_w()
	var w: float = _strip_scroll.size.x
	if w < min_w:
		return
	var n: int = maxi(1, int((w + sep) / (min_w + sep)))
	var cw: float = (w - sep * float(n - 1)) / float(n)
	for id: String in _strip_ids:
		((_cards[id] as Dictionary)["button"] as Button).custom_minimum_size.x = cw
	var divider: Control = _strip_row.get_node_or_null("ClassicsDivider") as Control
	if divider != null:
		divider.custom_minimum_size.x = cw  # card-sized: a narrower divider pushed the last card past the arrow (clipped name)
	_fit_card_names(cw * 0.5 - MSTheme.px(14) - MSTheme.px(6))
	_show_current_card.call_deferred()


## Long model names (Arcturus Mk II, Tidewater Mk I) shrink to the card's text column instead of being cut mid-letter.
func _fit_card_names(avail: float) -> void:
	for id: String in _strip_ids:
		_shrink_to_fit(((_cards[id] as Dictionary)["badge"] as BrandBadge).model_label(), MSTheme.px(24), avail)


## Font size of lab: base, stepped down (to 60 % at most) until its text fits avail px. avail <= 0 (not laid out yet) keeps base.
static func _shrink_to_fit(lab: Label, base: int, avail: float) -> void:
	var font: Font = lab.get_theme_font("font")
	var px: int = base
	while avail > 0.0 and px > int(base * 0.6) and font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > avail:
		px -= 1
	lab.add_theme_font_size_override("font_size", px)


func _card_min_w() -> float:
	return MSTheme.px(CARD_W) * (0.95 if MSTheme.phone else 1.0)  # phone: three wide cards, thumbnails big enough to read (lead 2026-12-08)


## Scrolls the strip so the shown car's card is in view.
func _show_current_card() -> void:
	var id: String = str(_state.get("car_id", ""))
	if _cards.has(id) and _strip_scroll != null:
		_strip_scroll.ensure_control_visible((_cards[id] as Dictionary)["button"] as Control)


func _card_h() -> float:
	return CARD_H_PHONE if MSTheme.phone else float(MSTheme.px(CARD_H))


func _arrow(txt: String, node_name: String, dir: int) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = txt
	b.custom_minimum_size = Vector2(maxf(MSTheme.px(72.0), MSTheme.button_h()), _card_h())
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: car_step_pressed.emit(dir))
	return b


## Collection card: name and class top-left, the car's thumbnail render on the right, price / OWNED / SELECTED / LOCKED
## at the bottom; the current car gets a red frame with a soft red glow.
func _strip_card(id: String) -> void:
	var spec: CarSpec = _spec_of(id)
	var b := Button.new()
	b.name = "Card_" + id
	b.custom_minimum_size = Vector2(_card_min_w(), _card_h())
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var thumb_path: String = THUMB_DIR + id + ".png"
	if ResourceLoader.exists(thumb_path):
		var tr := TextureRect.new()
		tr.name = "Thumb"
		tr.texture = load(thumb_path) as Texture2D
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.anchor_left = 0.42  # thumbnail on the right 58 %, text column on the left half: the picture never covers the class text
		tr.anchor_top = 0.0
		tr.anchor_right = 1.0
		tr.anchor_bottom = 1.0
		tr.offset_right = -MSTheme.GRID_PX
		tr.offset_top = MSTheme.GRID_PX
		tr.offset_bottom = -MSTheme.GRID_PX
		b.add_child(tr)
	var inner := VBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 0)
	inner.anchor_right = 0.5
	inner.offset_left = MSTheme.px(14)
	inner.offset_right = 0.0
	inner.offset_top = MSTheme.px(10)
	inner.offset_bottom = -MSTheme.px(10)
	var badge := BrandBadge.new(MSTheme.px(24), MSTheme.px(11), MSTheme.px(16))
	badge.set_car(id)
	inner.add_child(badge)
	var cls: Label = MSTheme.make_label(_class_text(id, CarCatalog.class_id(id)), "tracked", MSTheme.px(12), MSTheme.STEEL)
	cls.clip_text = true
	cls.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cls.visible = not MSTheme.phone  # the phone card has no row to spare: the class is in the header
	inner.add_child(cls)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(fill)
	var st_row := HBoxContainer.new()  # a tick before the state when the car is the player's (owned or selected), as in the concept
	st_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	var tick: Control = ICON.new("check", float(MSTheme.px(15)), MSTheme.GO)
	tick.visible = false
	st_row.add_child(tick)
	var st := MSTheme.make_label("", "bold", MSTheme.px(17), MSTheme.PEARL)
	st_row.add_child(st)
	inner.add_child(st_row)
	b.add_child(inner)
	b.pressed.connect(_jump_to.bind(id))
	_strip_row.add_child(b)
	_strip_ids.append(id)
	_cards[id] = {"button": b, "state": st, "tick": tick, "badge": badge}


func _build_panel(ins: Vector4) -> void:
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.add_theme_stylebox_override("panel", MSTheme.box(MSTheme.tint(MSTheme.GRAPHITE_2, 0.94), MSTheme.BORDER))
	var top: float = _content_y(ins)
	if MSTheme.phone:
		top = _top_y(ins)  # the phone panel takes the full height: 124 px swatches, tabs and RACE need it
	_place(panel, 1.0, 0.0, 1.0, 0.0, -(ins.z + MARGIN_PX + MSTheme.px(panel_w())), top, -(ins.z + MARGIN_PX), top)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # wider content (Turkish tabs) grows inward, never off the right edge
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	panel.add_child(col)

	var wallet := HBoxContainer.new()
	wallet.name = "Wallet"
	wallet.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	wallet.add_child(ICON.new("wallet", float(MSTheme.px(26)), MSTheme.TITANIUM))
	var wl: Label = _keyed_label("garage.wallet", "tracked", MSTheme.px(16), MSTheme.TITANIUM)
	wl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wl.visible = false  # phone: REP 100000 and $900 000 beside the caption pushed the panel 140 px past its width; desktop: the icon, REP and CASH say it, the caption only crowded the icon
	wallet.add_child(wl)
	wallet.add_child(_spacer())
	var money := HBoxContainer.new()
	money.name = "Money"
	money.add_theme_constant_override("separation", MSTheme.GRID_PX * 3)
	money.alignment = BoxContainer.ALIGNMENT_END
	var rep_box := VBoxContainer.new()
	rep_box.name = "Rep"
	rep_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rep_cap: Label = _keyed_label("garage.rep", "tracked", MSTheme.px(16), MSTheme.STEEL)
	rep_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rep_box.add_child(rep_cap)
	_rep_value = MSTheme.make_label("0", "digits", MSTheme.px(30.0 if MSTheme.phone else 36.0), MSTheme.PEARL)
	_rep_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rep_box.add_child(_rep_value)
	money.add_child(rep_box)
	var divider := ColorRect.new()  # REP and CASH read as one long number ("100 000 $900 000") without a break
	divider.name = "MoneyDivider"
	divider.color = MSTheme.tint(MSTheme.TITANIUM, 0.25)
	divider.custom_minimum_size = Vector2(1.0, MSTheme.px(40))
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money.add_child(divider)

	var cash := VBoxContainer.new()
	cash.name = "Cash"
	cash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cash_caption = _keyed_label("garage.cash", "tracked", MSTheme.px(16), MSTheme.STEEL)
	_cash_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash.add_child(_cash_caption)
	_cash_value = MSTheme.make_label("0", "digits", MSTheme.px(30.0 if MSTheme.phone else 36.0), MSTheme.GOLD)
	_cash_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash.add_child(_cash_value)
	money.add_child(cash)
	wallet.add_child(money)
	if MSTheme.phone:
		col.add_child(wallet)
		var rule := ColorRect.new()
		rule.color = MSTheme.tint(MSTheme.TITANIUM, 0.12)
		rule.custom_minimum_size = Vector2(0.0, 1.0)
		col.add_child(rule)
	else:  # desktop: the wallet sits in the top bar above the slimmer panel, like a configurator's account corner
		# On a dark plate: over the bare city photo the digits ran into the Galata tower and the minarets.
		var plate: PanelContainer = _plate(wallet, "WalletPlate")
		var sb: StyleBoxFlat = plate.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		sb.content_margin_left = MSTheme.px(16)
		sb.content_margin_right = MSTheme.px(16)
		sb.content_margin_top = MSTheme.px(6)
		sb.content_margin_bottom = MSTheme.px(6)
		plate.add_theme_stylebox_override("panel", sb)
		var top_bar: HBoxContainer = find_child("TopBar", false, false) as HBoxContainer
		top_bar.add_child(plate)
		top_bar.add_child(_settings_button())
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 4)
	col.add_child(tabs)
	for p: String in PAGES:
		var b: Button = _tab_button(PAGE_KEYS[p])
		if MSTheme.phone:  # the 380 px desktop panel fits three labels, not labels and icons
			b.icon = _icon_tex(PAGE_ICONS[p], MSTheme.px(22))
		b.pressed.connect(_show_page.bind(p))
		tabs.add_child(b)
		_tabs[p] = b

	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if MSTheme.phone:  # fixed-height page area: four 124 px upgrade rows fit it exactly, nothing pushes RACE off the screen
		var sc := ScrollContainer.new()
		sc.name = "PageScroll"
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(0.0, PAGE_H_PHONE)
		sc.add_child(pages)
		col.add_child(sc)
		ScrollFade.attach(sc, MSTheme.GRAPHITE_2)
	else:
		col.add_child(pages)
	_pages["paint"] = _build_paint_page()
	_pages["rims"] = _build_rims_page()
	_pages["upgrades"] = _build_upgrades_page()
	for p: String in PAGES:
		pages.add_child(_pages[p])
	_show_page("paint")

	_msg = MSTheme.make_label("", "tracked", MSTheme.px(20), MSTheme.TITANIUM)
	_msg.custom_minimum_size = Vector2(0.0, 0.0 if MSTheme.phone else MSTheme.px(30.0))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if MSTheme.phone:  # the panel has no row to spare: messages show under the car action in the left column
		_msg.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
		(find_child("CarHead", false, false) as VBoxContainer).add_child(_msg)
	else:
		col.add_child(_msg)

	_race_btn = _button("garage.race", Vector2(MSTheme.px(panel_w()), maxf(MSTheme.px(84.0), MSTheme.button_h())), "", "  »")
	_race_btn.name = "Race"
	_race_btn.theme_type_variation = &"PrimaryButton"  ## the one primary action on the screen
	_race_btn.icon = _icon_tex("flag", MSTheme.px(40))
	_race_btn.add_theme_font_override("font", MSTheme.font("slant"))
	_race_btn.add_theme_font_size_override("font_size", MSTheme.px(40))
	_race_btn.add_theme_constant_override("h_separation", MSTheme.px(16))
	for fc: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_race_btn.add_theme_color_override(fc, MSTheme.PEARL)
	for st: String in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = (MSTheme.build().get_stylebox(st, &"PrimaryButton") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.skew = Vector2(0.22, 0.0)  # racing lean, like the brand blade
		_race_btn.add_theme_stylebox_override(st, sb)
	_race_btn.pressed.connect(func() -> void: race_pressed.emit())
	col.add_child(_race_btn)


## Segmented tab: graphite cell, the active one filled racing red (owner reference board), icon + label.
func _tab_button(key: String) -> Button:
	var b: Button = _button(key, Vector2(0.0, maxf(MSTheme.px(56.0), MSTheme.button_h())))
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var off: StyleBoxFlat = MSTheme.box(MSTheme.GRAPHITE_3, MSTheme.tint(MSTheme.TITANIUM, 0.12), 1)
	off.content_margin_left = MSTheme.px(10)
	off.content_margin_right = MSTheme.px(10)
	var hov: StyleBoxFlat = off.duplicate() as StyleBoxFlat
	hov.bg_color = MSTheme.tint(MSTheme.PEARL, 0.08)
	var on: StyleBoxFlat = MSTheme.box(MSTheme.RED, MSTheme.RED, 0)
	on.content_margin_left = off.content_margin_left
	on.content_margin_right = off.content_margin_right
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(MSTheme.FOCUS_PX)
	ring.border_color = MSTheme.PEARL
	b.add_theme_stylebox_override("normal", off)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_stylebox_override("focus", ring)
	b.add_theme_font_override("font", MSTheme.font("bold"))
	b.add_theme_font_size_override("font_size", MSTheme.px(17 if MSTheme.phone else 15))  # three labels in the 340 px desktop panel
	b.add_theme_constant_override("h_separation", MSTheme.px(8))
	return b


## Texture for Button.icon: the checkered flag from ui_icon.gd, or a line icon rasterised here.
func _icon_tex(kind: String, px: int) -> Texture2D:
	if kind == "flag":
		return ICON.texture("flag", px, MSTheme.PEARL)
	return _line_icon_texture(kind, px)


## Rasterises a simple line icon (same shapes as ui_icon.gd) into an Image, pearl on transparent.
static func _line_icon_texture(kind: String, px: int) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color(0.957, 0.957, 0.957)
	var w: int = maxi(2, px / 12)
	var pts: Array = []
	match kind:
		"back":
			pts = [[Vector2(0.62, 0.15), Vector2(0.28, 0.5), Vector2(0.62, 0.85)]]
		"upgrade":
			pts = [[Vector2(0.15, 0.55), Vector2(0.5, 0.25), Vector2(0.85, 0.55)], [Vector2(0.15, 0.85), Vector2(0.5, 0.55), Vector2(0.85, 0.85)]]
		"brush":
			pts = [[Vector2(0.88, 0.1), Vector2(0.45, 0.55)], [Vector2(0.42, 0.55), Vector2(0.2, 0.9)], [Vector2(0.3, 0.6), Vector2(0.14, 0.88)]]
		"engine":  # a lightning bolt: power
			pts = [[Vector2(0.6, 0.08), Vector2(0.28, 0.55), Vector2(0.52, 0.55), Vector2(0.4, 0.92), Vector2(0.74, 0.42), Vector2(0.5, 0.42), Vector2(0.6, 0.08)]]
		"tires":  # tyre and hub
			for r: float in [0.42, 0.2]:
				var ring2: Array = []
				for i in 33:
					var a2: float = TAU * float(i) / 32.0
					ring2.append(Vector2(0.5, 0.5) + Vector2(cos(a2), sin(a2)) * r)
				pts.append(ring2)
		"nitro":  # the bottle
			pts = [[Vector2(0.32, 0.92), Vector2(0.32, 0.38), Vector2(0.42, 0.28), Vector2(0.42, 0.12), Vector2(0.58, 0.12), Vector2(0.58, 0.28), Vector2(0.68, 0.38), Vector2(0.68, 0.92), Vector2(0.32, 0.92)], [Vector2(0.32, 0.55), Vector2(0.68, 0.55)]]
		"weight":  # a feather-light arrow down onto a bar: less mass
			pts = [[Vector2(0.5, 0.1), Vector2(0.5, 0.68)], [Vector2(0.28, 0.46), Vector2(0.5, 0.68), Vector2(0.72, 0.46)], [Vector2(0.14, 0.88), Vector2(0.86, 0.88)]]
		"rim":
			var ring: Array = []
			for i in 33:
				var a: float = TAU * float(i) / 32.0
				ring.append(Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.42)
			pts.append(ring)
			for i in 5:
				var a: float = -PI * 0.5 + TAU * float(i) / 5.0
				pts.append([Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.12, Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.4])
	for line in pts:
		for k in (line as Array).size() - 1:
			var a: Vector2 = (line[k] as Vector2) * float(px)
			var b2: Vector2 = (line[k + 1] as Vector2) * float(px)
			var steps: int = int(a.distance_to(b2)) + 1
			for t in steps + 1:
				var p: Vector2 = a.lerp(b2, float(t) / float(steps))
				for oy in range(-w / 2, w / 2 + 1):
					for ox in range(-w / 2, w / 2 + 1):
						var q := Vector2i(int(p.x) + ox, int(p.y) + oy)
						if q.x >= 0 and q.y >= 0 and q.x < px and q.y < px:
							img.set_pixel(q.x, q.y, col)
	return ImageTexture.create_from_image(img)


## The free swatches, then the colours of the paint packs the player bought (IAPService).
func _paints() -> Array[Color]:
	var out: Array[Color] = PAINTS.duplicate()
	out.append_array(IAPService.extra_paints())
	return out


func _build_paint_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", MSTheme.GRID_PX * (1 if MSTheme.phone else 2))  # phone: 3 swatch rows and two strips fill PAGE_H_PHONE exactly (16 px gaps overflowed it: scroll bar, cut value strip)
	var cap: Label = _keyed_label("garage.color_pick", "tracked", MSTheme.px(15), MSTheme.TITANIUM)
	cap.visible = not MSTheme.phone  # captions go on the phone: the swatches and strips are self-evident and the panel is short
	page.add_child(cap)
	var grid := GridContainer.new()
	grid.columns = 4 if MSTheme.phone else SWATCH_COLS_DESKTOP
	grid.add_theme_constant_override("h_separation", MSTheme.GRID_PX)
	grid.add_theme_constant_override("v_separation", MSTheme.GRID_PX)
	for c: Color in _paints():
		var b: Button = _swatch(c)
		grid.add_child(b)
		_swatch_buttons.append(b)
	page.add_child(grid)
	_hue_strip = GradientStrip.new()
	_hue_strip.mode = "hue"
	_hue_strip.changed.connect(_on_hue_changed)
	_hue_strip.released.connect(_on_strip_released)
	_strip_row_with_caption(page, "garage.hue_only", _hue_strip)
	_value_strip = GradientStrip.new()
	_value_strip.mode = "value"
	_value_strip.changed.connect(_on_value_changed)
	_value_strip.released.connect(_on_strip_released)
	_strip_row_with_caption(page, "garage.value_only", _value_strip)
	return page


## Caption and gradient strip: stacked on desktop, side by side on the phone (the fixed page height has no row for a
## caption, and the reviewers missed the HUE and BRIGHTNESS words when they were dropped).
func _strip_row_with_caption(page: Container, key: String, strip: Control) -> void:
	var cap: Label = _keyed_label(key, "tracked", MSTheme.px(15), MSTheme.TITANIUM)
	if not MSTheme.phone:
		page.add_child(cap)
		page.add_child(strip)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	cap.custom_minimum_size = Vector2(MSTheme.px(140.0), 0.0)  # BRIGHTNESS / PARLAKLIK whole at the 30 px floor
	cap.clip_text = true
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cap)
	row.add_child(strip)
	page.add_child(row)


func _build_rims_page() -> Control:
	var page := GridContainer.new()
	page.columns = 2
	page.add_theme_constant_override("h_separation", MSTheme.GRID_PX if MSTheme.phone else MSTheme.GRID_PX * 2)
	page.add_theme_constant_override("v_separation", MSTheme.GRID_PX * 2)
	for i: int in RIM_KEYS.size():
		var b: Button = _button(RIM_KEYS[i], Vector2(0.0 if MSTheme.phone else MSTheme.px(220.0), maxf(_touch_h() * 0.75, MSTheme.button_h())))
		b.icon = _disc(int(MSTheme.ICON_PX * (1.0 if MSTheme.phone else 1.6)), RIM_COLOURS[i])
		if MSTheme.phone:  # two columns inside the narrow phone panel
			b.add_theme_constant_override("h_separation", 6)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.expand_icon = false
		var col: Color = RIM_COLOURS[i]
		b.pressed.connect(func() -> void: rim_pressed.emit(col))
		page.add_child(b)
		_rim_buttons.append(b)
	return page


func _build_upgrades_page() -> Control:
	var page := GridContainer.new()  # lead brief 2026-12-08: four cards with icons and big level bars, not text rows
	page.columns = 2
	page.add_theme_constant_override("h_separation", MSTheme.GRID_PX)
	page.add_theme_constant_override("v_separation", MSTheme.GRID_PX)
	for part: String in PARTS:
		page.add_child(_upgrade_card(part))
	return page


## One part per card, the whole card is BUY (a touch target far above 44 pt): icon, name and cost, a big five-segment
## level bar with "2/5", and the BUY / MAX call to action in the corner. The guided part's card lights as the primary.
func _upgrade_card(part: String) -> Button:
	var card := Button.new()
	card.name = "Upgrade_" + part
	card.focus_mode = Control.FOCUS_ALL
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0.0, maxf(_touch_h(), (PAGE_H_PHONE - MSTheme.GRID_PX) * 0.5 if MSTheme.phone else float(MSTheme.px(150))))
	MSTheme.press_feedback(card)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, MSTheme.px(10))
	card.add_child(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", MSTheme.px(6))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", MSTheme.px(8))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var icon := TextureRect.new()
	var icon_px: int = MSTheme.px(30)
	icon.texture = _line_icon_texture(part, icon_px * 2)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_px, icon_px)
	icon.modulate = MSTheme.RED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(icon)
	var name_col := VBoxContainer.new()
	name_col.add_theme_constant_override("separation", 0)
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(name_col)
	name_col.add_child(_keyed_label(PART_KEYS[part], "bold", MSTheme.px(20), MSTheme.PEARL))
	var price := MSTheme.make_label("", "digits", MSTheme.px(20), MSTheme.GOLD)
	name_col.add_child(price)
	var delta := MSTheme.make_label("", "digits", MSTheme.px(16), MSTheme.GO)
	delta.visible = not MSTheme.phone  # the phone card has no line to spare: the gain shows on the stat bars
	name_col.add_child(delta)
	var badge := PanelContainer.new()  # first-upgrade tutorial: a pearl tag on the lit card itself, not a line across the screen
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_sb: StyleBoxFlat = MSTheme.card(MSTheme.PEARL, Color(0, 0, 0, 0), 0)
	badge_sb.content_margin_left = MSTheme.px(4)
	badge_sb.content_margin_right = MSTheme.px(4)
	badge_sb.content_margin_top = MSTheme.px(2)
	badge_sb.content_margin_bottom = MSTheme.px(2)
	badge.add_theme_stylebox_override("panel", badge_sb)
	var badge_l: Label = _keyed_label("garage.guided_badge", "bold", MSTheme.px(15), MSTheme.RED)
	badge_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_l.clip_text = true  # a ribbon across the card: the label never widens the card past the panel; the type shrinks to fit
	badge_l.resized.connect(func() -> void: _shrink_to_fit(badge_l, MSTheme.px(15), badge_l.size.x))
	badge.add_child(badge_l)
	badge.visible = false
	col.add_child(badge)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(fill)
	var lvl_row := HBoxContainer.new()
	lvl_row.add_theme_constant_override("separation", MSTheme.px(8))
	lvl_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lvl_row)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", maxi(3, MSTheme.px(4)))
	pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pip_list: Array = []
	for i: int in GameState.MAX_UPGRADE_LEVEL:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(0.0, float(MSTheme.px(18)))  # thick segments: 12 px read as hollow squares on the phone
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
		pip_list.append(pip)
	lvl_row.add_child(pips)
	var lvl_label := MSTheme.make_label("", "digits", MSTheme.px(24), MSTheme.PEARL)
	lvl_row.add_child(lvl_label)
	var cta := MSTheme.make_label("", "bold", MSTheme.px(18), MSTheme.RED)
	cta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(cta)
	card.pressed.connect(_on_buy_pressed.bind(part))
	card.mouse_entered.connect(func() -> void: preview_requested.emit(part))
	card.button_down.connect(func() -> void: preview_requested.emit(part))
	card.mouse_exited.connect(func() -> void: preview_requested.emit(""))  ## the gain leaves with the pointer
	_rows[part] = {"pips": pip_list, "price": price, "buy": card, "delta": delta, "level": lvl_label, "cta": cta, "icon": icon, "badge": badge, "badge_label": badge_l}
	return card


## Purchase confirmation: a modal over the layer. CANCEL has focus when it opens; Tab and the arrows stay inside it.
func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.name = "Confirm"
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm.visible = false
	add_child(_confirm)
	var shade := ColorRect.new()
	shade.color = MSTheme.tint(MSTheme.GRAPHITE, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm.add_child(shade)
	var card := PanelContainer.new()
	card.name = "ConfirmCard"
	card.add_theme_stylebox_override("panel", MSTheme.box(MSTheme.GRAPHITE_2, MSTheme.tint(MSTheme.TITANIUM, 0.3), 1))
	card.custom_minimum_size = Vector2(MSTheme.px(600.0), 0.0)
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_confirm.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	card.add_child(col)
	var accent := ColorRect.new()  # racing-red rule: the modal reads as a purchase moment, not a plain panel
	accent.color = MSTheme.RED
	accent.custom_minimum_size = Vector2(0.0, 2.0)
	col.add_child(accent)
	col.add_child(_keyed_label("garage.confirm_title", "tracked", MSTheme.px(18), MSTheme.STEEL))
	_confirm_item = MSTheme.make_label("", "display", MSTheme.px(44), MSTheme.PEARL)
	col.add_child(_confirm_item)
	_confirm_brand = BrandBadge.new(MSTheme.px(44), MSTheme.px(16), MSTheme.px(26), false, "display")
	_confirm_brand.visible = false
	col.add_child(_confirm_brand)
	var price_row := HBoxContainer.new()
	price_row.add_child(_keyed_label("garage.price", "tracked", MSTheme.px(18), MSTheme.STEEL))
	price_row.add_child(_spacer())
	_confirm_price = MSTheme.make_label("", "digits", MSTheme.px(32), MSTheme.GOLD)
	price_row.add_child(_confirm_price)
	col.add_child(price_row)
	var balance_row := HBoxContainer.new()
	balance_row.add_child(_keyed_label("garage.confirm_balance", "tracked", MSTheme.px(18), MSTheme.STEEL))
	balance_row.add_child(_spacer())
	_confirm_balance = MSTheme.make_label("", "digits", MSTheme.px(32), MSTheme.PEARL)
	balance_row.add_child(_confirm_balance)
	col.add_child(balance_row)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	col.add_child(buttons)
	_confirm_cancel = _button("garage.confirm_cancel", Vector2(MSTheme.px(220.0), _touch_h()))
	_confirm_cancel.name = "ConfirmCancel"
	_confirm_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_cancel.pressed.connect(_close_confirm)
	buttons.add_child(_confirm_cancel)
	_confirm_ok = _button("garage.confirm_ok", Vector2(MSTheme.px(260.0), _touch_h()))
	_confirm_ok.name = "ConfirmOk"
	_confirm_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_ok.theme_type_variation = &"PrimaryButton"
	_confirm_ok.pressed.connect(_on_confirm_ok)
	buttons.add_child(_confirm_ok)
	# keep focus inside the modal: each button's neighbours are the other button
	for b: Button in [_confirm_cancel, _confirm_ok]:
		var other: Button = _confirm_ok if b == _confirm_cancel else _confirm_cancel
		b.focus_next = b.get_path_to(other)
		b.focus_previous = b.get_path_to(other)
		b.focus_neighbor_left = b.get_path_to(other)
		b.focus_neighbor_right = b.get_path_to(other)


# --- purchase confirmation -----------------------------------------------------

## Car or upgrade waiting for CONFIRM. Nothing is spent here.
func _open_confirm(kind: String, part: String) -> void:
	var item: String = str(_state.get("name", ""))
	var cost: int = int(_state.get("price", 0))
	if kind == "upgrade":
		var lvl: int = int((_state.get("levels", {}) as Dictionary).get(part, 0)) + 1
		item = "%s  %s" % [I18n.t(PART_KEYS[part]), I18n.t("garage.confirm_level") % lvl]
		cost = int((_state.get("costs", {}) as Dictionary).get(part, 0))
	var cash: int = int(_state.get("cash", GameState.get_cash()))
	_pending = {"kind": kind, "part": part, "item": item, "cost": cost, "balance": cash - cost}
	_confirm_item.text = item
	var is_car: bool = kind != "upgrade" and CarBrands.brand_id(str(_state.get("car_id", ""))) != ""
	_confirm_item.visible = not is_car
	_confirm_brand.visible = is_car
	if is_car:
		_confirm_brand.set_car(str(_state.get("car_id", "")))
	_confirm_price.text = RaceHUD.money(cost)
	_confirm_balance.text = RaceHUD.money(cash - cost)
	_return_focus = get_viewport().gui_get_focus_owner()
	_confirm.visible = true
	_confirm_cancel.grab_focus()


func _close_confirm() -> void:
	_confirm.visible = false
	_pending = {}
	if _return_focus != null and is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	_return_focus = null


func _on_confirm_ok() -> void:
	var p: Dictionary = _pending.duplicate()
	_close_confirm()
	if str(p.get("kind", "")) == "car":
		car_action_pressed.emit()
	elif str(p.get("kind", "")) == "upgrade":
		upgrade_pressed.emit(str(p["part"]))


## Escape and controller back cancel an open confirmation.
func _unhandled_input(event: InputEvent) -> void:
	if confirm_open() and event.is_action_pressed("ui_cancel"):
		_close_confirm()
		get_viewport().set_input_as_handled()


func confirm_open() -> bool:
	return _confirm != null and _confirm.visible


## {kind, part, item, cost, balance} of the open confirmation; empty when none is open.
func confirm_info() -> Dictionary:
	return _pending.duplicate()


## Buying a car: asks first when it is unowned and affordable, otherwise the garage decides (and shows the message).
func _on_car_action() -> void:
	if not bool(_state.get("owned", true)) and str(_state.get("block", "")) == "":
		_open_confirm("car", "")
	else:
		car_action_pressed.emit()


## An upgrade BUY: asks first when the cash covers it; otherwise the garage shows the short-cash message and shakes.
func _on_buy_pressed(part: String) -> void:
	var afford: bool = bool((_state.get("can_afford", {}) as Dictionary).get(part, false))
	if afford:
		_open_confirm("upgrade", part)
	else:
		upgrade_pressed.emit(part)


## Jumps to a card's car by repeating the existing one-step signal in the shorter direction.
func _jump_to(id: String) -> void:
	var ids: Array[String] = CarCatalog.garage_ids()
	var cur: int = ids.find(str(_state.get("car_id", "")))
	var tgt: int = ids.find(id)
	if cur < 0 or tgt < 0 or cur == tgt:
		return
	var n: int = ids.size()
	var fwd: int = posmod(tgt - cur, n)
	var dir: int = 1 if fwd <= n - fwd else -1
	var steps: int = fwd if dir == 1 else n - fwd
	for i: int in steps:
		car_step_pressed.emit(dir)


# --- public API used by garage.gd -------------------------------------------

## Shows the car's data. state keys: name, cash, stats (dict), levels (dict part -> int),
## costs (dict part -> next cost, -1 at max), paint (Color), rim (Color), can_afford (dict part -> bool), car_id,
## class, owned, selected, price, block, rep_needed, car_count, preview (dict stat -> 0..1), and rep when given.
func refresh(state: Dictionary) -> void:
	_state = state.duplicate()
	_brand.set_car(str(state.get("car_id", "")))
	_brand_tag.text = str(state.get("brand_tag", ""))
	_brand_tag.visible = _brand_tag.text != "" and not MSTheme.phone  # the phone stat block has no row to spare
	_refresh_car(state)
	_cash_value.text = RaceHUD.money(int(state.get("cash", 0)))
	_rep_value.text = RaceHUD.group_int(int(state.get("rep", GameState.get_rep())))
	_refresh_stats(state)
	_refresh_parts(state)
	_refresh_strip(state)
	var paint: Color = state.get("paint", Color.WHITE)
	_sync_strips(paint)
	_sync_swatches(paint)
	var rim: Color = state.get("rim", Color.WHITE)
	for i: int in _rim_buttons.size():
		_rim_buttons[i].disabled = false
		_rim_buttons[i].modulate = Color.WHITE if RIM_COLOURS[i].is_equal_approx(rim) else Color(1, 1, 1, 0.6)


## Message line under the tabs. error true draws it in danger red.
func show_message(key: String, error: bool = false, hold_s: float = MSG_HOLD_S) -> void:
	_msg_key = key
	_msg_error = error
	_msg.text = GarageText.t(key) if not key.is_empty() else ""
	_msg.add_theme_color_override("font_color", MSTheme.DANGER if error else MSTheme.TITANIUM)
	_msg.modulate = Color.WHITE
	if _msg_tw != null:
		_msg_tw.kill()
	_msg_tw = create_tween()
	_msg_tw.tween_interval(hold_s)
	_msg_tw.tween_property(_msg, "modulate:a", 0.0, MSG_FADE_S)


## Gentle wiggle of a part's BUY button (not enough cash).
func shake_buy(part: String) -> void:
	if not _rows.has(part):
		return
	var buy: Button = (_rows[part] as Dictionary)["buy"]
	buy.pivot_offset = buy.size * 0.5
	if _shake_tw != null:
		_shake_tw.kill()
	_shake_tw = create_tween()
	_shake_tw.tween_property(buy, "rotation", SHAKE_RAD, SHAKE_S * 0.2)
	_shake_tw.tween_property(buy, "rotation", -SHAKE_RAD, SHAKE_S * 0.3)
	_shake_tw.tween_property(buy, "rotation", SHAKE_RAD * 0.5, SHAKE_S * 0.25)
	_shake_tw.tween_property(buy, "rotation", 0.0, SHAKE_S * 0.25)


## Selection entrance (garage.show_car): the maker block fades in, the class letter pops and the four stat bars
## sweep up to their values one after the other. OFF reduced motion shows the final state at once.
func play_select_entrance() -> void:
	if _brand == null or not is_inside_tree():
		return
	if _select_tw != null and _select_tw.is_valid():
		_select_tw.kill()
	if Settings.reduced_motion == "off":
		_brand.modulate.a = 1.0
		_class_badge.scale = Vector2.ONE
		return
	_brand.modulate.a = 0.0
	_class_badge.pivot_offset = _class_badge.size * 0.5
	_class_badge.scale = Vector2(1.35, 1.35)
	var targets: Dictionary = {}
	for s: String in STATS:
		targets[s] = (_bars[s] as ProgressBar).value
		(_bars[s] as ProgressBar).value = 0.0
	_select_tw = create_tween().set_parallel(true)
	_select_tw.tween_property(_brand, "modulate:a", 1.0, SELECT_FADE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_select_tw.tween_property(_class_badge, "scale", Vector2.ONE, SELECT_POP_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var i: int = 0
	for s: String in STATS:
		_select_tw.tween_property(_bars[s] as ProgressBar, "value", float(targets[s]), SELECT_BAR_S) \
			.set_delay(SELECT_BAR_STAGGER * float(i)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		i += 1


func set_active_page(page: String) -> void:
	_show_page(page)


func get_page_visible(page: String) -> bool:
	return _pages.has(page) and (_pages[page] as Control).visible


## Rebuilds every visible string in the current language.
func apply_language() -> void:
	for pair: Variant in _keyed:
		var node: Node = pair[0]
		var key: String = pair[1]
		var prefix: String = str(pair[2])
		if node is Label:
			(node as Label).text = I18n.t(key)
		elif node is Button:
			(node as Button).text = prefix + I18n.t(key) + (str(pair[3]) if (pair as Array).size() > 3 else "")
	if not _state.is_empty():
		refresh(_state)
	if not _msg_key.is_empty():
		_msg.text = GarageText.t(_msg_key)


func get_race_button() -> Button:
	return _race_btn


func get_back_button() -> Button:
	return _back_btn


func get_view_button(view: String) -> Button:
	return _views.get(view) as Button


func get_buy_button(part: String) -> Button:
	return (_rows[part] as Dictionary)["buy"] as Button


func get_tab_button(page: String) -> Button:
	return _tabs.get(page) as Button


func get_swatch_buttons() -> Array[Button]:
	return _swatch_buttons


func get_rim_buttons() -> Array[Button]:
	return _rim_buttons


## Car ids on the collection strip, in catalog order.
func get_strip_ids() -> Array[String]:
	return _strip_ids.duplicate()


func get_strip_button(id: String) -> Button:
	return (_cards[id] as Dictionary)["button"] as Button if _cards.has(id) else null


func get_message() -> String:
	return _msg.text


# --- internals --------------------------------------------------------------

func _refresh_car(state: Dictionary) -> void:
	var id: String = str(state.get("car_id", ""))
	_car_class.text = _class_text(id, str(state.get("class", "street")))
	_spec_line.text = str(state.get("spec_line", "")).replace("  ·  ", " · ")  # tight dots: the wide ones wrapped "· V8" onto a line of its own
	_shrink_to_fit(_spec_line, MSTheme.px(16), MSTheme.px(left_w()) - 2.0)  # and one line on the narrow column too
	_tagline.text = str(state.get("tagline", ""))
	_tagline.visible = false  # the maker tagline under the model replaces this line (the car.<id>.tag text stays in I18n)
	_spec_line.visible = not MSTheme.phone
	_hint.visible = _spec_line.text == "" and not MSTheme.phone  # the spec line takes the hint's row: the stat block must stay clear of the car strip
	_class_badge.text = str(CLASS_LETTER.get(str(state.get("class", "street")), "S"))
	var status: Array = _status(id, false)
	var ink: Color = status[1] as Color
	_chip.text = str(status[0])
	_chip.add_theme_color_override("font_color", ink)
	_chip_box.add_theme_stylebox_override("panel", MSTheme.box(MSTheme.GRAPHITE_2, ink, 1))
	var many: bool = int(state.get("car_count", 1)) > 1
	_car_prev.disabled = not many
	_car_next.disabled = not many
	if bool(state.get("selected", true)):
		_car_action.text = GarageText.t("garage.car_selected")
		_car_action.disabled = true
	elif bool(state.get("owned", true)):
		_car_action.text = GarageText.t("garage.car_select")
		_car_action.disabled = false
	elif str(state.get("block", "")) == "rep" or IAPService.is_reserved(id):
		_car_action.text = GarageText.t("garage.car_rep") % int(state.get("rep_needed", 0))
		_car_action.disabled = true
	else:
		_car_action.text = GarageText.t("garage.car_buy") % RaceHUD.money(int(state.get("price", 0)))
		_car_action.disabled = false  ## short cash: pressing it shows the message
	# A disabled action (already selected, locked by rep) only repeats the status chip: hide it instead of a grey slab.
	_car_action.visible = not _car_action.disabled


## Stat bars and the numbers beside them. The bar is the 0..1 value; the number is the real unit (see GarageStats).
func _refresh_stats(state: Dictionary) -> void:
	var stats: Dictionary = state.get("stats", {})
	var preview: Dictionary = state.get("preview", {})
	var preview_raw: Dictionary = state.get("preview_values", {})
	var raw: Dictionary = _raw_values(state)
	for s: String in STATS:
		var now: float = float(stats.get(s, 0.0))
		(_bars[s] as ProgressBar).value = now
		var ghost: ProgressBar = _ghosts[s]
		var gained: bool = preview.has(s)
		ghost.value = float(preview.get(s, now))
		ghost.add_theme_stylebox_override("fill", _gain_fill(gained))
		(_stat_values[s] as Label).text = _fmt(s, float(raw.get(s, 0.0)))
		var d: Label = _stat_deltas[s]
		# the number's own gain (a bar is no longer value / full): nothing when the number does not move
		var gain: float = float(preview_raw.get(s, 0.0)) - float(raw.get(s, 0.0))
		d.text = ("+" + _fmt(s, gain)) if gained and preview_raw.has(s) and gain > 0.0001 else ""


func _refresh_parts(state: Dictionary) -> void:
	var levels: Dictionary = state.get("levels", {})
	var costs: Dictionary = state.get("costs", {})
	var afford: Dictionary = state.get("can_afford", {})
	var guided: String = guided_part()
	for part: String in PARTS:
		var row: Dictionary = _rows[part]
		var lit: bool = part == guided
		(row["buy"] as Button).theme_type_variation = &"PrimaryButton" if lit else &""
		# Phone: every card keeps the ribbon's height (only the lit one shows it), so the 2x2 grid's levels and BUY line up.
		# Desktop: the 150 px card has the gain line; the panel names the step below the cards.
		(row["badge"] as Control).visible = MSTheme.phone
		(row["badge"] as CanvasItem).modulate.a = 1.0 if lit else 0.0
		var badge_l: Label = row["badge_label"]
		_shrink_to_fit(badge_l, MSTheme.px(15), badge_l.size.x)  # the language may have changed the text
		(row["icon"] as CanvasItem).modulate = MSTheme.PEARL if lit else MSTheme.RED  # a red icon vanished on the red card
		var lvl: int = int(levels.get(part, 0))
		var pips: Array = row["pips"]
		for i: int in pips.size():
			(pips[i] as Panel).add_theme_stylebox_override("panel", _pip_on(lit) if i < lvl else _pip_off(lit))
		(row["level"] as Label).text = "%d/%d" % [lvl, pips.size()]
		var price: Label = row["price"]
		var buy: Button = row["buy"]
		var delta: Label = row["delta"]
		var cost: int = int(costs.get(part, -1))
		if cost < 0:
			price.text = I18n.t("garage.max")
			buy.disabled = true
			(row["cta"] as Label).text = I18n.t("garage.max")
			delta.text = ""
		else:
			price.text = RaceHUD.money(cost)
			buy.disabled = false
			(row["cta"] as Label).text = I18n.t("garage.buy") + "  ›"
			(row["cta"] as Label).add_theme_color_override("font_color", MSTheme.PEARL if part == guided else MSTheme.RED)
			price.add_theme_color_override("font_color", MSTheme.GOLD if bool(afford.get(part, true)) else MSTheme.DANGER)
			delta.text = _part_delta(part, state)


## First-ten-minutes guided upgrade (ROADMAP step 7): until any car owns an upgrade, the cheapest part the player can
## afford; its BUY is lit as the primary button. "" once the first upgrade is bought or none is affordable. No saved flag:
## the profile itself says whether the step is done.
static func guided_part() -> String:
	for setup: Variant in (GameState.profile.get("car_setups", {}) as Dictionary).values():
		if setup is Dictionary:
			for lvl: Variant in ((setup as Dictionary).get("upgrades", {}) as Dictionary).values():
				if int(lvl) > 0:
					return ""
	var best: String = ""
	for part: String in GameState.UPGRADE_PARTS:
		var cost: int = GameState.upgrade_cost(part, 0)
		if cost <= GameState.get_cash() and (best == "" or cost < GameState.upgrade_cost(best, 0)):
			best = part
	return best


## Gap audit row 3: on the OS memory warning, thumbnails of cards scrolled out of the strip are dropped; they load
## again when the strip scrolls (_reload_thumbs). Returns how many were dropped.
func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		drop_offscreen_thumbs()


func drop_offscreen_thumbs() -> int:
	if _strip_scroll == null:
		return 0
	var view := Rect2(_strip_scroll.global_position, _strip_scroll.size)
	var dropped: int = 0
	for id: String in _strip_ids:
		var b: Button = (_cards[id] as Dictionary)["button"]
		var tr: TextureRect = b.get_node_or_null("Thumb") as TextureRect
		if tr != null and tr.texture != null and not view.intersects(Rect2(b.global_position, b.size)):
			tr.texture = null
			dropped += 1
	if dropped > 0 and not _strip_scroll.get_h_scroll_bar().value_changed.is_connected(_reload_thumbs):
		_strip_scroll.get_h_scroll_bar().value_changed.connect(_reload_thumbs)
	return dropped


func _reload_thumbs(_v: float = 0.0) -> void:
	for id: String in _strip_ids:
		var tr: TextureRect = ((_cards[id] as Dictionary)["button"] as Button).get_node_or_null("Thumb") as TextureRect
		if tr != null and tr.texture == null:
			tr.texture = load(THUMB_DIR + id + ".png") as Texture2D


## Collection cards: the current car has the red top edge; state is SELECTED, OWNED, LOCKED or the price.
func _refresh_strip(state: Dictionary) -> void:
	var cur: String = str(state.get("car_id", ""))
	for id: String in _strip_ids:
		var c: Dictionary = _cards[id]
		var b: Button = c["button"]
		var current: bool = id == cur
		b.add_theme_stylebox_override("normal", _card_style(current, false))
		b.add_theme_stylebox_override("hover", _card_style(current, true))
		b.add_theme_stylebox_override("pressed", _card_style(current, true))
		var thumb: Control = b.get_node_or_null("Thumb") as Control
		if thumb != null:  # the thumbnail is the maker's livery: a car the player repainted shows its paint
			thumb.modulate = _paint_tint(BrandPaint.for_car(id)) if GameState.has_chosen_paint(id) else Color.WHITE
		var status: Array = _card_status(id)
		var lab: Label = c["state"]
		lab.text = str(status[0])
		lab.add_theme_color_override("font_color", status[1] as Color)
		var tick: Control = c["tick"]
		tick.visible = bool(status[2])
		tick.call("set_colour", status[1] as Color)
	if _collection_count != null:  # how much of the garage is the player's, at a glance
		var owned: int = 0
		for id: String in _strip_ids:
			if GameState.has_car(id):
				owned += 1
		_collection_count.text = "%d / %d" % [owned, _strip_ids.size()]
	_show_current_card.call_deferred()


## [text, colour, ticked] for a collection card: an owned car says "Sahip" in green, the selected car says "Seçili" in
## pearl (and has the red frame); both carry a tick. Cars not owned fall through to the short _status. Real data only.
func _card_status(id: String) -> Array:
	if GameState.get_selected_car() == id:
		return [I18n.t("garage.card_selected"), MSTheme.PEARL, true]
	if GameState.has_car(id):
		return [I18n.t("garage.card_owned"), MSTheme.GO, true]
	var s: Array = _status(id, true)
	return [s[0], s[1], false]


## [text, colour] for the chip (long: LOCKED with the rep needed) or a card (short: LOCKED). Real data only.
func _status(id: String, short: bool) -> Array:
	if GameState.get_selected_car() == id:
		return [I18n.t("garage.chip_selected"), MSTheme.PEARL]
	if GameState.has_car(id):
		return [I18n.t("garage.chip_owned"), MSTheme.GO]
	if IAPService.is_reserved(id):  # bought in a pack: never a cash price, it opens at its rep gate
		if short:
			return [I18n.t("garage.chip_reserved_short"), MSTheme.GOLD]
		return [I18n.t("garage.chip_reserved") % CarCatalog.rep_needed(id), MSTheme.GOLD]
	if CarCatalog.buy_block(id) == "rep":
		if short:
			return [I18n.t("garage.chip_locked"), MSTheme.STEEL]
		return [I18n.t("garage.chip_rep") % CarCatalog.rep_needed(id), MSTheme.STEEL]
	return [RaceHUD.money(CarCatalog.price(id)), MSTheme.GOLD]


## "+4 KM/H": what one more level of the part adds to its stat, in the stat's unit. "" without a spec.
func _part_delta(part: String, state: Dictionary) -> String:
	var spec: CarSpec = _spec_of(str(state.get("car_id", "")))
	if spec == null:
		return ""
	var levels: Dictionary = state.get("levels", {})
	var stat: String = PART_STAT[part]
	var now: Dictionary = GarageStats.values(spec, levels)
	var nxt: Dictionary = GarageStats.values(spec, GarageStats.next_levels(levels, part))
	var gain: float = float(nxt[stat]) - float(now[stat])
	return "+%s %s" % [_fmt(stat, gain), I18n.t(STAT_UNIT_KEYS[stat])]


func _raw_values(state: Dictionary) -> Dictionary:
	var spec: CarSpec = _spec_of(str(state.get("car_id", "")))
	return GarageStats.values(spec, state.get("levels", {})) if spec != null else {}


func _spec_of(id: String) -> CarSpec:
	if not CarCatalog.is_available(id):
		return null
	return load(CarCatalog.spec_path(id)) as CarSpec


## Number in the stat's unit: km/h whole, the rest one decimal (two for grip). Turkish uses a decimal comma.
func _fmt(s: String, v: float) -> String:
	var txt: String = "%d" % roundi(v)
	if s == "handling":
		txt = "%.2f" % v
	elif s != "speed" and s != "nitro":
		txt = "%.1f" % v
	if Settings.language == "tr":
		txt = txt.replace(".", ",")
	return txt


func _sync_strips(paint: Color) -> void:
	if _hue_strip == null:
		return
	var h: float = paint.h
	var v: float = paint.v
	_hue = h
	_value = clampf(v, VALUE_FLOOR, 1.0)
	_hue_strip.set_position_t(h)
	_value_strip.base_hue = h
	_value_strip.set_position_t((_value - VALUE_FLOOR) / (1.0 - VALUE_FLOOR))


## The chip matching the paint is ringed in pearl (2 px); the others get a hairline.
func _sync_swatches(paint: Color) -> void:
	var paints: Array[Color] = _paints()
	for i: int in _swatch_buttons.size():
		var c: Color = paints[i]
		var on: bool = c.is_equal_approx(paint)
		var b: Button = _swatch_buttons[i]
		b.add_theme_stylebox_override("normal", MSTheme.box(c, MSTheme.PEARL if on else MSTheme.tint(MSTheme.TITANIUM, 0.25), 2 if on else 1))
		b.add_theme_stylebox_override("hover", MSTheme.box(c, MSTheme.RED, 2))
		b.add_theme_stylebox_override("pressed", MSTheme.box(c, MSTheme.RED, 2))


func _card_style(current: bool, hover: bool) -> StyleBoxFlat:
	var bg: Color = MSTheme.tint(MSTheme.GRAPHITE_3 if hover else MSTheme.GRAPHITE_2, 0.92)
	var sb: StyleBoxFlat = MSTheme.box(bg, MSTheme.tint(MSTheme.TITANIUM, 0.18), 1)
	sb.set_content_margin_all(0.0)
	if current:
		sb.set_border_width_all(2)
		sb.border_color = MSTheme.RED
		sb.shadow_color = MSTheme.tint(MSTheme.RED, 0.45)  # soft red glow round the current car
		sb.shadow_size = MSTheme.px(8)
	return sb


## Bar styles are plain boxes: MSTheme.box() adds 12 px vertical content margins, which would make a 6 px bar 30 px tall.
func _track_box() -> StyleBoxFlat:
	return _plain(MSTheme.tint(MSTheme.TITANIUM, 0.22))  # the empty part of a bar reads as a track on the phone


func _fill_box(c: Color) -> StyleBoxFlat:
	return _plain(c)


func _plain(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_content_margin_all(0.0)
	return sb


## Gain fill for the upgrade preview, an empty style otherwise so the ghost adds nothing to the live bar.
func _gain_fill(on: bool) -> StyleBox:
	if not on:
		return StyleBoxEmpty.new()
	return _fill_box(MSTheme.GO)


## Level segments; on the lit (red) card they turn pearl on a dark track so they do not melt into the fill.
func _pip_on(lit: bool = false) -> StyleBoxFlat:
	return MSTheme.card(MSTheme.PEARL if lit else MSTheme.RED, Color(0, 0, 0, 0), 0)


func _pip_off(lit: bool = false) -> StyleBoxFlat:
	return MSTheme.card(Color(0, 0, 0, 0.3) if lit else MSTheme.tint(MSTheme.TITANIUM, 0.35), Color(0, 0, 0, 0), 0)


func _show_page(p: String) -> void:
	for k: String in PAGES:
		(_pages[k] as Control).visible = k == p
		var tab: Button = _tabs[k]
		tab.button_pressed = k == p
		var ink: Color = MSTheme.PEARL if k == p else MSTheme.TITANIUM
		tab.add_theme_color_override("font_color", ink)
		tab.add_theme_color_override("font_hover_color", ink)
		tab.add_theme_color_override("font_pressed_color", MSTheme.PEARL)


## Rim swatch disc. Own texture per button (not MSTheme's static cache), so it is freed with the layer.
static func _disc(px: int, col: Color) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c: float = px * 0.5
	for y: int in px:
		for x: int in px:
			if Vector2(x + 0.5 - c, y + 0.5 - c).length() <= c:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _on_hue_changed(t: float) -> void:
	_hue = t
	_value_strip.base_hue = t
	_value_strip.queue_redraw()
	paint_previewed.emit(Color.from_hsv(_hue, STEP_SATURATION, _value))


func _on_value_changed(t: float) -> void:
	_value = VALUE_FLOOR + (1.0 - VALUE_FLOOR) * t
	paint_previewed.emit(Color.from_hsv(_hue, STEP_SATURATION, _value))


func _on_strip_released(_t: float) -> void:
	paint_committed.emit(Color.from_hsv(_hue, STEP_SATURATION, _value))


func _swatch(c: Color) -> Button:
	var b := Button.new()
	var side: float = maxf(float(MSTheme.px(SWATCH_PX)), MSTheme.button_h()) if MSTheme.phone else floorf((PANEL_W - MSTheme.GRID_PX * (SWATCH_COLS_DESKTOP - 1)) / SWATCH_COLS_DESKTOP) - 6.0  # phone: the whole swatch is the 44 pt target; desktop: six fill the panel
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: paint_committed.emit(c))
	return b


func _button(key: String, min_size: Vector2 = Vector2.ZERO, prefix: String = "", suffix: String = "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size if min_size != Vector2.ZERO else Vector2(MSTheme.BUTTON_MIN_W, MSTheme.BUTTON_MIN_H)
	b.text = prefix + I18n.t(key) + suffix
	b.focus_mode = Control.FOCUS_ALL
	MSTheme.press_feedback(b)
	_keyed.append([b, key, prefix, suffix])
	return b


func _keyed_label(key: String, kind: String, px: int, color: Color) -> Label:
	var l: Label = MSTheme.make_label(I18n.t(key), kind, px, color, false)
	_keyed.append([l, key, ""])
	return l


func _place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, orr: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = orr
	c.offset_bottom = ob
	if c.get_parent() == null:
		add_child(c)
