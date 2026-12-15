class_name SettingsMenu
extends Control
## Settings screen in five tabs: GRAPHICS, CONTROLS, AUDIO, LANGUAGE, ABOUT. Reads and writes the Settings autoload directly.
## Every control is a touch target of TOUCH_PX (MSTheme scales it on the phone layout).
## overlay = false: BACK goes to the main menu. overlay = true (pause menu): BACK emits closed and frees itself.

signal closed

const MAIN_MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const RACE_SCENE_PATH: String = "res://race/race_scene.tscn"
const TOUCH_PX: float = 88.0  ## base px; MSTheme.px() gives 132 px (44 pt) on the phone layout
const SECTION_PX: int = 40  ## = MSTheme.TYPE_TITLE: section titles read as titles, not red captions
const ROW_LABEL_PX: int = 26
const VALUE_PX: int = 26
const DESC_PX: int = 20
const CONTROL_W: float = 360.0
const VALUE_W: float = 84.0
const RAIL_W: float = 300.0  ## tab rail width; Turkish KONTROLLER / HAKKINDA fit at TYPE_HEADING
const ROW_GAP_PX: int = 8
const SECTION_GAP_PX: int = 24
const VOLUME_PERCENT: float = 100.0

const TAB_TEXT_KEYS: Array[String] = ["settings.graphics", "settings.controls", "settings.audio", "settings.language", "settings.about"]
const VOLUME_KEYS: Array[String] = ["master", "music", "sfx", "engine", "ui"]
const VOLUME_LABEL_KEYS: Dictionary = {
	"master": "settings.master", "music": "settings.music", "sfx": "settings.sfx", "engine": "settings.engine",
	"ui": "settings.ui"}
const PRESET_KEYS: Array[String] = ["settings.preset_low", "settings.preset_medium", "settings.preset_high"]
const PRESET_DESC_KEYS: Array[String] = ["settings.preset_desc_low", "settings.preset_desc_medium", "settings.preset_desc_high"]
const STEER_KEYS: Array[String] = ["settings.steer_buttons", "settings.steer_tilt", "settings.steer_assist"]
const CAMERA_STYLE_KEYS: Array[String] = ["settings.camera_steady", "settings.camera_dynamic"]  ## = Settings.CAMERA_STYLES
const BLOOM_KEYS: Array[String] = ["settings.bloom_normal", "settings.bloom_soft"]  ## = Settings.BLOOM_LEVELS
const MOTION_KEYS: Array[String] = ["settings.motion_off", "settings.motion_low", "settings.motion_full"]  ## = Settings.REDUCED_MOTION_LEVELS
const LANG_KEYS: Array[String] = ["settings.lang_tr", "settings.lang_en", "settings.lang_es", "settings.lang_ca"]
const DIFF_KEYS: Array[String] = ["settings.diff_easy", "settings.diff_normal", "settings.diff_hard"]  ## = Settings.DIFFICULTY_IDS
## Public pages published by the owner's go-ahead on 2026-12-01 (GitHub Pages, `pages` branch).
const SUPPORT_URL: String = "https://berkdemirokk.github.io/midnight-syndicate/support.html"
const PRIVACY_URL: String = "https://berkdemirokk.github.io/midnight-syndicate/privacy.html"
## Owner approved publishing the privacy policy on 2026-12-01 ("Yes, publish"); the in-app text matches the published page.
const PRIVACY_TEXT_APPROVED: bool = true
const COPYRIGHT_TEXT: String = "© 2026 Street Empire"

@export var overlay: bool = false

var _title: Label
var _back_btn: Button
var _tabs: Array[Button] = []
var _pages: Array[Control] = []
var _scroll: ScrollContainer
var _texts: Dictionary = {}  ## Label or Button -> text key
var _options: Dictionary = {}  ## OptionButton -> Array of text keys, one per item
var _preset_opt: OptionButton
var _preset_desc: Label
var _fps_opt: OptionButton
var _steer_opt: OptionButton
var _auto_accel: CheckButton
var _haptics: CheckButton
var _diff_opt: OptionButton
var _perf_card: CheckButton
var _thermal: CheckButton
var _version_lbl: Label
var _support_btn: Button
var _rate_btn: Button
var _report_btn: Button  ## copies the flight log report to the clipboard (device-test builds only)
var _how_btn: Button  ## How to play: the guided first race again (no reward, no record)
var _privacy_btn: Button
var _shake: HSlider
var _shake_val: Label
var _motion_opt: OptionButton
var _camera_style_opt: OptionButton
var _bloom_opt: OptionButton
var _lang_opt: OptionButton  ## the value store behind the language tiles (hidden); tests and the tiles both drive it
var _lang_tiles: Array[Button] = []
var _volume_sliders: Dictionary = {}  ## bus key -> HSlider
var _volume_vals: Dictionary = {}  ## bus key -> Label
var _credits: CreditsPanel
var _syncing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if overlay:
		var bg := ColorRect.new()
		bg.color = Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, 0.97)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(bg)
	else:
		add_child(MenuBackdrop.new(0.0, 0.5))
		var dim := ColorRect.new()
		dim.color = Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, 0.78)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)
	_build()
	_how_btn.visible = not (get_tree().current_scene is RaceScene)  # from the pause menu it would throw the race away
	_sync_from_settings()
	Settings.changed.connect(_on_settings_changed)
	_refresh_text()
	show_tab(0)


func _build() -> void:
	var ins: Vector4 = MSTheme.safe_insets()
	var head: Dictionary = MSTheme.screen_header(self, "", _on_back)
	_title = head["title"]
	_back_btn = head["back"]
	_texts[_title] = "settings.title"
	_texts[_back_btn] = "common.back"
	_back_btn.custom_minimum_size.y = maxf(MSTheme.button_h(), MSTheme.px(TOUCH_PX))

	# left: a tab rail (big labels, the shown tab carries the red edge); right: the shown page, scrolling
	var body := HBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_2XL))
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.offset_left = ins.x + MSTheme.px(MSTheme.SP_2XL)
	body.offset_right = -(ins.z + MSTheme.px(MSTheme.SP_2XL))
	body.offset_top = MSTheme.header_bottom()
	body.offset_bottom = -(ins.w + MSTheme.px(MSTheme.SP_XL))
	add_child(body)
	var rail := VBoxContainer.new()
	rail.name = "TabRail"
	rail.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	rail.custom_minimum_size.x = MSTheme.px(RAIL_W)
	body.add_child(rail)
	var group := ButtonGroup.new()
	var tab_on: StyleBoxFlat = MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_3, 0.95), MSTheme.ACCENT, MSTheme.px(4))
	var tab_off: StyleBoxFlat = MSTheme.card(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	var tab_hover: StyleBoxFlat = MSTheme.card(MSTheme.tint(MSTheme.PEARL, 0.05), Color(0, 0, 0, 0), 0)
	for sb: StyleBoxFlat in [tab_on, tab_off, tab_hover]:
		sb.content_margin_left = MSTheme.px(MSTheme.SP_L)
	for i: int in TAB_TEXT_KEYS.size():
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0.0, maxf(MSTheme.button_h(), MSTheme.px(TOUCH_PX)))
		b.add_theme_font_override("font", MSTheme.font("display"))
		b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_HEADING)))
		b.add_theme_color_override("font_color", MSTheme.STEEL)
		b.add_theme_color_override("font_hover_color", MSTheme.TITANIUM)
		b.add_theme_color_override("font_pressed_color", MSTheme.PEARL)
		b.add_theme_color_override("font_hover_pressed_color", MSTheme.PEARL)
		b.add_theme_color_override("font_focus_color", MSTheme.PEARL)
		b.add_theme_stylebox_override("normal", tab_off)
		b.add_theme_stylebox_override("hover", tab_hover)
		b.add_theme_stylebox_override("pressed", tab_on)
		b.add_theme_stylebox_override("hover_pressed", tab_on)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.toggled.connect(_on_tab.bind(i))
		MSTheme.press_feedback(b)
		rail.add_child(b)
		_tabs.append(b)
		_texts[b] = TAB_TEXT_KEYS[i]

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	body.add_child(_scroll)
	ScrollFade.attach(_scroll, MSTheme.GRAPHITE)  # a row cut by the bottom edge reads as "more below"
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", SECTION_GAP_PX)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", MSTheme.px(MSTheme.SP_L))  # room for the scroll bar
	pad.add_child(stack)
	_scroll.add_child(pad)

	_build_graphics(_page(stack))
	_build_controls(_page(stack))
	_build_audio(_page(stack))
	_build_language(_page(stack))
	_build_about(_page(stack))

	_preset_opt.item_selected.connect(_on_preset)
	_fps_opt.item_selected.connect(_on_fps)
	_steer_opt.item_selected.connect(_on_steering)
	_auto_accel.toggled.connect(_on_auto_accel)
	_haptics.toggled.connect(_on_haptics)
	_diff_opt.item_selected.connect(_on_difficulty)
	if _perf_card != null:
		_perf_card.toggled.connect(_on_perf_card)
	_thermal.toggled.connect(_on_thermal)
	_shake.value_changed.connect(_on_shake)
	_motion_opt.item_selected.connect(_on_motion)
	_camera_style_opt.item_selected.connect(_on_camera_style)
	_bloom_opt.item_selected.connect(_on_bloom)
	_lang_opt.item_selected.connect(_on_language)


func _build_graphics(p: VBoxContainer) -> void:
	_section(p, "settings.graphics")
	_preset_opt = _option(PRESET_KEYS)
	_row(p, "settings.preset", _preset_opt)
	_preset_desc = MSTheme.make_label("", "bold", MSTheme.px(DESC_PX), MSTheme.MUTED)
	_preset_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(_preset_desc)
	_thermal = _toggle(p, "settings.thermal_guard")  # ThermalGuard: lower the tier for this session when the phone runs hot
	_section(p, "settings.perf_group")
	_fps_opt = _option([])
	for fps: int in Settings.FPS_CAPS:
		_fps_opt.add_item("%d FPS" % fps)
	_row(p, "settings.fps_cap", _fps_opt)
	_bloom_opt = _option(BLOOM_KEYS)
	_row(p, "settings.bloom", _bloom_opt)
	if Settings.perf_card_allowed():  # device-test and debug builds only; the store build has no row
		_perf_card = _toggle(p, "settings.show_perf")
		_report_btn = Button.new()
		_report_btn.name = "DeviceReport"
		_report_btn.custom_minimum_size = Vector2(MSTheme.px(CONTROL_W), MSTheme.px(TOUCH_PX))
		_report_btn.pressed.connect(_on_copy_report)
		_row(p, "settings.device_report", _report_btn)
		_texts[_report_btn] = "settings.copy"


func _build_controls(p: VBoxContainer) -> void:
	_section(p, "settings.controls")
	_steer_opt = _option(STEER_KEYS)
	_row(p, "settings.steering", _steer_opt)
	_auto_accel = _toggle(p, "settings.auto_accel")
	_auto_accel.visible = not OS.has_feature("mobile")  # a touch player holds no pedal: the phone keeps its setting, no row
	_diff_opt = _option(DIFF_KEYS)
	_row(p, "settings.difficulty", _diff_opt)
	_haptics = _toggle(p, "settings.haptics")
	_shake_val = _value_label()
	_shake = _slider()
	_row(p, "settings.camera_shake", _slider_box(_shake, _shake_val))
	_motion_opt = _option(MOTION_KEYS)
	_row(p, "settings.motion_fx", _motion_opt)
	_camera_style_opt = _option(CAMERA_STYLE_KEYS)
	_row(p, "settings.camera_style", _camera_style_opt)
	_how_btn = Button.new()
	_how_btn.name = "HowToPlay"
	_how_btn.custom_minimum_size = Vector2(MSTheme.px(CONTROL_W), MSTheme.px(TOUCH_PX))
	_how_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_how_btn.pressed.connect(_on_how_to_play)
	p.add_child(_how_btn)
	_texts[_how_btn] = "settings.how_to_play"


func _build_audio(p: VBoxContainer) -> void:
	_section(p, "settings.audio")
	for key: String in VOLUME_KEYS:
		var v: Label = _value_label()
		var s: HSlider = _slider()
		s.value_changed.connect(_on_volume.bind(key))
		_volume_sliders[key] = s
		_volume_vals[key] = v
		_row(p, VOLUME_LABEL_KEYS[key], _slider_box(s, v))


func _build_language(p: VBoxContainer) -> void:
	_section(p, "settings.language")
	_lang_opt = _option(LANG_KEYS)
	_lang_opt.visible = false
	p.add_child(_lang_opt)
	# One tile per language, the chosen one with the lime bar (V4-UI-05: a lone dropdown on an empty pane)
	var tiles := GridContainer.new()
	tiles.columns = 2
	tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tiles.add_theme_constant_override("h_separation", MSTheme.px(MSTheme.SP_M))
	tiles.add_theme_constant_override("v_separation", MSTheme.px(MSTheme.SP_M))
	p.add_child(tiles)
	var group := ButtonGroup.new()
	var on_box: StyleBoxFlat = MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_3, 0.95), MSTheme.ACCENT, MSTheme.px(4))
	var off_box: StyleBoxFlat = MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_2, 0.92), Color(0, 0, 0, 0), MSTheme.px(4))
	for sb: StyleBoxFlat in [on_box, off_box]:
		sb.content_margin_left = MSTheme.px(MSTheme.SP_L)
	for i: int in LANG_KEYS.size():
		var t := Button.new()
		t.toggle_mode = true
		t.button_group = group
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.custom_minimum_size = Vector2(0.0, maxf(MSTheme.button_h(), MSTheme.px(TOUCH_PX)))
		t.add_theme_stylebox_override("normal", off_box)
		t.add_theme_stylebox_override("hover", off_box)
		t.add_theme_stylebox_override("pressed", on_box)
		t.add_theme_stylebox_override("hover_pressed", on_box)
		t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		t.add_theme_color_override("font_color", MSTheme.PEARL)
		t.add_theme_color_override("font_pressed_color", MSTheme.ACCENT)
		t.add_theme_color_override("font_hover_pressed_color", MSTheme.ACCENT)
		t.pressed.connect(func() -> void:
			_lang_opt.select(i)
			_on_language(i))
		MSTheme.press_feedback(t)
		tiles.add_child(t)
		_lang_tiles.append(t)
		_texts[t] = LANG_KEYS[i]
	var desc: Label = MSTheme.make_label("", "bold", MSTheme.px(DESC_PX), MSTheme.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(desc)
	_texts[desc] = "settings.language_desc"


func _build_about(p: VBoxContainer) -> void:
	_section(p, "settings.about")
	_version_lbl = MSTheme.make_label("", "bold", MSTheme.px(ROW_LABEL_PX), MSTheme.TEXT)
	p.add_child(_version_lbl)
	var copy: Label = MSTheme.make_label(COPYRIGHT_TEXT, "bold", MSTheme.px(DESC_PX), MSTheme.MUTED)
	p.add_child(copy)
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", MSTheme.GRID_PX)
	p.add_child(links)
	_support_btn = Button.new()
	_support_btn.custom_minimum_size = Vector2(MSTheme.px(CONTROL_W), MSTheme.px(TOUCH_PX))
	_support_btn.visible = SUPPORT_URL != ""
	_support_btn.pressed.connect(OS.shell_open.bind(SUPPORT_URL))
	links.add_child(_support_btn)
	_texts[_support_btn] = "settings.support"
	_privacy_btn = Button.new()
	_privacy_btn.custom_minimum_size = Vector2(MSTheme.px(CONTROL_W), MSTheme.px(TOUCH_PX))
	_privacy_btn.visible = PRIVACY_URL != ""
	_privacy_btn.pressed.connect(OS.shell_open.bind(PRIVACY_URL))
	links.add_child(_privacy_btn)
	_texts[_privacy_btn] = "settings.privacy"
	# RATE: the App Store write-review page (ROADMAP step 8). Hidden until the store record's id is in ReviewPrompt.
	_rate_btn = Button.new()
	_rate_btn.name = "Rate"
	_rate_btn.custom_minimum_size = Vector2(MSTheme.px(CONTROL_W), MSTheme.px(TOUCH_PX))
	_rate_btn.visible = ReviewPrompt.write_review_url() != ""
	_rate_btn.pressed.connect(func() -> void: OS.shell_open(ReviewPrompt.write_review_url()))
	links.add_child(_rate_btn)
	_texts[_rate_btn] = "settings.rate"
	if PRIVACY_TEXT_APPROVED:
		_section(p, "settings.privacy")  # the policy URL is not published yet (owner blocker), so the page shows the policy itself
		var policy: Label = MSTheme.make_label("", "bold", MSTheme.px(DESC_PX), MSTheme.MUTED)
		policy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(policy)
		_texts[policy] = "settings.privacy_text"
	_section(p, "settings.credits")
	var hint: Label = MSTheme.make_label("", "bold", MSTheme.px(DESC_PX), MSTheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(hint)
	_texts[hint] = "settings.credits_hint"
	_credits = CreditsPanel.new()
	p.add_child(_credits)


## One tab page. Pages are stacked inside the scroll; show_tab() shows exactly one.
func _page(parent: Container) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", ROW_GAP_PX)
	parent.add_child(v)
	_pages.append(v)
	return v


## Shows one tab page, marks its tab as pressed and scrolls to the top.
func show_tab(index: int) -> void:
	for i: int in _pages.size():
		_pages[i].visible = i == index
	_tabs[index].button_pressed = true
	_tabs[index].grab_focus()  # keep the focus ring on the shown tab, not on a stale one
	_scroll.scroll_vertical = 0
	MSTheme.stagger(_pages[index].get_children().slice(0, 12))


func _on_tab(on: bool, index: int) -> void:
	if on:
		show_tab(index)


func _option(keys: Array) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(MSTheme.px(CONTROL_W + VALUE_W), MSTheme.px(TOUCH_PX))
	o.fit_to_longest_item = false
	o.get_popup().add_theme_constant_override("v_separation", MSTheme.px(14.0))
	for _k: String in keys:
		o.add_item("")
	if not keys.is_empty():
		_options[o] = keys
	return o


func _value_label() -> Label:
	var v: Label = MSTheme.make_label("", "digits", MSTheme.px(VALUE_PX), MSTheme.PEARL)
	v.custom_minimum_size = Vector2(MSTheme.px(VALUE_W), 0.0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return v


func _slider() -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.custom_minimum_size = Vector2(MSTheme.px(CONTROL_W), MSTheme.px(TOUCH_PX))
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s


func _slider_box(s: HSlider, v: Label) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", MSTheme.GRID_PX)
	box.add_child(s)
	box.add_child(v)
	return box


## Section title (display face, pearl) with a hairline under it. The first section repeats the tab name, so it is skipped.
func _section(parent: Container, text_key: String) -> void:
	if parent.get_child_count() == 0 and text_key in TAB_TEXT_KEYS:
		return
	if parent.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0.0, SECTION_GAP_PX)
		parent.add_child(gap)
	var l: Label = MSTheme.make_label("", "display", MSTheme.px(SECTION_PX), MSTheme.TEXT)
	parent.add_child(l)
	_texts[l] = text_key
	var rule := ColorRect.new()
	rule.color = MSTheme.BORDER
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	parent.add_child(rule)


## One setting: label left, control right, the whole row at least TOUCH_PX tall.
func _row(parent: Container, text_key: String, control: Control) -> void:
	var line := HBoxContainer.new()
	line.custom_minimum_size = Vector2(0.0, MSTheme.px(TOUCH_PX))
	line.add_theme_constant_override("separation", MSTheme.GRID_PX * 2)
	var l: Label = MSTheme.make_label("", "bold", MSTheme.px(ROW_LABEL_PX), MSTheme.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(l)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(control)
	parent.add_child(line)
	_texts[l] = text_key
	_hairline(parent)


func _hairline(parent: Container) -> void:
	var rule := ColorRect.new()
	rule.color = MSTheme.tint(MSTheme.TITANIUM, 0.07)
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	parent.add_child(rule)


## A switch whose whole row is the touch and focus target: label left, switch right.
func _toggle(parent: Container, text_key: String) -> CheckButton:
	var c := CheckButton.new()
	c.custom_minimum_size = Vector2(0.0, MSTheme.px(TOUCH_PX))
	c.alignment = HORIZONTAL_ALIGNMENT_LEFT
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_font_override("font", MSTheme.font("bold"))
	c.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(ROW_LABEL_PX)))
	parent.add_child(c)
	_texts[c] = text_key
	_hairline(parent)
	return c


func _sync_from_settings() -> void:
	_syncing = true
	# The player's own choice, also while a thermal step holds (the step is session only).
	_preset_opt.select(maxi(Settings.PRESET_IDS.find(Settings.chosen_preset_id()), 0))
	_fps_opt.select(maxi(Settings.FPS_CAPS.find(Settings.chosen_fps_cap()), 0))
	_thermal.set_pressed_no_signal(Settings.thermal_guard)
	for key: String in VOLUME_KEYS:
		var v: float = Settings.get_volume(key)
		(_volume_sliders[key] as HSlider).set_value_no_signal(v)
		(_volume_vals[key] as Label).text = _percent(v)
	_steer_opt.select(maxi(Settings.STEERING_MODES.find(Settings.steering_mode), 0))
	_auto_accel.set_pressed_no_signal(Settings.auto_accelerate)
	_haptics.set_pressed_no_signal(Settings.haptics)
	_diff_opt.select(maxi(Settings.DIFFICULTY_IDS.find(Settings.difficulty), 0))
	if _perf_card != null:
		_perf_card.set_pressed_no_signal(Settings.perf_card)
	_shake.set_value_no_signal(Settings.camera_shake)
	_shake_val.text = _percent(Settings.camera_shake)
	_motion_opt.select(maxi(Settings.REDUCED_MOTION_LEVELS.find(Settings.reduced_motion), 0))
	_camera_style_opt.select(maxi(Settings.CAMERA_STYLES.find(Settings.camera_style), 0))
	_bloom_opt.select(maxi(Settings.BLOOM_LEVELS.find(Settings.bloom), 0))
	_lang_opt.select(maxi(Settings.LANGUAGES.find(Settings.language), 0))
	for i: int in _lang_tiles.size():
		_lang_tiles[i].set_pressed_no_signal(i == _lang_opt.selected)
	_syncing = false


func _refresh_text() -> void:
	for node: Object in _texts:
		node.set("text", I18n.t(_texts[node]))
	for opt: OptionButton in _options:
		var keys: Array = _options[opt]
		for i: int in keys.size():
			opt.set_item_text(i, I18n.t(keys[i]))
	var idx: int = maxi(Settings.PRESET_IDS.find(Settings.get_preset_id()), 0)
	_preset_desc.text = I18n.t(PRESET_DESC_KEYS[idx])
	_version_lbl.text = I18n.t("menu.version") % str(ProjectSettings.get_setting("application/config/version"))


func _percent(v: float) -> String:
	return I18n.t("hud.percent") % roundi(v * VOLUME_PERCENT)


func _on_settings_changed(_section: String) -> void:
	_refresh_text()


func _on_preset(index: int) -> void:
	if not _syncing:
		Settings.set_preset(Settings.PRESET_IDS[index])


func _on_fps(index: int) -> void:
	if not _syncing:
		Settings.set_fps_cap(Settings.FPS_CAPS[index])


func _on_volume(value: float, key: String) -> void:
	(_volume_vals[key] as Label).text = _percent(value)
	if not _syncing:
		Settings.set_volume(key, value)


func _on_steering(index: int) -> void:
	if not _syncing:
		Settings.set_steering_mode(Settings.STEERING_MODES[index])


func _on_auto_accel(on: bool) -> void:
	if not _syncing:
		Settings.set_auto_accelerate(on)


func _on_haptics(on: bool) -> void:
	if not _syncing:
		Settings.set_haptics(on)


func _on_difficulty(index: int) -> void:
	if not _syncing:
		Settings.set_difficulty(Settings.DIFFICULTY_IDS[index])


func _on_thermal(on: bool) -> void:
	if not _syncing:
		Settings.set_thermal_guard(on)


func _on_copy_report() -> void:
	DisplayServer.clipboard_set(FlightLog.report())
	_report_btn.text = I18n.t("settings.copied")
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(_report_btn):
		_report_btn.text = I18n.t("settings.copy")


func _on_perf_card(on: bool) -> void:
	if not _syncing:
		Settings.set_perf_card(on)


func _on_shake(value: float) -> void:
	_shake_val.text = _percent(value)
	if not _syncing:
		Settings.set_camera_shake(value)


func _on_camera_style(index: int) -> void:
	if not _syncing:
		Settings.set_camera_style(Settings.CAMERA_STYLES[index])


func _on_bloom(index: int) -> void:
	if not _syncing:
		Settings.set_bloom(Settings.BLOOM_LEVELS[index])


func _on_motion(index: int) -> void:
	if not _syncing:
		Settings.set_reduced_motion(Settings.REDUCED_MOTION_LEVELS[index])


func _on_language(index: int) -> void:
	if not _syncing:
		Settings.set_language(Settings.LANGUAGES[index])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


## The "How to play" race: the first career race with the coach, nothing recorded or paid (RaceConfig.tutorial).
static func how_to_play_config() -> RaceConfig:
	var c: RaceConfig = EventCatalog.config_for(OnboardingHints.EVENT_ID)
	if c != null:
		c.tutorial = true
	return c


func _on_how_to_play() -> void:
	UiSounds.click()
	var cfg: RaceConfig = how_to_play_config()
	if cfg == null:
		return
	get_tree().paused = false
	Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE_PATH, {RaceScene.CONFIG_PARAM: cfg}))


func _on_back() -> void:
	if overlay:
		closed.emit()
		queue_free()
	else:
		Router.goto(MAIN_MENU_SCENE)
