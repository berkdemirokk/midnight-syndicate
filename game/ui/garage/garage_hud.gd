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
signal car_step_pressed(dir: int)  ## collection: -1 previous car, +1 next car
signal car_picked(id: String)  ## collection: a tapped card
signal car_action_pressed  ## BUY, SELECT (after the confirmation for a purchase)
signal finish_pressed(finish: String)  ## PARLAK / METALİK / MAT (saved per car)
signal screen_changed(screen: String)  ## the garage moved to another screen (see SCREENS)

const PAINTS: Array[Color] = [
	Color("8E0F1E"), Color("0A1A5C"), Color("E8E9EE"), Color("0B0D12"), Color("1F5F7A"),
	Color("6B2D4A"), Color("FFC23D"), Color("0F4D2E"), Color("A9AFBA"), Color("4B1E8C"), Color("C4501B"),
]
const RIM_KEYS: PackedStringArray = [
	"garage.rim_gunmetal", "garage.rim_silver", "garage.rim_graphite", "garage.rim_chrome", "garage.rim_white", "garage.rim_bronze",
]
const RIM_COLOURS: Array[Color] = [
	Color(0.314, 0.333, 0.369), Color(CarMaterials.DEFAULT_RIM), Color(0.2, 0.21, 0.23), Color(0.92, 0.93, 0.95), Color(0.95, 0.95, 0.92), Color(0.55, 0.36, 0.18),
]
const PARTS: PackedStringArray = ["engine", "tires", "nitro", "weight"]
const PART_KEYS: Dictionary = {"engine": "garage.part_engine", "tires": "garage.part_tires", "nitro": "garage.part_nitro", "weight": "garage.part_weight"}
const PART_STAT: Dictionary = {"engine": "speed", "tires": "handling", "nitro": "nitro", "weight": "accel"}  ## the stat each part moves
const STATS: PackedStringArray = ["speed", "accel", "handling", "nitro"]
const STAT_KEYS: Dictionary = {"speed": "garage.stat_speed_short", "accel": "garage.stat_accel_short", "handling": "garage.stat_handling", "nitro": "garage.stat_nitro"}
const STAT_UNIT_KEYS: Dictionary = {"speed": "garage.unit_kmh", "accel": "garage.unit_s",  # accel reads as the 0-100 km/h time in seconds
		 "handling": "garage.unit_mu", "nitro": "garage.unit_kmh"}  ## nitro: the speed a full tank adds
const VIEWS: PackedStringArray = ["front", "side", "rear34", "overview"]
const VIEW_KEYS: Dictionary = {"front": "garage.view_front", "side": "garage.view_side", "rear34": "garage.view_rear", "overview": "garage.view_overview", "rear": "garage.view_back", "top": "garage.view_top"}
const PAGES: PackedStringArray = ["paint", "rims", "upgrades"]
## The garage is a set of screens, one at a time (owner 2026-12-12): the root is the car alone with a few entry points;
## every other screen is reached from it and has BACK to its parent. "purchase" is the buy view of a car not yet owned.
const SCREENS: PackedStringArray = ["garage", "collection", "upgrades", "modify", "paint", "rims", "purchase", "inspect"]
const SCREEN_PARENT: Dictionary = {"collection": "garage", "upgrades": "modify", "modify": "garage", "paint": "modify", "rims": "modify", "purchase": "collection"}
const SCREEN_TITLE_KEYS: Dictionary = {"collection": "garage.collection", "upgrades": "garage.tab_upgrades", "modify": "garage.modify_all", "paint": "garage.tab_paint", "rims": "garage.tab_rims", "purchase": "garage.collection"}
const PAGE_KEYS: Dictionary = {"paint": "garage.tab_paint", "rims": "garage.tab_rims", "upgrades": "garage.tab_upgrades"}
const MARGIN_PX: float = 40.0
const TOP_BAR_H: float = 64.0
const LEFT_W: float = 224.0  ## phone identity column (240: the compact stat card gives the car more width, lead 2026-12-08), before MSTheme.px (the phone stat block sits right of it, not under the car)
const PANEL_W: float = 400.0  ## right panel, before MSTheme.px (460 kept the car under half the width; the brief is 55-60 %)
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
const CARD_W: float = 330.0  ## collection rail item, before MSTheme.px
const CARD_H: float = 420.0
const CARD_H_PHONE: float = 400.0  ## phone rail items do not take the 1.5 boost: the rail must leave room for the stat block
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
const GAIN_COLOUR: Color = MSTheme.GO  ## the upgrade gain on a stat bar: the green of its number (salmon until 2026-12-14: it read as a loss)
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
var _spec_row: Label
var _rim_tex: Array = []
var _rim_car_id := ""
var _rim_colours: Array[Color] = RIM_COLOURS.duplicate()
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
var _factory_paint: Color = Color(CarMaterials.DEFAULT_PAINT)  ## the shown car's maker colour (state "factory_paint")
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
var _confirm_rating: Label  ## "RATING 412 -> 488": what the purchase does to the class rating
var _confirm_balance: Label
var _confirm_ok: Button
var _confirm_cancel: Button
var _pending: Dictionary = {}  ## the purchase waiting for CONFIRM: kind car or upgrade, part, item, cost, balance
var _return_focus: Control = null
var _hue: float = 0.0
var _value: float = 1.0
var _built: bool = false
var _garage: Node = null  ## the garage root, found once: it keeps the last camera view in _view
var _view_shown: String = "overview"
var _fade_tw: Tween = null  ## the page fade of a screen change
var _screen: String = "garage"
var _before_inspect: String = "garage"
var _finish_buttons: Dictionary = {}
var _cta: Button = null  ## BUY / rep lock on the purchase screen
var _prev_stat: Dictionary = {}
var _screen_was: String = "garage"
var _stat_tweens: Dictionary = {}
var _panel: Control = null  ## the right-hand list of the sub-screens (upgrades, modify, paint, rims)
var _panel_title: Label = null
var _entries: Control = null  ## the root screen's entry points
var _head: Control = null
var _wallet_box: Control = null
var _scrims: Dictionary = {}  ## edge -> TextureRect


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


## Screen rect the car may fill (canvas px) on the screen shown: under the top bar, right of the name column when it
## shows, left of the sub-screen list when it shows, above the entry row or the collection rail, FREE_GAP_PX of air on
## each side. The garage root has neither list, so the car gets nearly the whole width. Read after the layout settled.
func car_rect() -> Rect2:
	var bar: Control = find_child("TopBar", false, false) as Control
	if bar == null or _head == null or _panel == null or _entries == null:
		return Rect2()
	var gap: float = MSTheme.px(FREE_GAP_PX)
	var ins: Vector4 = MSTheme.safe_insets()
	var whole: Rect2 = get_global_rect()
	var strip: Control = find_child("Collection", false, false) as Control
	var l: float = _head.get_global_rect().end.x + gap if _head.visible else whole.position.x + ins.x + MARGIN_PX
	var r: float = _panel.get_global_rect().position.x - gap if _panel.visible else whole.end.x - ins.z - MARGIN_PX
	var t: float = bar.get_global_rect().end.y + gap
	var b: float = whole.end.y - ins.w - MARGIN_PX
	if _entries.visible:
		b = _entries.get_global_rect().position.y - gap
	elif _cta != null and _cta.visible:
		b = _cta.get_parent().get_global_rect().position.y - gap
	elif strip != null and strip.visible:
		b = strip.get_global_rect().position.y - gap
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
	_build_entries(ins)
	_build_confirm()
	apply_language()
	go_screen("garage", false)


# --- layout ------------------------------------------------------------------
## "Night showroom, no boxes": soft scrims on the left, right, top and bottom edges carry plain type over the 3D scene,
## hairlines divide, and one red accent (underline, tick, edge) marks the active thing. The car's middle stays free.

## Multiplier that turns the white thumbnail body to the paint's hue; value lifted so dark paints do not go black.
static func _paint_tint(paint: Color) -> Color:
	return Color.from_hsv(paint.h, minf(paint.s * 0.9, 0.9), 1.0)


## Scrims on the four edges (MSTheme.scrim), each holding its darkness under the type before it fades out.
func _build_scrims() -> void:
	var w: float = maxf(get_viewport_rect().size.x, 1280.0)
	var ins: Vector4 = MSTheme.safe_insets()
	var left_px: float = ins.x + MARGIN_PX + MSTheme.px(left_w()) + MSTheme.px(110.0)
	var right_px: float = ins.z + MARGIN_PX + MSTheme.px(panel_w()) + MSTheme.px(150.0)
	_add_scrim("left", left_px / w, 0.84, 0.7)
	_add_scrim("right", right_px / w, 0.9, 0.7)
	_add_scrim("bottom", 0.3 if MSTheme.phone else 0.28, 0.82, 0.55)
	var vh: float = maxf(get_viewport_rect().size.y, 1.0)
	_add_scrim("top", (_top_y(ins) + _bar_h()) * 1.6 / vh, 0.8, 0.62)  # Carbon over the whole bar, gone 1.6x the bar height down: the wallet reads over any background
	var tg: Gradient = ((_scrims["top"] as TextureRect).texture as GradientTexture2D).gradient
	tg.colors = PackedColorArray([MSTheme.tint(MSTheme.GRAPHITE, 0.8), MSTheme.tint(MSTheme.GRAPHITE, 0.74), MSTheme.tint(MSTheme.GRAPHITE, 0.0)])  # an even band over the tab row and the wallet: light tubes behind them stay out of the type


## MSTheme.scrim with the dark held until `hold` of its reach, then a soft fade (the type sits in the held part).
func _add_scrim(edge: String, reach: float, alpha: float, hold: float) -> void:
	var tr: TextureRect = MSTheme.scrim(edge, clampf(reach, 0.08, 0.6), alpha)
	_scrims[edge] = tr
	var g: Gradient = (tr.texture as GradientTexture2D).gradient
	g.offsets = PackedFloat32Array([0.0, hold, 1.0])
	g.colors = PackedColorArray([MSTheme.tint(MSTheme.GRAPHITE, alpha), MSTheme.tint(MSTheme.GRAPHITE, alpha * 0.6), MSTheme.tint(MSTheme.GRAPHITE, 0.0)])
	add_child(tr)


## Section caption with the two red slashes of the brand ("ARAC KOLEKSIYONU").
func _section(key: String, px: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	row.add_child(ICON.new("slashes", float(px) * 0.9, MSTheme.TITANIUM))
	row.add_child(_keyed_label(key, "tracked", px, MSTheme.TITANIUM))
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


## Hairline rule (1 px, 14 percent warm grey).
func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = MSTheme.BORDER
	r.custom_minimum_size = Vector2(0.0, 1.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Flat, margin-free box: tracks, fills, quiet button states.
func _plain(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_content_margin_all(0.0)
	return sb


## Underlined text-tab look: text sits low in the button, a 4 px red rule under it when active, a hairline (rule) or
## nothing when not. `h` is the button height, `fh` the font height the text takes.
func _tab_box(h: float, fh: float, active: bool, hover: bool, rule: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _plain(MSTheme.tint(MSTheme.PEARL, 0.05) if hover else Color(0, 0, 0, 0))
	sb.border_width_bottom = 4 if active else (1 if rule else 0)
	sb.border_color = MSTheme.PEARL if active else MSTheme.BORDER
	sb.content_margin_left = float(MSTheme.px(8 if rule else 14))
	sb.content_margin_right = float(MSTheme.px(8 if rule else 14))
	sb.content_margin_top = maxf(h - fh * 1.3 - float(MSTheme.px(12)), 0.0) * (0.4 if not rule else 1.0)  # the camera row sits nearer the bar line of BACK and the gear
	sb.content_margin_bottom = 0.0
	return sb


## Applies the underlined tab look to a button for the active or quiet state; ink colours the text and icon.
func _style_tab(b: Button, h: float, fh: float, active: bool, rule: bool) -> void:
	var ink: Color = MSTheme.PEARL if active else MSTheme.TITANIUM
	b.add_theme_stylebox_override("normal", _tab_box(h, fh, active, false, rule))
	b.add_theme_stylebox_override("hover", _tab_box(h, fh, active, true, rule))
	b.add_theme_stylebox_override("pressed", _tab_box(h, fh, true, false, rule))
	b.add_theme_stylebox_override("hover_pressed", _tab_box(h, fh, true, false, rule))
	b.add_theme_stylebox_override("disabled", _tab_box(h, fh, active, false, rule))
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_focus_color"]:
		b.add_theme_color_override(c, ink)
	for c: String in ["font_pressed_color", "font_hover_pressed_color", "icon_pressed_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(c, MSTheme.PEARL)


func _build_top_bar(ins: Vector4) -> void:
	var bar := HBoxContainer.new()
	bar.name = "TopBar"
	bar.add_theme_constant_override("separation", MSTheme.GRID_PX * (1 if MSTheme.phone else 3))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: float = _top_y(ins)
	var bar_right: float = ins.z + MARGIN_PX
	_place(bar, 0.0, 0.0, 1.0, 0.0, ins.x + MARGIN_PX, top, -bar_right, top + _bar_h())

	var logo := Logotype.new((0.32 if MSTheme.phone else 0.42) * MSTheme.k(), true)
	logo.name = "Logo"
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.visible = not MSTheme.phone  # no phone bar has room for BACK, the logo, four 132 px camera tabs and the gear; the wall sign carries the brand
	bar.add_child(logo)
	bar.add_child(_spacer())

	var views := HBoxContainer.new()
	views.name = "Views"
	views.add_theme_constant_override("separation", 0)
	views.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fh: float = float(MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL)))
	for v: String in Array(VIEWS) + ["rear", "top"]:
		var b: Button = _button(VIEW_KEYS[v], Vector2(MSTheme.px(TOUCH_H) if MSTheme.phone else 0.0, _bar_h()))
		b.add_theme_font_override("font", MSTheme.font("tracked"))
		b.add_theme_font_size_override("font_size", int(fh))
		var view: String = v
		b.pressed.connect(func() -> void: view_pressed.emit(view))
		views.add_child(b)
		_views[v] = b
		b.visible = v in VIEWS
	var inspect := Button.new()
	inspect.name = "Inspect"
	inspect.text = "360°"
	inspect.theme_type_variation = &"GhostButton"
	inspect.custom_minimum_size = Vector2(MSTheme.px(TOUCH_H), _bar_h())
	inspect.add_theme_font_size_override("font_size", int(fh))
	inspect.pressed.connect(func() -> void: go_screen(_before_inspect if _screen == "inspect" else "inspect"))
	views.add_child(inspect)
	bar.add_child(_plate(views, "ViewsPlate"))
	_mark_view(_view_shown)
	bar.add_child(_spacer())  # the wallet and the gear (added by _build_panel) close the bar


## The active camera view gets the red underline; the others stay quiet text.
func _mark_view(active: String) -> void:
	_view_shown = active
	var fh: float = float(MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL)))
	for v: String in _views:
		_style_tab(_views[v] as Button, _bar_h(), fh, v == active, false)


## The garage node keeps the last preset view in `_view`; the HUD only mirrors it (no signal exists for it).
func _process(_delta: float) -> void:
	if _garage == null:
		var n: Node = get_parent()
		while n != null and not ("_view" in n):
			n = n.get_parent()
		_garage = n
	if _garage != null:
		var orbit: GarageOrbit = _garage.get("orbit") as GarageOrbit
		var v: String = "" if orbit != null and orbit.is_free else str(_garage.get("_view"))  # the player turned the car: no tab is true
		if v != _view_shown and (v == "" or _views.has(v)):
			_mark_view(v)


## Gear at the end of the top bar: opens the existing settings screen as an overlay and BACK there returns to the garage.
## There is no notification system in the game, so no bell is drawn.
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
	centre.add_child(ICON.new("gear", side * 0.4, MSTheme.TITANIUM))
	b.add_child(centre)
	b.pressed.connect(_open_settings)
	MSTheme.press_feedback(b)
	return _plate(b, "SettingsPlate")


func _open_settings() -> void:
	if _settings != null or not ResourceLoader.exists(SETTINGS_SCENE):
		return
	var s: SettingsMenu = (load(SETTINGS_SCENE) as PackedScene).instantiate() as SettingsMenu
	s.overlay = true
	s.closed.connect(func() -> void: _settings = null)
	_settings = s
	add_child(s)


## Plain holder (the old dark plate is gone: the scrims carry legibility). Kept so the node names stay.
func _plate(inner: Control, plate_name: String) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.name = plate_name
	plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(inner)
	return plate


func _build_identity(ins: Vector4) -> void:
	var col := VBoxContainer.new()
	col.name = "CarHead"
	col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M if not MSTheme.phone else 10))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: float = _content_y(ins)
	_place(col, 0.0, 0.0, 0.0, 0.0, ins.x + MARGIN_PX, top, ins.x + MARGIN_PX + MSTheme.px(left_w()), top)
	col.custom_minimum_size.x = MSTheme.px(left_w())  # fixed width: the car's free rect (car_rect) must not change with BUY / SELECT
	_head = col

	_back_btn = _button("common.back", Vector2(MSTheme.px(180.0), maxf(MSTheme.px(48.0), MSTheme.button_h())))
	_back_btn.name = "Back"
	_back_btn.theme_type_variation = &"GhostButton"
	_back_btn.icon = _icon_tex("back", MSTheme.px(22))
	_back_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_back_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back_btn.add_theme_font_override("font", MSTheme.font("bold"))
	_back_btn.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL + 2)))
	_back_btn.pressed.connect(_on_back)
	var bar: HBoxContainer = find_child("TopBar", false, false) as HBoxContainer
	_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back_btn.custom_minimum_size.x = 0.0
	bar.add_child(_back_btn)
	bar.move_child(_back_btn, 0)
	_brand = BrandBadge.new(MSTheme.px(MSTheme.TYPE_DISPLAY - (8 if MSTheme.phone else 6)), MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.px(26))
	_brand.name = "BrandBadge"
	_car_name = _brand.model_label()
	_car_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long model name wraps instead of being cut at the column edge
	_car_name.clip_text = false
	col.add_child(_brand)
	_brand_tag = MSTheme.make_label("", "tracked", MSTheme.px(15), MSTheme.TITANIUM)
	_brand_tag.name = "BrandTag"
	_brand_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long maker line ran past the column over the wall sign
	_brand_tag.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
	_brand.add_child(_brand_tag)  # inside the badge: no extra row gap

	# class and ownership as plain text behind an Acid Lime tick: no pill, no frame
	var class_row := HBoxContainer.new()
	class_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	class_row.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	var tick := Panel.new()
	tick.name = "ClassTick"
	tick.custom_minimum_size = Vector2(float(MSTheme.px(5)), float(MSTheme.px(26)))
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb: StyleBoxFlat = _plain(MSTheme.ACCENT)  # Acid Lime, leaning forward like the brand blade (a "\" lean read as a stray glyph)
	tsb.skew = Vector2(0.22, 0.0)
	tick.add_theme_stylebox_override("panel", tsb)
	class_row.add_child(tick)
	_class_badge = MSTheme.make_label("S", "slant", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.PEARL)
	class_row.add_child(_class_badge)
	_car_class = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
	_car_class.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_car_class.visible = not MSTheme.phone  # the letter carries the class on the phone; the full name widened the column into the car
	class_row.add_child(_car_class)
	col.add_child(class_row)
	# the car's own numbers (SpecSheet: power from its force curve, measured 0-100, weight, the engine the audio plays)
	_spec_line = MSTheme.make_label("", "tracked", MSTheme.px(16), MSTheme.TITANIUM)
	_spec_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_spec_line.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
	col.add_child(_spec_line)
	_tagline = MSTheme.make_label("", "tracked", MSTheme.px(15), MSTheme.STEEL)
	_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tagline.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
	col.add_child(_tagline)
	_chip_box = PanelContainer.new()
	_chip_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_chip_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_chip = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.PEARL)
	_chip_box.add_child(_chip)
	_chip_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if MSTheme.phone:  # R4-UI-09: "HY SEÇİLİ" was a class letter and the status; the class is written out and the status has its own row
		_class_badge.visible = false
		_car_class.visible = true
		col.add_child(_chip_box)
	else:
		class_row.add_child(_chip_box)  # class and ownership share one row: the column ends above the strip with BUY / SELECT shown
	_hint = _keyed_label("garage.hint", "tracked", MSTheme.px(20), MSTheme.STEEL)
	col.add_child(_hint)

	# one column of four slim rows under the name on both layouts
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", MSTheme.px(5 if MSTheme.phone else 14))
	stats.name = "Stats"
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stat_card: PanelContainer = _plate(stats, "StatCard")
	stat_card.add_theme_stylebox_override("panel", _backing())  # V4-GAR-02: the room's hazard stripe showed behind the numbers
	stat_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.add_child(stat_card)
	_build_stats(stats)
	_spec_row = MSTheme.make_label("", "bold" if MSTheme.phone else "tracked", MSTheme.font_px(MSTheme.px(16)), MSTheme.PEARL)  # HP, Nm and kg of the shown car
	_spec_row.name = "SpecRow"
	stats.add_child(_spec_row)
	var bar_note: Label = _keyed_label("garage.bars_note", "tracked", MSTheme.px(13), MSTheme.STEEL)  # what the bars compare
	bar_note.name = "BarNote"
	bar_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bar_note.custom_minimum_size.x = MSTheme.px(left_w()) - 16.0
	stats.add_child(bar_note)

	_car_action = Button.new()
	_car_action.name = "CarAction"
	_car_action.custom_minimum_size = Vector2(MSTheme.px(left_w()), _touch_h())
	_car_action.focus_mode = Control.FOCUS_ALL
	_car_action.pressed.connect(_on_car_action)
	# a wash with the red edge: secondary to RACE, never a frame
	_car_action.add_theme_stylebox_override("normal", MSTheme.edged(MSTheme.tint(MSTheme.PEARL, 0.07), MSTheme.PEARL, 4))
	_car_action.add_theme_stylebox_override("hover", MSTheme.edged(MSTheme.tint(MSTheme.PEARL, 0.14), MSTheme.PEARL, 4))
	_car_action.add_theme_stylebox_override("pressed", MSTheme.edged(MSTheme.tint(MSTheme.ACCENT, 0.3), MSTheme.ACCENT, 4))
	_car_action.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL + 2)))
	_car_action.add_theme_color_override("font_color", MSTheme.PEARL)
	MSTheme.press_feedback(_car_action)
	col.add_child(_car_action)


## Four slim rows: icon, label in tracked caps, the real number, then a thin bar (the upgrade gain is the lighter segment).
func _build_stats(box: Container) -> void:
	for s: String in STATS:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", MSTheme.px(10))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(ICON.new(STAT_ICONS[s], float(MSTheme.px(22)), MSTheme.TITANIUM))
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", MSTheme.px(4))
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(row)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", MSTheme.GRID_PX)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lab: Label = _keyed_label(STAT_KEYS[s], "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lab.clip_text = true
		# A changing comparison value can shrink the name after the initial layout.
		lab.resized.connect(_fit_stat_labels, CONNECT_DEFERRED)
		head.add_child(lab)
		var delta := MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.GO)
		delta.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(delta)
		var value := MSTheme.make_label("", "slant", MSTheme.px(MSTheme.TYPE_HEADING - (8 if MSTheme.phone else 0)), MSTheme.PEARL)
		value.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(value)
		var unit: Label = _keyed_label(STAT_UNIT_KEYS[s], "tracked", MSTheme.px(11 if MSTheme.phone else 18), MSTheme.TITANIUM)  # R4-GAR-04: the units show on the phone too
		unit.size_flags_vertical = Control.SIZE_SHRINK_END
		head.add_child(unit)
		row.add_child(head)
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
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		bar.add_theme_stylebox_override("fill", _fill_box(MSTheme.PEARL))
		holder.add_child(bar)
		row.add_child(holder)
		box.add_child(line)
		_stat_labels[s] = lab
		_stat_values[s] = value
		_stat_deltas[s] = delta
		_stat_units[s] = unit
		_ghosts[s] = ghost
		_bars[s] = bar


## Collection rail along the bottom, left of the right column: < thumbnails > with the name under each.
func _build_strip(ins: Vector4) -> void:
	var wrap := VBoxContainer.new()
	wrap.name = "Collection"
	wrap.add_theme_constant_override("separation", MSTheme.GRID_PX)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bottom: float = -(ins.w + MARGIN_PX)
	var strip_h: float = _card_h() + (0.0 if MSTheme.phone else MSTheme.px(CAPTION_H) + MSTheme.GRID_PX * 2)
	_place(wrap, 0.0, 1.0, 1.0, 1.0, ins.x + MARGIN_PX, bottom - strip_h, -(ins.z + MARGIN_PX), bottom)
	if not MSTheme.phone:  # the phone strip gives the caption's row to the car
		var sec: HBoxContainer = _section("garage.collection", MSTheme.px(MSTheme.TYPE_LABEL))
		_collection_count = MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
		_collection_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sec.add_child(_collection_count)
		wrap.add_child(sec)

	var row := HBoxContainer.new()
	row.name = "Carousel"
	row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	wrap.add_child(row)
	_car_prev = _arrow("back", "CarPrev", -1)
	row.add_child(_car_prev)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 20  # a finger drag that starts on a card moves the strip
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP  # and only the strip: passed on, the drag turned the car too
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
	_car_next = _arrow("next", "CarNext", 1)
	row.add_child(_car_next)


## Class line of a car: the heritage cars (Nightforge) read as 1930s classics, not as the tuner class they race in.
func _class_text(id: String, cls: String) -> String:
	var base: String = GarageText.t("garage.class_heritage" if CarCatalog.is_heritage(id) else "garage.class_" + cls)
	return "%s  ·  %s" % [GarageText.t("garage.cup_car"), base] if CarCatalog.is_cup_car(id) else base  # cup cars are balanced for their own cups: the header says so


## The class rating of a stock car (GarageStats.rating) for its card; 0 for a car whose files are missing.
static func card_rating(id: String) -> int:
	return CarCatalog.rating(id)


## Class divider in the rail: small caps with a red tick and a hairline on its left. Card-sized (the rail still shows
## whole cards); not a button: the arrows and cards step over it.
func _classics_divider() -> Control:
	var p := HBoxContainer.new()
	p.name = "ClassicsDivider"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(_card_min_w(), _card_h())
	p.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	var line := ColorRect.new()
	line.color = MSTheme.BORDER
	line.custom_minimum_size = Vector2(1.0, _card_h() * 0.6)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(line)
	var lab: Label = MSTheme.make_label(GarageText.t("garage.classics"), "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(lab)
	return p


## Whole cards only: the rail shows n cards that share its width, so none is cut mid-word at the arrow button.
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
	_fit_card_names(cw - MSTheme.px(16))
	_show_current_card.call_deferred()


## Long model names (Arcturus Mk II, Tidewater Mk I) shrink to the card's width instead of being cut mid-letter.
func _fit_card_names(avail: float) -> void:
	for id: String in _strip_ids:
		_shrink_to_fit(((_cards[id] as Dictionary)["name"] as Label), MSTheme.px(MSTheme.TYPE_LABEL), avail)


## Font size of lab: base, stepped down (to 60 % at most) until its text fits avail px. avail <= 0 (not laid out yet) keeps base.
## SELECT / BUY text that is wider than its fixed-width button (a long price, TR/ES/CA wording) shrinks to fit and is
## clipped as a last resort, so the button keeps its width and the row stays inside the safe area.
static func _fit_button_text(b: Button, base: int) -> void:
	b.clip_text = true
	var font: Font = b.get_theme_font("font")
	var avail: float = b.custom_minimum_size.x - float(MSTheme.px(56.0))  # the plate's side padding
	var px: int = base
	while px > int(base * 0.6) and font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > avail:
		px -= 1
	b.add_theme_font_size_override("font_size", px)


static func _shrink_to_fit(lab: Label, base: int, avail: float) -> void:
	var font: Font = lab.get_theme_font("font")
	var px: int = base
	while avail > 0.0 and px > int(base * 0.6) and font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > avail:
		px -= 1
	lab.add_theme_font_size_override("font_size", px)


## The car's render, cropped to the car: the 480x240 file has ~35 % empty margin, so a card shows it large.
static func _thumb(id: String) -> Texture2D:
	var at := AtlasTexture.new()
	at.atlas = load(THUMB_DIR + id + ".png") as Texture2D
	at.region = Rect2(40.0, 44.0, 400.0, 170.0)
	return at


func _card_min_w() -> float:
	return MSTheme.px(CARD_W)


## Scrolls the strip so the shown car's card is in view.
func _show_current_card() -> void:
	var id: String = str(_state.get("car_id", ""))
	if _cards.has(id) and _strip_scroll != null:
		_strip_scroll.ensure_control_visible((_cards[id] as Dictionary)["button"] as Control)


func _card_h() -> float:  # a collection card is 36 % of the screen height (2x the old rail), capped
	var vh: float = get_viewport_rect().size.y if is_inside_tree() else 1080.0
	return clampf(vh * 0.36, 200.0, CARD_H_PHONE if MSTheme.phone else float(MSTheme.px(CARD_H)))


## Plain chevron (ui_icon back / next) as a quiet button; the height of the rail, at least the 44 pt target.
func _arrow(kind: String, node_name: String, dir: int) -> Button:
	var b := Button.new()
	b.name = node_name
	b.theme_type_variation = &"GhostButton"
	b.icon = ICON.texture(kind, MSTheme.px(28), Color.WHITE)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = false
	b.add_theme_color_override("icon_normal_color", MSTheme.TITANIUM)
	b.add_theme_color_override("icon_hover_color", MSTheme.PEARL)
	b.add_theme_color_override("icon_pressed_color", MSTheme.ACCENT)
	b.add_theme_color_override("icon_focus_color", MSTheme.PEARL)
	b.add_theme_color_override("icon_disabled_color", MSTheme.tint(MSTheme.STEEL, 0.25))
	b.custom_minimum_size = Vector2(maxf(MSTheme.px(56.0), MSTheme.button_h() if MSTheme.phone else MSTheme.button_h() * 0.75), _card_h())  # a touch target is 44 pt in both directions
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void:
		car_step_pressed.emit(dir)
		if dir != 0:
			_after_pick.call_deferred())
	MSTheme.press_feedback(b)
	return b


## Rail item: the car's thumbnail render, its name under it, then the status (tick, lock, price); the current car has a
## red underline and a bright thumbnail, the others sit back. No frame.
func _strip_card(id: String) -> void:
	var b := Button.new()
	b.name = "Card_" + id
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # the press also reaches the strip, so a drag moves it
	b.custom_minimum_size = Vector2(_card_min_w(), _card_h())
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var thumb_h: float = _card_h() * 0.62
	var thumb_path: String = THUMB_DIR + id + ".png"
	if ResourceLoader.exists(thumb_path):
		var tr := TextureRect.new()
		tr.name = "Thumb"
		tr.texture = _thumb(id)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.anchor_left = 0.0
		tr.anchor_right = 1.0
		tr.offset_top = float(MSTheme.px(4))
		tr.offset_bottom = thumb_h
		b.add_child(tr)
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("separation", 0)
	inner.anchor_right = 1.0
	inner.anchor_bottom = 1.0
	inner.offset_top = thumb_h + float(MSTheme.px(2))
	inner.offset_bottom = -float(MSTheme.px(8))
	var name_l: Label = MSTheme.make_label(CarBrands.model_name(id), "bold", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.PEARL)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.clip_text = true
	inner.add_child(name_l)
	var cls_l: Label = MSTheme.make_label("%s  ·  %d" % [GarageText.t("garage.cup_car") if CarCatalog.is_cup_car(id) else _class_text(id, CarCatalog.class_id(id)), card_rating(id)], "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	cls_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cls_l.clip_text = true
	inner.add_child(cls_l)
	var st_row := HBoxContainer.new()  # status: a tick for the player's cars, a lock for locked ones, else the price
	st_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_row.alignment = BoxContainer.ALIGNMENT_CENTER
	st_row.add_theme_constant_override("separation", MSTheme.px(6))
	var tick: Control = ICON.new("check", float(MSTheme.px(15)), MSTheme.GO)
	tick.visible = false
	st_row.add_child(tick)
	var st := MSTheme.make_label("", "bold", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.PEARL)
	st_row.add_child(st)
	inner.add_child(st_row)
	b.add_child(inner)
	var mark := ColorRect.new()  # the red underline of the current car
	mark.name = "Mark"
	mark.color = MSTheme.PEARL
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.anchor_left = 0.12
	mark.anchor_right = 0.88
	mark.anchor_top = 1.0
	mark.anchor_bottom = 1.0
	mark.offset_top = -4.0
	mark.visible = false
	b.add_child(mark)
	b.pressed.connect(_jump_to.bind(id))
	_strip_row.add_child(b)
	_strip_ids.append(id)
	_cards[id] = {"button": b, "state": st, "tick": tick, "name": name_l, "mark": mark}


func _panel_inner_w() -> float:
	return MSTheme.px(panel_w())


func _build_panel(ins: Vector4) -> void:
	var panel := PanelContainer.new()
	panel.name = "Panel"
	_panel = panel
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())  # no box: the right-edge scrim carries it
	var top: float = _content_y(ins)
	_place(panel, 1.0, 0.0, 1.0, 0.0, -(ins.z + MARGIN_PX + MSTheme.px(panel_w())), top, -(ins.z + MARGIN_PX), top)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN  # wider content (Turkish tabs) grows inward, never off the right edge
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	panel.add_child(col)

	# the wallet and the gear close the top bar on every screen: plain numbers with a hairline between them
	var wallet := HBoxContainer.new()
	wallet.name = "Wallet"
	wallet.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	wallet.alignment = BoxContainer.ALIGNMENT_END
	var money := HBoxContainer.new()
	money.name = "Money"
	money.add_theme_constant_override("separation", MSTheme.GRID_PX * 3)
	money.alignment = BoxContainer.ALIGNMENT_END
	var rep_box := VBoxContainer.new()
	rep_box.name = "Rep"
	rep_box.add_theme_constant_override("separation", 0)
	rep_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rep_cap: Label = _keyed_label("garage.rep", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	rep_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rep_box.add_child(rep_cap)
	_rep_value = MSTheme.make_label("0", "digits", MSTheme.px(MSTheme.TYPE_HEADING if MSTheme.phone else 32.0), MSTheme.PEARL)
	_rep_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rep_box.add_child(_rep_value)
	money.add_child(rep_box)
	var divider := ColorRect.new()
	divider.name = "MoneyDivider"
	divider.color = MSTheme.BORDER
	divider.custom_minimum_size = Vector2(1.0, MSTheme.px(40))
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money.add_child(divider)
	var cash := VBoxContainer.new()
	cash.name = "Cash"
	cash.add_theme_constant_override("separation", 0)
	cash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cash_caption = _keyed_label("garage.cash", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	_cash_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash.add_child(_cash_caption)
	_cash_value = MSTheme.make_label("0", "digits", MSTheme.px(MSTheme.TYPE_HEADING if MSTheme.phone else 32.0), MSTheme.GOLD)
	_cash_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash.add_child(_cash_value)
	money.add_child(cash)
	wallet.add_child(money)
	var top_bar: HBoxContainer = find_child("TopBar", false, false) as HBoxContainer
	_wallet_box = _plate(wallet, "WalletPlate")
	top_bar.add_child(_wallet_box)
	top_bar.add_child(_settings_button())

	# header of a sub-screen: a chevron back to the screen above, the screen's title in the display face, a hairline
	var head := HBoxContainer.new()
	head.name = "PanelHead"
	head.add_theme_constant_override("separation", MSTheme.GRID_PX)
	var pb: Button = _arrow("back", "PanelBack", 0)
	for c: Dictionary in pb.pressed.get_connections():
		pb.pressed.disconnect(c["callable"])
	pb.custom_minimum_size = Vector2(maxf(MSTheme.px(56.0), MSTheme.button_h() if MSTheme.phone else MSTheme.button_h() * 0.75), maxf(MSTheme.px(56.0), MSTheme.button_h()))
	pb.pressed.connect(back_screen)
	head.add_child(pb)
	_panel_title = MSTheme.make_label("", "display", MSTheme.px(MSTheme.TYPE_TITLE), MSTheme.PEARL)
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_panel_title)
	var head_plate := PanelContainer.new()  # V4-GAR-04: the wall's shelf rail ran through the back arrow and the title
	head_plate.add_theme_stylebox_override("panel", _backing(0.45, 4.0))
	head_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	head_plate.add_child(head)
	col.add_child(head_plate)
	col.add_child(_rule())

	# the old tab row is kept (hidden) as the stable handles for get_tab_button; the screens replace it
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.visible = false
	col.add_child(tabs)
	for p: String in PAGES:
		var b: Button = _tab_button(PAGE_KEYS[p])
		b.icon = ICON.texture(PAGE_ICONS[p], MSTheme.px(22), Color.WHITE)
		b.expand_icon = false
		b.pressed.connect(go_screen.bind(p))
		tabs.add_child(b)
		_tabs[p] = b

	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if MSTheme.phone:  # fixed-height page area: four 124 px upgrade rows fit it exactly
		var sc := ScrollContainer.new()
		sc.name = "PageScroll"
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.custom_minimum_size = Vector2(0.0, PAGE_H_PHONE)
		sc.add_child(pages)
		col.add_child(sc)
		ScrollFade.attach(sc, MSTheme.GRAPHITE)
	else:
		col.add_child(pages)
	_pages["paint"] = _build_paint_page()
	_pages["rims"] = _build_rims_page()
	_pages["upgrades"] = _build_upgrades_page()
	_pages["modify"] = _build_modify_page()
	for p: String in _pages:
		pages.add_child(_pages[p])
		(_pages[p] as Control).visible = false

	_msg = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
	_msg.custom_minimum_size = Vector2(0.0, 0.0 if MSTheme.phone else MSTheme.px(30.0))
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if MSTheme.phone:  # the panel has no row to spare: messages show under the car action in the left column
		_msg.custom_minimum_size = Vector2(MSTheme.px(left_w()), 0.0)
		(find_child("CarHead", false, false) as VBoxContainer).add_child(_msg)
	else:
		col.add_child(_msg)


## The visual-modification hub: two plain rows, PAINT and RIMS, each opening its own screen.
func _build_modify_page() -> Control:
	var page := VBoxContainer.new()
	page.name = "ModifyPage"
	page.add_theme_constant_override("separation", 0)
	for p: String in ["upgrades", "paint", "rims"]:
		var b: Button = _button(PAGE_KEYS[p], Vector2(0.0, maxf(MSTheme.px(96.0), MSTheme.button_h() * 1.1)))
		b.name = "Modify_" + p
		b.theme_type_variation = &"GhostButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = ICON.texture(PAGE_ICONS[p], MSTheme.px(34), MSTheme.PEARL)
		b.expand_icon = false
		b.add_theme_constant_override("h_separation", MSTheme.px(22))
		b.add_theme_font_override("font", MSTheme.font("slant"))
		b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_HEADING)))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, MSTheme.PEARL)
		b.pressed.connect(go_screen.bind(p))
		page.add_child(b)
		page.add_child(_rule())
	return page


## Entry points of the root screen, along the bottom: UPGRADES, VISUAL, COLLECTION on the left, RACE (the one gold
## action) on the right.
func _build_entries(ins: Vector4) -> void:
	var row := HBoxContainer.new()
	row.name = "Entries"
	_entries = row
	row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	var h: float = maxf(MSTheme.px(84.0), MSTheme.button_h())
	var bottom: float = -(ins.w + MARGIN_PX)  # V2: the root is the car alone; the collection is its own screen
	_place(row, 0.0, 1.0, 1.0, 1.0, ins.x + MARGIN_PX, bottom - h, -(ins.z + MARGIN_PX), bottom)
	row.add_child(_spacer())  # right-aligned: the left is the stat column
	for e: Array in [["collection", "garage", "garage.collection_short"], ["modify", "brush", "garage.modify_all"]]:
		var b: Button = _button(str(e[2]), Vector2(0.0, h))
		b.name = "Entry_" + str(e[0])
		b.theme_type_variation = &"GhostButton"
		b.icon = ICON.texture(str(e[1]), MSTheme.px(30), MSTheme.PEARL)
		b.expand_icon = false
		b.add_theme_constant_override("h_separation", MSTheme.px(14))
		b.add_theme_font_override("font", MSTheme.font("bold"))
		b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL + 2)))
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, MSTheme.PEARL)
		b.pressed.connect(go_screen.bind(str(e[0])))
		row.add_child(b)
	_race_btn = _button("garage.race", Vector2(MSTheme.px(panel_w()), h), "", "  »")
	_race_btn.name = "Race"
	_race_btn.theme_type_variation = &"PrimaryButton"  ## the one primary action on the screen
	_race_btn.icon = _icon_tex("flag", MSTheme.px(40))
	_race_btn.add_theme_font_override("font", MSTheme.font("slant"))
	_race_btn.add_theme_font_size_override("font_size", MSTheme.px(MSTheme.TYPE_TITLE))
	_race_btn.add_theme_constant_override("h_separation", MSTheme.px(16))
	for st: String in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = (MSTheme.build().get_stylebox(st, &"PrimaryButton") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.skew = Vector2(0.22, 0.0)  # racing lean, like the brand blade
		_race_btn.add_theme_stylebox_override(st, sb)
	_race_btn.pressed.connect(func() -> void: race_pressed.emit())
	if _car_action.get_parent() != null:  # SELECT / BUY sits beside RACE, never over the collection rail
		_car_action.get_parent().remove_child(_car_action)
	_car_action.custom_minimum_size = Vector2(MSTheme.px(panel_w()) * 0.8, h)
	row.add_child(_car_action)
	row.add_child(_race_btn)
	_cta = Button.new()
	_cta.name = "BuyCta"
	_cta.theme_type_variation = &"PrimaryButton"
	_cta.focus_mode = Control.FOCUS_ALL
	_cta.visible = false
	_cta.custom_minimum_size = Vector2(MSTheme.px(panel_w()) * 1.15, h)
	_cta.add_theme_font_override("font", MSTheme.font("slant"))
	_cta.add_theme_font_size_override("font_size", MSTheme.px(MSTheme.TYPE_HEADING))
	_cta.add_theme_color_override("font_color", MSTheme.ACCENT_INK)
	_cta.add_theme_color_override("font_hover_color", MSTheme.ACCENT_INK)
	_cta.add_theme_color_override("font_pressed_color", MSTheme.ACCENT_INK)
	_cta.add_theme_color_override("font_disabled_color", Color(MSTheme.PEARL, 0.6))
	var dis: StyleBoxFlat = (MSTheme.build().get_stylebox("normal", &"PrimaryButton") as StyleBoxFlat).duplicate() as StyleBoxFlat
	dis.bg_color = Color(MSTheme.GRAPHITE, 0.55)
	dis.border_color = Color(MSTheme.ACCENT, 0.45)
	_cta.add_theme_stylebox_override("disabled", dis)
	_cta.pressed.connect(_on_car_action)
	MSTheme.press_feedback(_cta)
	var cta_row := HBoxContainer.new()
	cta_row.name = "BuyRow"
	cta_row.alignment = BoxContainer.ALIGNMENT_END
	cta_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cb: float = -(ins.w + MARGIN_PX)
	_place(cta_row, 0.0, 1.0, 1.0, 1.0, ins.x + MARGIN_PX, cb - h, -(ins.z + MARGIN_PX), cb)
	cta_row.add_child(_cta)


## Moves to another screen. Only that screen's parts show; the 3D camera refits to the new free rect.
func go_screen(screen: String, animate: bool = true) -> void:
	if not SCREENS.has(screen):
		return
	var changed: bool = screen != _screen
	if changed and screen == "inspect":
		_before_inspect = _screen
	_screen = screen
	for v: String in _views:
		(_views[v] as Button).visible = (v in ["rear", "top"]) if screen == "inspect" else (v in VIEWS)
	var sub: bool = screen == "modify" or screen in PAGES
	var named: bool = screen == "garage" or screen == "upgrades" or screen == "purchase"
	if _head != null:
		_head.visible = named
	if _panel != null:
		_panel.visible = sub
		_panel_title.text = GarageText.t(str(SCREEN_TITLE_KEYS.get(screen, ""))) if sub else ""
	if _entries != null:
		_entries.visible = screen == "garage"
	var strip: Control = find_child("Collection", false, false) as Control
	if strip != null:
		strip.visible = screen == "collection"
	for k: String in _pages:
		(_pages[k] as Control).visible = k == screen
	for k: String in PAGES:
		if _tabs.has(k):
			(_tabs[k] as Button).button_pressed = k == screen
	if _scrims.has("left"):
		(_scrims["left"] as Control).visible = named
		(_scrims["right"] as Control).visible = sub
		(_scrims["bottom"] as Control).visible = screen == "garage" or screen == "collection"
	_style_car_action()
	if _chip_box != null:
		_chip_box.visible = screen != "purchase"  # the pill carries the status there
	if not _state.is_empty():
		_refresh_car(_state)
	_fit_stat_labels.call_deferred()  # the head's width differs per screen
	_fit_page_scroll.call_deferred()
	if changed and animate and is_inside_tree():
		var target: Control = _panel if sub else (_entries if screen == "garage" else null)
		if target != null:
			if _fade_tw != null and _fade_tw.is_valid():
				_fade_tw.kill()
			target.modulate.a = 0.0
			_fade_tw = create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_fade_tw.tween_property(target, "modulate:a", 1.0, MSTheme.MOTION_ENTER_S)
	if is_inside_tree() and (screen == "garage" or screen == "collection"):
		if not get_tree().process_frame.is_connected(_show_current_card):
			get_tree().process_frame.connect(_show_current_card, CONNECT_ONE_SHOT)  # the rail lays out first, then it scrolls to the shown car
	if changed and (screen == "upgrades" or _screen_was == "upgrades"):
		preview_requested.emit(_first_open_part() if screen == "upgrades" else "")  # the first part's gain shows at once
	_screen_was = screen
	if changed:
		screen_changed.emit(screen)
		_refit_camera()


## Phone: the page area is 4 upgrade rows tall; a taller page (paint: swatches plus the FINISH row) gets the room the
## screen has below the panel head, and only scrolls when even that is not enough. The FINISH row was cut off below 524 px.
func _fit_page_scroll() -> void:
	var sc: ScrollContainer = find_child("PageScroll", true, false) as ScrollContainer
	var page: Control = _pages.get(_screen) as Control
	if sc == null or page == null or _panel == null or not is_inside_tree():
		return
	var col: Control = sc.get_parent() as Control
	sc.custom_minimum_size.y = PAGE_H_PHONE
	var others: float = col.get_combined_minimum_size().y - PAGE_H_PHONE
	var room: float = size.y - _panel.position.y - others - MSTheme.safe_insets().w - float(MSTheme.px(MSTheme.SP_L))
	sc.custom_minimum_size.y = clampf(page.get_combined_minimum_size().y, PAGE_H_PHONE, maxf(PAGE_H_PHONE, room))


## First upgrade row that is not maxed: its gain is what the stat bars preview on entering the upgrades screen.
func _first_open_part() -> String:
	var guided: String = guided_part()  # the lit row's gain, not another row's
	if guided != "":
		return guided
	var costs: Dictionary = _state.get("costs", {})
	for part: String in PART_KEYS:
		if int(costs.get(part, -1)) >= 0:
			return part
	return ""


func get_screen() -> String:
	return _screen


## BACK: up to the parent screen; on the root the garage itself closes (back_pressed).
func back_screen() -> void:
	if _screen == "inspect":
		go_screen(_before_inspect)
	elif SCREEN_PARENT.has(_screen):
		go_screen(str(SCREEN_PARENT[_screen]))
	else:
		back_pressed.emit()


func _on_back() -> void:
	back_screen()


## The garage root keeps the last camera view and refits it; ask it to fit the car in the new free rect.
func _refit_camera() -> void:
	if _garage != null and _garage.has_method("_refit"):
		_garage.call("_refit")


## BUY / SELECT is a quiet row in the root and the one gold action on the purchase screen.
func _style_car_action() -> void:
	if _car_action == null:
		return
	if _screen == "purchase":
		_car_action.theme_type_variation = &"PrimaryButton"
		for st: String in ["normal", "hover", "pressed"]:
			_car_action.remove_theme_stylebox_override(st)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			_car_action.add_theme_color_override(c, MSTheme.ACCENT_INK)
		var dis: StyleBoxFlat = (MSTheme.build().get_stylebox("normal", &"PrimaryButton") as StyleBoxFlat).duplicate() as StyleBoxFlat
		dis.bg_color = Color(MSTheme.GRAPHITE, 0.55)
		dis.border_color = Color(MSTheme.ACCENT, 0.45)  # rep lock: the outline, dimmed
		_car_action.add_theme_stylebox_override("disabled", dis)
		_car_action.add_theme_color_override("font_disabled_color", Color(MSTheme.PEARL, 0.6))
	else:
		_car_action.theme_type_variation = &"PrimaryButton"  # the same shape, outlined: RACE beside it is the one filled button (2026-12-14)
		for st: String in ["normal", "hover", "pressed"]:
			var line: StyleBoxFlat = (MSTheme.build().get_stylebox("normal", &"PrimaryButton") as StyleBoxFlat).duplicate() as StyleBoxFlat
			line.bg_color = {"normal": Color(0.02, 0.022, 0.026, 0.72), "hover": Color(0.12, 0.14, 0.03, 0.85), "pressed": Color(0.22, 0.27, 0.05, 0.9)}[st]
			line.border_color = MSTheme.ACCENT
			line.set_border_width_all(2)
			_car_action.add_theme_stylebox_override(st, line)
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			_car_action.add_theme_color_override(c, MSTheme.PEARL)


## Underlined tab: icon + label, quiet until active (red underline, set by _show_page).
func _tab_button(key: String) -> Button:
	var h: float = maxf(MSTheme.px(56.0), MSTheme.button_h())
	var b: Button = _button(key, Vector2(0.0, h))
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fh: int = MSTheme.font_px(MSTheme.px(17 if MSTheme.phone else 16))
	b.add_theme_font_override("font", MSTheme.font("bold"))
	b.add_theme_font_size_override("font_size", fh)
	b.add_theme_constant_override("h_separation", MSTheme.px(8))
	_style_tab(b, h, float(fh), false, true)
	return b


## Texture for Button.icon: the checkered flag from ui_icon.gd, or a line icon rasterised here.
func _icon_tex(kind: String, px: int) -> Texture2D:
	if kind == "flag":
		return ICON.texture("flag", px, MSTheme.ACCENT_INK)
	return _line_icon_texture(kind, px)


## The line icon of ui_icon.gd as a pearl texture (Button.icon and the part rows take it). The "nitro" part is the canister.
static func _line_icon_texture(kind: String, px: int) -> ImageTexture:
	return ICON.texture("bottle" if kind == "nitro" else kind, px, MSTheme.PEARL)


## The free swatches, then the colours of the paint packs the player bought (IAPService).
func _paints() -> Array[Color]:
	var out: Array[Color] = [_factory_paint]  # the first chip is always the maker's colour: it can be chosen again
	out.append_array(PAINTS)
	out.append_array(IAPService.extra_paints())
	return out


func _build_paint_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", MSTheme.GRID_PX * (1 if MSTheme.phone else 2))  # phone: 3 swatch rows and two strips fill PAGE_H_PHONE exactly
	var cap: Label = _keyed_label("garage.color_pick", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	cap.visible = not MSTheme.phone  # captions go on the phone: the swatches and strips are self-evident and the panel is short
	page.add_child(cap)
	var grid := GridContainer.new()
	grid.columns = 4 if MSTheme.phone else SWATCH_COLS_DESKTOP
	grid.add_theme_constant_override("h_separation", MSTheme.GRID_PX)
	grid.add_theme_constant_override("v_separation", MSTheme.GRID_PX)
	var first: bool = true
	for c: Color in _paints():
		var b: Button = _swatch(c, first)
		first = false
		grid.add_child(b)
		_swatch_buttons.append(b)
	page.add_child(grid)
	_hue_strip = GradientStrip.new()
	_hue_strip.mode = "hue"
	_hue_strip.changed.connect(_on_hue_changed)
	_hue_strip.released.connect(_on_strip_released)
	_strip_row_with_caption(page, "garage.hue_only", _hue_strip)
	_hue_strip.get_parent().visible = false  # the free sliders are replaced by the finish choice (kept as the paint code's handles)
	_value_strip = GradientStrip.new()
	_value_strip.mode = "value"
	_value_strip.changed.connect(_on_value_changed)
	_value_strip.released.connect(_on_strip_released)
	_strip_row_with_caption(page, "garage.value_only", _value_strip)
	_value_strip.get_parent().visible = false
	page.add_child(_keyed_label("garage.finish", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL))
	var fin_row := HBoxContainer.new()
	fin_row.name = "Finish"
	fin_row.add_theme_constant_override("separation", MSTheme.GRID_PX)
	for f: String in CarMaterials.FINISHES:
		var fb: Button = _button("garage.finish_" + f, Vector2(0.0, maxf(MSTheme.px(56.0), MSTheme.button_h() if MSTheme.phone else MSTheme.button_h() * 0.7)))
		fb.name = "Finish_" + f
		fb.theme_type_variation = &"GhostButton"
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size.x = MSTheme.button_h() if MSTheme.phone else 0.0
		fb.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL)))
		fb.pressed.connect(func() -> void: finish_pressed.emit(f))
		fin_row.add_child(fb)
		_finish_buttons[f] = fb
	page.add_child(fin_row)
	return page


## Caption and gradient strip: stacked on desktop, side by side on the phone (the fixed page height has no row for a
## caption, and the reviewers missed the HUE and BRIGHTNESS words when they were dropped).
func _strip_row_with_caption(page: Container, key: String, strip: Control) -> void:
	var cap: Label = _keyed_label(key, "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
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


## Rim colour dots: a dot with its name; the chosen one is ringed and its name turns pearl.
func _build_rims_page() -> Control:
	var page := GridContainer.new()
	page.columns = 2
	page.add_theme_constant_override("h_separation", MSTheme.GRID_PX if MSTheme.phone else MSTheme.GRID_PX * 2)
	page.add_theme_constant_override("v_separation", MSTheme.GRID_PX if MSTheme.phone else MSTheme.GRID_PX * 2)
	for i: int in RIM_KEYS.size():
		var b: Button = _button(RIM_KEYS[i], Vector2(0.0 if MSTheme.phone else MSTheme.px(190.0), maxf(maxf(_touch_h() * 0.75, MSTheme.button_h()), float(MSTheme.px(84)))))
		b.theme_type_variation = &"GhostButton"
		b.icon = _disc(MSTheme.px(72), RIM_COLOURS[i], false)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("h_separation", MSTheme.px(10))
		b.add_theme_font_override("font", MSTheme.font("tracked"))
		b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.expand_icon = false
		b.pressed.connect(func() -> void: rim_pressed.emit(_rim_colours[i]))
		page.add_child(b)
		_rim_buttons.append(b)
	return page


## The four upgrades as a vertical list: rows divided by hairlines, no cards.
func _build_upgrades_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	for part: String in PARTS:
		page.add_child(_upgrade_card(part))
	return page


## One part per row, the whole row is BUY (a touch target far above 44 pt): icon, name and level pips, the price in
## gold and the BUY call to action. The guided part's row carries a red edge. A hairline closes the row.
func _upgrade_card(part: String) -> Button:
	var card := Button.new()
	card.name = "Upgrade_" + part
	card.focus_mode = Control.FOCUS_ALL
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0.0, maxf(_touch_h(), (PAGE_H_PHONE / 4.0) if MSTheme.phone else float(MSTheme.px(92))))
	card.add_theme_stylebox_override("normal", _plain(Color(0, 0, 0, 0)))
	card.add_theme_stylebox_override("hover", _plain(MSTheme.tint(MSTheme.PEARL, 0.06)))
	card.add_theme_stylebox_override("pressed", _plain(MSTheme.tint(MSTheme.PEARL, 0.11)))
	card.add_theme_stylebox_override("disabled", _plain(Color(0, 0, 0, 0)))
	MSTheme.press_feedback(card)
	var rule := _rule()  # the hairline under the row
	rule.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	rule.offset_top = -1.0
	card.add_child(rule)
	var edge := ColorRect.new()  # the guided row's red edge
	edge.name = "Edge"
	edge.color = MSTheme.ACCENT
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.anchor_bottom = 1.0
	edge.offset_right = 4.0
	edge.offset_top = float(MSTheme.px(10))
	edge.offset_bottom = -float(MSTheme.px(10))
	edge.visible = false
	card.add_child(edge)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", MSTheme.px(14))
	m.add_theme_constant_override("margin_right", MSTheme.px(6))
	m.add_theme_constant_override("margin_top", MSTheme.px(6))
	m.add_theme_constant_override("margin_bottom", MSTheme.px(6))
	card.add_child(m)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", MSTheme.px(12))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(line)
	var icon := TextureRect.new()
	var icon_px: int = MSTheme.px(30)
	icon.texture = _line_icon_texture(part, icon_px * 2)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_px, icon_px)
	icon.modulate = MSTheme.TITANIUM
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", MSTheme.px(4))
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(mid)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", MSTheme.px(8))
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var part_name: Label = _keyed_label(PART_KEYS[part], "bold", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.PEARL)
	part_name.clip_text = true  # a long ES/CA part name ends in an ellipsis instead of widening the row past the panel
	part_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	part_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	part_name.resized.connect(_fit_part_name.bind(part_name))
	name_row.add_child(part_name)
	var badge := Panel.new()  # first-upgrade tutorial: an Acid Lime bar in front of the name of the lit row (phone)
	badge.custom_minimum_size = Vector2(float(MSTheme.px(5)), float(MSTheme.px(24)))
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _plain(MSTheme.ACCENT))
	badge.visible = false
	name_row.add_child(badge)
	name_row.move_child(badge, 0)  # left of the name, aligned with it: beside the price it read as a stray "\"
	mid.add_child(name_row)
	var lvl_row := HBoxContainer.new()
	lvl_row.add_theme_constant_override("separation", MSTheme.px(8))
	lvl_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(lvl_row)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", maxi(3, MSTheme.px(4)))
	pips.custom_minimum_size = Vector2(float(MSTheme.px(96)), 0.0)  # was 150: with it the row was wider than the panel and the price/BUY pill clipped (1334x750 TR)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pip_list: Array = []
	for i: int in GameState.MAX_UPGRADE_LEVEL:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(0.0, float(MSTheme.px(14)))
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
		pip_list.append(pip)
	lvl_row.add_child(pips)
	var lvl_label := MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
	lvl_row.add_child(lvl_label)
	var delta := MSTheme.make_label("", "digits", MSTheme.px(16), MSTheme.GO)
	delta.visible = not MSTheme.phone  # the phone row has no line to spare: the gain shows on the stat bars
	mid.add_child(delta)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", MSTheme.px(2))
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(right)
	var price := MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.GOLD)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(price)
	var cta := MSTheme.make_label("", "bold", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.PEARL)
	cta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pill := PanelContainer.new()  # the buy target is button-shaped: a gold-edged pill under the price
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb: StyleBoxFlat = MSTheme.box(MSTheme.tint(MSTheme.ACCENT, 0.14), MSTheme.ACCENT, 2)
	psb.set_corner_radius_all(MSTheme.px(10))
	psb.content_margin_left = float(MSTheme.px(14))
	psb.content_margin_right = float(MSTheme.px(14))
	psb.content_margin_top = float(MSTheme.px(4))
	psb.content_margin_bottom = float(MSTheme.px(4))
	pill.add_theme_stylebox_override("panel", psb)
	pill.add_child(cta)
	right.add_child(pill)
	card.pressed.connect(_on_buy_pressed.bind(part))
	card.mouse_entered.connect(func() -> void: preview_requested.emit(part))
	card.button_down.connect(func() -> void: preview_requested.emit(part))
	card.mouse_exited.connect(func() -> void: preview_requested.emit(""))  ## the gain leaves with the pointer
	_rows[part] = {"pips": pip_list, "price": price, "buy": card, "delta": delta, "level": lvl_label, "cta": cta, "icon": icon, "badge": badge, "edge": edge, "name": part_name}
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
	var csb: StyleBoxFlat = MSTheme.box(MSTheme.tint(MSTheme.GRAPHITE_2, 0.98), MSTheme.BORDER, 1)
	csb.content_margin_left = float(MSTheme.px(MSTheme.SP_XL))
	csb.content_margin_right = float(MSTheme.px(MSTheme.SP_XL))
	csb.content_margin_top = float(MSTheme.px(MSTheme.SP_L))
	csb.content_margin_bottom = float(MSTheme.px(MSTheme.SP_XL))
	card.add_theme_stylebox_override("panel", csb)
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
	var head := HBoxContainer.new()  # the one red accent: a slanted tick before the caption
	head.add_theme_constant_override("separation", MSTheme.GRID_PX)
	head.add_child(ICON.new("slashes", float(MSTheme.px(18)) * 0.9, MSTheme.TITANIUM))
	head.add_child(_keyed_label("garage.confirm_title", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL))
	col.add_child(head)
	_confirm_item = MSTheme.make_label("", "display", MSTheme.px(MSTheme.TYPE_TITLE + 4), MSTheme.PEARL)
	col.add_child(_confirm_item)
	_confirm_brand = BrandBadge.new(MSTheme.px(44), MSTheme.px(16), MSTheme.px(26), false)
	_confirm_brand.visible = false
	col.add_child(_confirm_brand)
	col.add_child(_rule())
	var price_row := HBoxContainer.new()
	price_row.add_child(_keyed_label("garage.price", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL))
	price_row.add_child(_spacer())
	_confirm_price = MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_TITLE - 8), MSTheme.GOLD)
	price_row.add_child(_confirm_price)
	col.add_child(price_row)
	var balance_row := HBoxContainer.new()
	balance_row.add_child(_keyed_label("garage.confirm_balance", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL))
	balance_row.add_child(_spacer())
	_confirm_balance = MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_TITLE - 8), MSTheme.PEARL)
	balance_row.add_child(_confirm_balance)
	col.add_child(balance_row)
	_confirm_rating = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.GO)
	col.add_child(_confirm_rating)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	col.add_child(buttons)
	_confirm_cancel = _button("garage.confirm_cancel", Vector2(MSTheme.px(220.0), _touch_h()))
	_confirm_cancel.name = "ConfirmCancel"
	_confirm_cancel.theme_type_variation = &"GhostButton"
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

## "RATING 412 -> 488": the class rating of the car the player drives now against the car (or the upgrade level) he is buying.
func _rating_change(kind: String, part: String) -> String:
	var id: String = str(_state.get("car_id", ""))
	var now: int
	var then: int
	if kind == "upgrade":
		var lv: Dictionary = _state.get("levels", {})
		now = CarCatalog.rating(id, lv)
		then = CarCatalog.rating(id, GarageStats.next_levels(lv, part))
	else:
		now = CarCatalog.rating(GameState.get_selected_car())
		then = CarCatalog.rating(id)
	return I18n.t("garage.rating_change") % [now, then] if now > 0 and then > 0 else ""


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
	_confirm_rating.text = _rating_change(kind, part)
	_confirm_rating.visible = _confirm_rating.text != ""
	_confirm_balance.text = RaceHUD.money(cash - cost)
	_return_focus = get_viewport().gui_get_focus_owner()
	_confirm.visible = true
	_confirm.modulate.a = 0.0  # fade in over MOTION_ENTER_S, expo ease-out
	var tw: Tween = _confirm.create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(_confirm, "modulate:a", 1.0, MSTheme.MOTION_ENTER_S)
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
	if _screen == "inspect" and event.is_action_pressed("ui_cancel"):
		back_screen()
		get_viewport().set_input_as_handled()
	elif confirm_open() and event.is_action_pressed("ui_cancel"):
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


## Jumps straight to a card's car. (Stepping there built every car in between in one frame: a tap ten cards away froze.)
func _jump_to(id: String) -> void:
	if id == str(_state.get("car_id", "")):
		return
	car_picked.emit(id)
	_after_pick.call_deferred()


## A car picked in the collection that the player does not own opens its purchase screen.
func _after_pick() -> void:
	if _screen == "collection" and not bool(_state.get("owned", true)):
		go_screen("purchase")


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
	var rep: String = RaceHUD.group_int(int(state.get("rep", GameState.get_rep())))
	_rep_value.text = rep.replace(" ", ".") if Settings.language == "tr" else rep  # grouped as the cash beside it (RaceHUD.money)
	_refresh_stats(state)
	_refresh_parts(state)
	_refresh_strip(state)
	var paint: Color = state.get("paint", Color.WHITE)
	_factory_paint = state.get("factory_paint", _factory_paint)
	if not _swatch_buttons.is_empty():
		var fdot: Panel = _swatch_buttons[0].get_node("Dot") as Panel
		(fdot.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = _factory_paint
		fdot.queue_redraw()
	_sync_strips(paint)
	_sync_swatches(paint)
	_sync_finish(str(state.get("finish", "gloss")))
	var rim: Color = state.get("rim", Color.WHITE)
	var shown_id := str(state.get("car_id", ""))
	var changed_car := _rim_car_id != shown_id
	if changed_car:
		_rim_car_id = shown_id
		_rim_colours[1] = CarBrands.default_rim(shown_id)
		_rim_tex = []  # Never show the previous model while its replacement renders.
	for i: int in _rim_buttons.size():
		var rb: Button = _rim_buttons[i]
		var on: bool = _same_colour(_rim_colours[i], rim)
		rb.disabled = false
		if changed_car or not rb.has_meta("on") or bool(rb.get_meta("on")) != on:  # the stand-in dot is rebuilt only when the selection moves
			rb.set_meta("on", on)
			if _rim_tex.is_empty():
				rb.icon = _disc(MSTheme.px(72), _rim_colours[i], false)
		if on:  # the one selected state: a 4 px lime bar on the left, the label in lime, on the dark plate
			rb.add_theme_stylebox_override("normal", _selected_box())
			rb.add_theme_stylebox_override("hover", _selected_box())
		else:
			rb.remove_theme_stylebox_override("normal")
			rb.remove_theme_stylebox_override("hover")
		var ink: Color = MSTheme.ACCENT if on else MSTheme.TITANIUM
		for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			rb.add_theme_color_override(c, ink)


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
	_class_badge.scale = Vector2(1.2, 1.2)
	var targets: Dictionary = {}
	for s: String in STATS:
		targets[s] = float((_prev_stat[s] as Array)[0]) if _prev_stat.has(s) else (_bars[s] as ProgressBar).value  # the bar may still be gliding from the last car
		(_bars[s] as ProgressBar).value = 0.0
	_select_tw = create_tween().set_parallel(true)
	_select_tw.tween_property(_brand, "modulate:a", 1.0, SELECT_FADE_S).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_select_tw.tween_property(_class_badge, "scale", Vector2.ONE, SELECT_POP_S).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var i: int = 0
	for s: String in STATS:
		_select_tw.tween_property(_bars[s] as ProgressBar, "value", float(targets[s]), SELECT_BAR_S) \
			.set_delay(SELECT_BAR_STAGGER * float(i)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		i += 1


func set_active_page(page: String) -> void:
	go_screen(page)


func get_page_visible(page: String) -> bool:
	return _pages.has(page) and (_pages[page] as Control).visible


## Rebuilds every visible string in the current language.
func apply_language() -> void:
	for pair: Variant in _keyed:
		var node: Node = pair[0]
		var key: String = pair[1]
		var prefix: String = str(pair[2])
		if node is Label:
			(node as Label).text = GarageText.t(key)
		elif node is Button:
			(node as Button).text = prefix + GarageText.t(key) + (str(pair[3]) if (pair as Array).size() > 3 else "")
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
	if MSTheme.phone:
		_shrink_to_fit(_car_class, MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.px(left_w()) - float(MSTheme.px(20)))
	var sp: CarSpec = _spec_of(id)
	_spec_row.text = ""
	if sp != null:
		var format := "%d HP  ·  %d Nm\n%d kg  ·  %s" if MSTheme.phone else "%d HP · %d Nm · %d kg · %s"
		_spec_row.text = format % [SpecSheet.peak_hp(sp), roundi(sp.peak_torque_nm), roundi(sp.mass_kg), sp.drivetrain()]
	if not MSTheme.phone:
		_shrink_to_fit(_spec_row, MSTheme.px(16), MSTheme.px(left_w()) - 16.0)
	_spec_line.text = str(state.get("spec_line", "")).replace("  ·  ", " · ")  # tight dots: the wide ones wrapped "· V8" onto a line of its own
	_shrink_to_fit(_spec_line, MSTheme.px(20), MSTheme.px(left_w()) - 2.0)  # and one line on the narrow column too
	_tagline.text = str(state.get("tagline", ""))
	_tagline.visible = false  # the maker tagline under the model replaces this line (the car.<id>.tag text stays in I18n)
	_spec_line.visible = false  # V2: the detailed spec line is not on the hero screen
	_hint.visible = _spec_line.text == "" and not MSTheme.phone  # the spec line takes the hint's row: the stat block must stay clear of the car strip
	_class_badge.text = str(CLASS_LETTER.get(str(state.get("class", "street")), "S"))
	var status: Array = _status(id, false)
	var ink: Color = status[1] as Color
	_chip.text = str(status[0])
	_chip.add_theme_color_override("font_color", ink)
	_shrink_to_fit(_car_name, MSTheme.px(MSTheme.TYPE_DISPLAY - (8 if MSTheme.phone else 6)), MSTheme.px(left_w()))
	var many: bool = int(state.get("car_count", 1)) > 1
	_car_prev.disabled = not many
	_car_next.disabled = not many
	if bool(state.get("selected", true)):
		_car_action.text = GarageText.t("garage.car_selected")
		_car_action.disabled = true
	elif bool(state.get("owned", true)):
		_car_action.text = GarageText.t("garage.car_select")
		_car_action.disabled = false
	elif str(state.get("block", "")) == "rep":
		_car_action.text = GarageText.t("garage.car_rep_need" if _screen == "purchase" else "garage.car_rep") % int(state.get("rep_needed", 0))
		_car_action.disabled = true
	else:
		_car_action.text = GarageText.t("garage.car_buy") % RaceHUD.money(int(state.get("price", 0)))
		_car_action.disabled = false  ## short cash: pressing it shows the message
	_fit_button_text(_car_action, MSTheme.font_px(MSTheme.px(MSTheme.TYPE_LABEL + 2)))
	# A disabled action (already selected, locked by rep) only repeats the status chip: hide it instead of a grey slab.
	_car_action.visible = not _car_action.disabled and _screen != "purchase"
	if _cta != null:  # the buy screen's own call to action, bottom-right: price, or the rep requirement as a disabled pill
		_cta.visible = _screen == "purchase" and not bool(state.get("owned", true))
		_cta.text = _car_action.text
		_cta.disabled = _car_action.disabled
		_fit_button_text(_cta, MSTheme.px(MSTheme.TYPE_HEADING))
	if _screen == "purchase" and bool(state.get("owned", true)):
		go_screen("collection")  # bought: back to the collection


## Stat bars and the numbers beside them. The bar is the 0..1 value; the number is the real unit (see GarageStats).
func _refresh_stats(state: Dictionary) -> void:
	var stats: Dictionary = state.get("stats", {})
	var preview: Dictionary = state.get("preview", {})
	var preview_raw: Dictionary = state.get("preview_values", {})
	var raw: Dictionary = _raw_values(state)
	for s: String in STATS:
		var now: float = float(stats.get(s, 0.0))
		var ghost: ProgressBar = _ghosts[s]
		var raw_now: float = float(raw.get(s, 0.0))
		var shown_before: Variant = _prev_stat.get(s)  # [bar, raw] last shown
		_prev_stat[s] = [now, raw_now]
		if shown_before != null and is_inside_tree() and not MSTheme._still() and absf(raw_now - float(shown_before[1])) > 0.0001:
			_count_stat(s, float(shown_before[0]), now, float(shown_before[1]), raw_now)  # bought or changed: bar grows and the number counts up
		else:
			(_bars[s] as ProgressBar).value = now
		var gained: bool = preview.has(s)
		ghost.value = float(preview.get(s, now))
		ghost.add_theme_stylebox_override("fill", _gain_fill(gained))
		var vl: Label = _stat_values[s] as Label
		var up: bool = gained and preview_raw.has(s) and float(preview_raw.get(s, 0.0)) - raw_now > 0.0001
		if not _stat_tweens.has(s) or not (_stat_tweens[s] as Tween).is_running():
			vl.text = ("→" + _fmt(s, float(preview_raw.get(s, 0.0)))) if up else _fmt(s, raw_now)  # "352→356": the upgrade's gain
		vl.add_theme_color_override("font_color", MSTheme.GO if up else MSTheme.PEARL)
		var d: Label = _stat_deltas[s]
		# the number's own gain (a bar is no longer value / full): nothing when the number does not move
		var gain: float = float(preview_raw.get(s, 0.0)) - float(raw.get(s, 0.0))
		d.text = ""
	_fit_stat_labels.call_deferred()


## The stat name (MAKS. HIZ, TOP SPEED, MANEIG) shares its row with the value and the "→356" gain: when the row has less room
## than the word, the word shrinks instead of being cut off.
func _fit_stat_labels() -> void:
	for s: String in STATS:
		var lab: Label = _stat_labels.get(s) as Label
		if lab == null or not is_instance_valid(lab) or lab.size.x <= 0.0:
			continue
		if not lab.has_meta("base_px"):
			lab.set_meta("base_px", lab.get_theme_font_size("font_size"))
		var base: int = int(lab.get_meta("base_px"))
		var font: Font = lab.get_theme_font("font")
		var px: int = base
		while px > int(base * 0.55) and font.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > lab.size.x:
			px -= 1
		if lab.get_theme_font_size("font_size") != px:
			lab.add_theme_font_size_override("font_size", px)


## Bar and number glide from the old to the new value (the purchase beat: ~0.5 s, expo ease-out).
func _count_stat(s: String, bar_from: float, bar_to: float, raw_from: float, raw_to: float) -> void:
	if _stat_tweens.has(s) and (_stat_tweens[s] as Tween).is_valid():
		(_stat_tweens[s] as Tween).kill()
	var tw: Tween = create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_stat_tweens[s] = tw
	var bar: ProgressBar = _bars[s] as ProgressBar
	var lab: Label = _stat_values[s] as Label
	tw.tween_method(func(t: float) -> void:
		bar.value = lerpf(bar_from, bar_to, t)
		lab.text = _fmt(s, lerpf(raw_from, raw_to, t)), 0.0, 1.0, 0.55)


func _refresh_parts(state: Dictionary) -> void:
	var levels: Dictionary = state.get("levels", {})
	var costs: Dictionary = state.get("costs", {})
	var afford: Dictionary = state.get("can_afford", {})
	var guided: String = guided_part()
	for part: String in PARTS:
		var row: Dictionary = _rows[part]
		var lit: bool = part == guided
		# the lit row carries the red edge everywhere; on the phone also a red tick beside the name (reserved in every row so the names line up)
		(row["edge"] as Control).visible = lit
		(row["badge"] as Control).visible = MSTheme.phone
		(row["badge"] as CanvasItem).modulate.a = 1.0 if lit else 0.0
		(row["icon"] as CanvasItem).modulate = MSTheme.PEARL if lit else MSTheme.TITANIUM
		_fit_part_name(row["name"] as Label)
		var lvl: int = int(levels.get(part, 0))
		var pips: Array = row["pips"]
		for i: int in pips.size():
			(pips[i] as Panel).add_theme_stylebox_override("panel", _pip_on(lit) if i < lvl else _pip_off(lit))
		(row["level"] as Label).text = "%d/%d" % [lvl, pips.size()]
		var price: Label = row["price"]
		var buy: Button = row["buy"]
		var delta: Label = row["delta"]
		var cta: Label = row["cta"]
		var cost: int = int(costs.get(part, -1))
		if cost < 0:
			price.text = I18n.t("garage.max")
			price.add_theme_color_override("font_color", MSTheme.TITANIUM)
			buy.disabled = true
			cta.text = ""
			delta.text = ""
		else:
			price.text = RaceHUD.money(cost)
			buy.disabled = false
			cta.text = GarageText.t("garage.buy")
			cta.add_theme_color_override("font_color", MSTheme.ACCENT_INK if lit else MSTheme.PEARL)
			price.add_theme_color_override("font_color", MSTheme.GOLD if bool(afford.get(part, true)) else MSTheme.DANGER)
			delta.text = _part_delta(part, state)
		var pill: PanelContainer = cta.get_parent() as PanelContainer
		pill.visible = cta.text != ""
		(pill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = MSTheme.ACCENT if lit else MSTheme.tint(MSTheme.ACCENT, 0.14)  # the first upgrade: the one solid BUY


## A part name (NEUMÁTICOS, PNEUMÀTICS) shrinks to the width its row gives it (ellipsis only below 60 %), so the price and BUY keep theirs.
func _fit_part_name(lab: Label) -> void:
	if not lab.has_meta("base_px"):
		lab.set_meta("base_px", lab.get_theme_font_size("font_size"))
	_shrink_to_fit(lab, int(lab.get_meta("base_px")), lab.size.x)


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
			tr.texture = _thumb(id)


## Rail items: the current car has the red underline, a bright thumbnail and a pearl name; the others sit back. State is
## SELECTED, OWNED, LOCKED or the price.
func _refresh_strip(state: Dictionary) -> void:
	var cur: String = str(state.get("car_id", ""))
	for id: String in _strip_ids:
		var c: Dictionary = _cards[id]
		var b: Button = c["button"]
		var current: bool = id == cur
		if current:  # unmistakable: an accent outline round the shown car's card
			var cur_sb: StyleBoxFlat = MSTheme.box(MSTheme.tint(MSTheme.ACCENT, 0.12), MSTheme.ACCENT, 3)
			cur_sb.content_margin_left = 0.0
			cur_sb.content_margin_right = 0.0
			b.add_theme_stylebox_override("normal", cur_sb)
		else:
			b.add_theme_stylebox_override("normal", _plain(Color(0, 0, 0, 0)))
		b.add_theme_stylebox_override("hover", _plain(MSTheme.tint(MSTheme.PEARL, 0.06)))
		b.add_theme_stylebox_override("pressed", _plain(MSTheme.tint(MSTheme.PEARL, 0.1)))
		(c["mark"] as Control).visible = current
		(c["name"] as Label).add_theme_color_override("font_color", MSTheme.PEARL if current else MSTheme.TITANIUM)
		var thumb: Control = b.get_node_or_null("Thumb") as Control
		if thumb != null:  # the thumbnail is the maker's livery: a car the player repainted shows its paint
			var tint: Color = _paint_tint(BrandPaint.for_car(id)) if GameState.has_chosen_paint(id) else Color.WHITE
			thumb.modulate = tint if current else Color(tint.r * 0.62, tint.g * 0.62, tint.b * 0.62, tint.a)
		var status: Array = _card_status(id)
		var lab: Label = c["state"]
		lab.text = str(status[0])
		lab.add_theme_color_override("font_color", status[1] as Color)
		var tick: Control = c["tick"]
		tick.visible = str(status[3]) != ""
		if tick.visible:
			tick.set("kind", str(status[3]))
			tick.call("set_colour", status[1] as Color)
	if _collection_count != null:  # how much of the garage is the player's, at a glance
		var owned: int = 0
		for id: String in _strip_ids:
			if GameState.has_car(id):
				owned += 1
		_collection_count.text = "%d / %d" % [owned, _strip_ids.size()]
	_show_current_card.call_deferred()


## [text, colour, ticked, icon kind] for a rail item: an owned car says "Sahip" in green, the selected car says "Seçili"
## in pearl (both with a tick); a locked car carries the lock icon; a price shows alone. Real data only.
func _card_status(id: String) -> Array:
	if GameState.get_selected_car() == id:
		return [I18n.t("garage.card_selected"), MSTheme.PEARL, true, "check"]
	if GameState.has_car(id):
		return [I18n.t("garage.card_owned"), MSTheme.GO, true, "check"]
	var s: Array = _status(id, true)
	var locked: bool = (s[1] as Color) != MSTheme.GOLD
	return [s[0], s[1], false, "lock" if locked else ""]


## [text, colour] for the chip (long: LOCKED with the rep needed) or a card (short: LOCKED). Real data only.
func _status(id: String, short: bool) -> Array:
	if GameState.get_selected_car() == id:
		return [I18n.t("garage.chip_selected"), MSTheme.PEARL]
	if GameState.has_car(id):
		return [I18n.t("garage.chip_owned"), MSTheme.GO]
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
	if part == "engine" or part == "weight":  # the numbers the player feels: "0-100 4.8→4.5 S"
		return "0-100 %s→%s %s" % [_fmt("accel", float(now["accel"])), _fmt("accel", float(nxt["accel"])), GarageText.t("garage.unit_s")]
	var gain: float = float(nxt[stat]) - float(now[stat])
	return "+%s %s" % [_fmt(stat, gain), GarageText.t(STAT_UNIT_KEYS[stat])]


func _raw_values(state: Dictionary) -> Dictionary:
	var spec: CarSpec = _spec_of(str(state.get("car_id", "")))
	return GarageStats.values(spec, state.get("levels", {})) if spec != null else {}


func _spec_of(id: String) -> CarSpec:
	if not CarCatalog.is_available(id):
		return null
	return load(CarCatalog.spec_path(id)) as CarSpec


## Number in the stat's unit: km/h whole, the rest one decimal (two for grip), in the language's decimal mark.
func _fmt(s: String, v: float) -> String:
	if s == "speed" or s == "nitro":
		return "%d" % roundi(v)
	if s == "accel":  # the bar's value is an average acceleration; the number beside it is the 0-100 km/h time
		return I18n.decimal(GarageStats.KMH_100 / maxf(v, 0.01), 1)
	return I18n.decimal(v, 2 if s == "handling" else 1)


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
func _sync_finish(finish: String) -> void:
	for f: String in _finish_buttons:
		var b: Button = _finish_buttons[f]
		var on: bool = f == finish
		if on:
			b.add_theme_stylebox_override("normal", _selected_box())
			b.add_theme_stylebox_override("hover", _selected_box())
		else:
			b.remove_theme_stylebox_override("normal")
			b.remove_theme_stylebox_override("hover")
		for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, MSTheme.ACCENT if on else MSTheme.TITANIUM)


## Saved colours are 8-bit hex, so a rim kept as 0.314 comes back as 0.3137: compare what the player sees.
static func _same_colour(a: Color, b: Color) -> bool:
	return a.to_html(false) == b.to_html(false)


func _sync_swatches(paint: Color) -> void:
	var paints: Array[Color] = _paints()
	var marked: bool = false
	for i: int in _swatch_buttons.size():
		var c: Color = paints[i]
		var on: bool = _same_colour(c, paint) and not marked  # one ring, on the first match
		marked = marked or on
		var b: Button = _swatch_buttons[i]
		var side: float = b.custom_minimum_size.x
		b.add_theme_stylebox_override("normal", _ring(side, MSTheme.ACCENT) if on else StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", _ring(side, MSTheme.ACCENT if on else MSTheme.tint(MSTheme.ACCENT, 0.45)))
		b.add_theme_stylebox_override("pressed", _ring(side, MSTheme.ACCENT))


## A dark plate behind a block of HUD text, drawn outside the block's own box (no layout change).
func _backing(alpha: float = MSTheme.PLATE_BG.a, grow: float = 8.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(MSTheme.PLATE_BG, alpha)
	sb.set_expand_margin_all(float(MSTheme.px(grow)))
	return sb


## The shared selected state of a list row or an option tile: the dark plate with a 4 px lime bar on its left.
func _selected_box() -> StyleBoxFlat:
	return MSTheme.edged(MSTheme.GRAPHITE_2, MSTheme.ACCENT, 4)


func get_rim_colours() -> Array[Color]:
	return _rim_colours.duplicate()


## The rim tiles' pictures, rendered from the shown car's own wheel (RimPreview); an empty array keeps the stand-in dots.
func set_rim_previews(tex: Array) -> void:
	_rim_tex = tex
	for i: int in mini(tex.size(), _rim_buttons.size()):
		_rim_buttons[i].icon = tex[i] as Texture2D


## Round 3 px ring (no fill) round a swatch cell: the chosen paint wears it.
func _ring(side: float, col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.set_border_width_all(3)
	sb.border_color = col
	sb.set_corner_radius_all(int(side * 0.5))
	sb.anti_aliasing = true
	sb.corner_detail = 12
	return sb


## Bar styles are plain boxes: MSTheme.box() adds 12 px vertical content margins, which would make a 6 px bar 30 px tall.
func _track_box() -> StyleBoxFlat:
	return _plain(MSTheme.tint(MSTheme.TITANIUM, 0.22))  # the empty part of a bar reads as a track on the phone


func _fill_box(c: Color) -> StyleBoxFlat:
	return _plain(c)


## Gain fill for the upgrade preview, an empty style otherwise so the ghost adds nothing to the live bar.
func _gain_fill(on: bool) -> StyleBox:
	if not on:
		return StyleBoxEmpty.new()
	return _fill_box(GAIN_COLOUR)


## Level segments: pearl when earned (red on the lit row), a faint track otherwise.
func _pip_on(lit: bool = false) -> StyleBoxFlat:
	return MSTheme.card(MSTheme.PEARL, Color(0, 0, 0, 0), 0)


func _pip_off(_lit: bool = false) -> StyleBoxFlat:
	return MSTheme.card(MSTheme.tint(MSTheme.TITANIUM, 0.28), Color(0, 0, 0, 0), 0)


## Rim dot, with a pearl ring round it when it is the fitted colour. Own texture per button, freed with the layer.
static func _disc(px: int, col: Color, on: bool = false) -> ImageTexture:
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var c: float = px * 0.5
	var aa: float = 1.0 / c  # one pixel in radius units
	for y: int in px:
		for x: int in px:
			var v := Vector2(x + 0.5 - c, y + 0.5 - c)
			var r: float = v.length() / c
			var cov: float = clampf((0.9 - r) / aa + 0.5, 0.0, 1.0)  # the wheel's outer edge
			var ink: Color = col
			if r > 0.74:
				ink = Color(0.09, 0.09, 0.1)  # tyre
			elif r > 0.2:
				var a: float = atan2(v.y, v.x) / TAU * 5.0
				if absf(a - roundf(a)) > 0.16 and r > 0.3:
					ink = Color(0.05, 0.05, 0.06)  # the window between two spokes
			else:
				ink = col.lightened(0.25)  # hub
			if cov > 0.0:
				img.set_pixel(x, y, Color(ink.r, ink.g, ink.b, cov))
			elif on:
				var ring: float = clampf(1.0 - absf(r - 0.97) / aa, 0.0, 1.0)
				if ring > 0.0:
					img.set_pixel(x, y, Color(MSTheme.ACCENT.r, MSTheme.ACCENT.g, MSTheme.ACCENT.b, ring))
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


func _swatch(c: Color, factory: bool = false) -> Button:
	var b := Button.new()
	var side: float = maxf(float(MSTheme.px(SWATCH_PX)), MSTheme.button_h()) if MSTheme.phone else floorf((MSTheme.px(panel_w()) - MSTheme.GRID_PX * (SWATCH_COLS_DESKTOP - 1)) / SWATCH_COLS_DESKTOP) - 2.0  # phone: the whole swatch is the 44 pt target; desktop: six fill the panel
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: paint_committed.emit(_factory_paint if factory else c))
	var dot := Panel.new()  # the paint as a round dot inside the ring cell
	dot.name = "Dot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.anchor_left = 0.12
	dot.anchor_top = 0.12
	dot.anchor_right = 0.88
	dot.anchor_bottom = 0.88
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(side))
	sb.set_border_width_all(1)
	sb.border_color = MSTheme.tint(MSTheme.TITANIUM, 0.3)
	sb.anti_aliasing = true
	sb.corner_detail = 12
	dot.add_theme_stylebox_override("panel", sb)
	b.add_child(dot)
	return b


func _button(key: String, min_size: Vector2 = Vector2.ZERO, prefix: String = "", suffix: String = "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size if min_size != Vector2.ZERO else Vector2(MSTheme.BUTTON_MIN_W, MSTheme.BUTTON_MIN_H)
	b.text = prefix + GarageText.t(key) + suffix
	b.focus_mode = Control.FOCUS_ALL
	MSTheme.press_feedback(b)
	_keyed.append([b, key, prefix, suffix])
	return b


func _keyed_label(key: String, kind: String, px: int, color: Color) -> Label:
	var l: Label = MSTheme.make_label(GarageText.t(key), kind, px, color, false)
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
