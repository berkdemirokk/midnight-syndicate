class_name OnboardingScreen
extends Control
## First launch only (main menu sends a player here while GameState.is_onboarded() is false). Two steps:
## 1. language, preselected from the OS locale (Turkish phone: TR); 2. the touch controls, drawn by the real
## touch layout, then START goes straight into the first career race (Ortakoy Night) with the in-race hints.
## store: the GameState to write to (null = the autoload). Tests pass a temporary profile.

const RACE_SCENE: String = "res://race/race_scene.tscn"
const TOUCH_SCENE: String = "res://vehicles/touch/touch_controls.tscn"
const FIRST_EVENT: String = "ortakoy_night"
const STEP_LANGUAGE: int = 0
const STEP_CONTROLS: int = 1
const EDGE_Y_PX: float = 32.0
const TITLE_PX: int = 40  ## step 2 title (the touch pads leave little room)
const HERO_PX: int = 84  ## step 1 title: bold, but the logo, promise and language grid still fit a phone
const BODY_W: float = 720.0
const LANG_BTN_W: float = 300.0
const NEXT_W: float = 520.0
const ART_DIM: float = 0.7
const DIFF_BTN_W: float = 200.0  ## step 2 difficulty buttons (three in a row)
const LANG_KEYS: Dictionary = {"tr": "settings.lang_tr", "en": "settings.lang_en", "es": "settings.lang_es", "ca": "settings.lang_ca"}

var store: Node = null
var nav: Callable = Router.goto  ## scene change; tests swap in a recorder so the runner scene stays
var step: int = STEP_LANGUAGE

var _backdrop: MenuBackdrop
var _col: VBoxContainer
var _logo: Control
var _title: Label
var _body: Label
var _lang_row: GridContainer
var _promise: Label
var _dock: Control  ## step 1: holds DEVAM in the bottom-right thumb zone
var _art_layer: Control  ## track photo (or red glow) behind the right half, step 1 only
var _lang_btns: Dictionary = {}  ## language code -> Button
var _diff_row: HBoxContainer  ## step 2: EASY / NORMAL / HARD (gap audit row 16), the same Settings.difficulty as the settings screen
var _diff_btns: Dictionary = {}  ## difficulty id -> Button
var _next_btn: Button
var _touch: Node = null


## The language the first screen starts on: Turkish when the device is set to Turkish, English otherwise.
static func default_language() -> String:
	var loc: String = OS.get_locale_language()
	return loc if Settings.LANGUAGES.has(loc) else "en"  # tr, es, ca devices start in their language


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = MenuBackdrop.new(0.6)
	add_child(_backdrop)
	_art_layer = _build_art()
	add_child(_art_layer)
	var ins: Vector4 = MSTheme.safe_insets()
	var edge: float = MSTheme.px(MSTheme.SP_3XL)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(ins.x + edge))
	margin.add_theme_constant_override("margin_top", int(ins.y + MSTheme.px(EDGE_Y_PX)))
	margin.add_theme_constant_override("margin_right", int(ins.z + edge))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + MSTheme.px(EDGE_Y_PX)))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	# Content sits at the left: the touch pad (step 2) takes the lower part.
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	margin.add_child(_col)
	_logo = Logotype.new(MSTheme.k() * 0.6, true)
	_col.add_child(_logo)
	_title = MSTheme.make_label("", "slant", MSTheme.px(HERO_PX), MSTheme.TEXT)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(_title)
	_body = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.TITANIUM)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(BODY_W * MSTheme.k(), 0.0)
	_col.add_child(_body)
	_promise = MSTheme.make_label("", "bold", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.PEARL)
	_promise.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(_promise)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, MSTheme.px(MSTheme.SP_S))
	_col.add_child(gap)
	_lang_row = GridContainer.new()
	_lang_row.columns = 2
	_lang_row.add_theme_constant_override("h_separation", MSTheme.px(MSTheme.SP_M))
	_lang_row.add_theme_constant_override("v_separation", MSTheme.px(MSTheme.SP_M))
	_col.add_child(_lang_row)
	for code: String in Settings.LANGUAGES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(MSTheme.px(LANG_BTN_W), MSTheme.button_h())
		b.text = I18n.t(LANG_KEYS[code])
		b.pressed.connect(func() -> void: UiSounds.click())
		b.pressed.connect(_on_language.bind(code))
		MSTheme.press_feedback(b)
		_lang_row.add_child(b)
		_lang_btns[code] = b
	_diff_row = HBoxContainer.new()
	_diff_row.name = "DifficultyRow"
	_diff_row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	_col.add_child(_diff_row)
	for id: String in Settings.DIFFICULTY_IDS:
		var d := Button.new()
		d.custom_minimum_size = Vector2(MSTheme.px(DIFF_BTN_W), MSTheme.button_h())
		d.pressed.connect(func() -> void: UiSounds.click())
		d.pressed.connect(_on_difficulty.bind(id))
		MSTheme.press_feedback(d)
		_diff_row.add_child(d)
		_diff_btns[id] = d
	_dock = Control.new()
	_dock.name = "Dock"
	_dock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dock)
	_next_btn = Button.new()
	_next_btn.theme_type_variation = &"PrimaryButton"
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # not full width in the step 2 column
	_next_btn.custom_minimum_size = Vector2(MSTheme.px(NEXT_W), MSTheme.button_h() * 1.15)
	_next_btn.add_theme_font_override("font", MSTheme.font("slant"))
	_next_btn.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_HEADING)))
	_next_btn.pressed.connect(func() -> void: UiSounds.click())
	_next_btn.pressed.connect(_on_next)
	MSTheme.press_feedback(_next_btn)
	_dock.add_child(_next_btn)
	Settings.set_language(default_language())
	Settings.changed.connect(_on_settings_changed)
	set_step(STEP_LANGUAGE)
	_next_btn.grab_focus()
	var items: Array = [_logo, _title, _body, _promise]
	items.append_array(_lang_btns.values())
	items.append(_next_btn)
	MSTheme.stagger(items)


## Right half of step 1: the first race's track frame full-bleed under a left-to-right scrim, or a red/graphite glow
## when the frame is missing.
func _build_art() -> Control:
	var root := Control.new()
	root.name = "Art"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var path: String = preload("res://ui/menus/loading_card.gd").art_path(FIRST_EVENT)
	if not path.is_empty():
		var pic := TextureRect.new()
		pic.texture = load(path) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.modulate = Color(0.85, 0.85, 0.9)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(pic)
	else:
		var glow := Gradient.new()
		glow.set_color(0, MSTheme.tint(MSTheme.ACCENT, 0.16))
		glow.set_color(1, MSTheme.tint(MSTheme.GRAPHITE_2, 0.0))
		var gtex := GradientTexture2D.new()
		gtex.gradient = glow
		gtex.fill = GradientTexture2D.FILL_RADIAL
		gtex.fill_from = Vector2(0.78, 0.5)
		gtex.fill_to = Vector2(1.25, 0.5)
		var rad := TextureRect.new()
		rad.texture = gtex
		rad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rad.stretch_mode = TextureRect.STRETCH_SCALE
		rad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(rad)
	var g := Gradient.new()
	g.set_color(0, Color(MSTheme.BG, 0.97))
	g.set_color(1, Color(MSTheme.BG, 0.2))
	g.add_point(0.5, Color(MSTheme.BG, ART_DIM))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.0, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var shade := TextureRect.new()
	shade.name = "Scrim"
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	return root


## Step 1: DEVAM bottom-right in the thumb zone. Step 2: under the text at the left, clear of the touch pads.
func _place_next() -> void:
	var want: Node = _dock if step == STEP_LANGUAGE else _col
	if _next_btn.get_parent() != want:
		_next_btn.reparent(want, false)
	if step == STEP_LANGUAGE:
		var ins: Vector4 = MSTheme.safe_insets()
		var edge: float = MSTheme.px(MSTheme.SP_3XL)
		var w: float = _next_btn.custom_minimum_size.x
		var h: float = _next_btn.custom_minimum_size.y
		_next_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_next_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_next_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_next_btn.offset_right = -(ins.z + edge)
		_next_btn.offset_bottom = -(ins.w + edge)
		_next_btn.offset_left = _next_btn.offset_right - w
		_next_btn.offset_top = _next_btn.offset_bottom - h


func _exit_tree() -> void:
	if is_instance_valid(_touch):
		_touch.queue_free()


## Shows one step. Public so captures can open the second screen directly.
func set_step(s: int) -> void:
	step = s
	var first: bool = step == STEP_LANGUAGE
	_lang_row.visible = first
	_diff_row.visible = not first
	_promise.visible = first
	_art_layer.visible = first
	# Step 2 draws the real touch pads in the bottom third and the pause/camera buttons top centre: the text stays top
	# left, as on step 1 (bottom-aligned text ran START into the steering pads' touch zones, D1 2026-12-07).
	_logo.visible = first
	_title.add_theme_font_override("font", MSTheme.font("slant" if first else "display"))
	_title.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(HERO_PX if first else TITLE_PX)))
	_col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M if first else MSTheme.SP_L))
	_place_next()
	if step == STEP_CONTROLS:
		_show_touch_layout()
	elif is_instance_valid(_touch):
		_touch.queue_free()
		_touch = null
	_refresh_text()


func _show_touch_layout() -> void:
	if is_instance_valid(_touch):
		return
	var t: Node = (load(TOUCH_SCENE) as PackedScene).instantiate()
	t.set("force_visible", true)  # the real layout, also on a desktop preview
	add_child(t)
	_touch = t


func _on_language(code: String) -> void:
	Settings.set_language(code)  # the whole screen refreshes through Settings.changed


func _on_difficulty(id: String) -> void:
	Settings.set_difficulty(id)  # saved with the settings; the screen refreshes through Settings.changed


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL or section == Settings.SECTION_CONTROLS:
		_refresh_text()


func _on_next() -> void:
	if step == STEP_LANGUAGE:
		set_step(STEP_CONTROLS)
	else:
		_start_first_race()


## Marks onboarding done (saved) and goes straight to the first race.
func _start_first_race() -> void:
	var gs: Node = store if store != null else GameState
	gs.set_onboarded()
	nav.call(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, {RaceScene.CONFIG_PARAM: EventCatalog.config_for(FIRST_EVENT)}))


func _refresh_text() -> void:
	# One primary per screen: CONTINUE. The chosen language wears the red edge, the others stay secondary.
	for code: String in _lang_btns:
		var b: Button = _lang_btns[code]
		var on: bool = code == Settings.language
		b.add_theme_color_override("font_color", MSTheme.PEARL if on else MSTheme.TITANIUM)
		for state: String in ["normal", "hover", "pressed"]:
			if on:
				b.add_theme_stylebox_override(state, MSTheme.edged(MSTheme.GRAPHITE_3, MSTheme.SELECTED))
			else:
				b.remove_theme_stylebox_override(state)
	for id: String in _diff_btns:
		var d: Button = _diff_btns[id]
		var sel: bool = id == Settings.difficulty
		d.text = I18n.t({"easy": "settings.diff_easy", "normal": "settings.diff_normal", "hard": "settings.diff_hard"}[id])  # whole keys: the i18n test scans literals
		d.add_theme_color_override("font_color", MSTheme.PEARL if sel else MSTheme.TITANIUM)
		for state: String in ["normal", "hover", "pressed"]:
			if sel:
				d.add_theme_stylebox_override(state, MSTheme.edged(MSTheme.GRAPHITE_3, MSTheme.ACCENT))
			else:
				d.remove_theme_stylebox_override(state)
	if step == STEP_LANGUAGE:
		_title.text = I18n.t("onboard.title")
		_body.text = I18n.t("onboard.lang_body")
		_promise.text = I18n.t("menu.tagline")
		_next_btn.text = I18n.t("onboard.continue")
	else:
		_title.text = I18n.t("onboard.controls_title")
		_body.text = I18n.t("onboard.controls_body")
		_next_btn.text = I18n.t("onboard.start")
