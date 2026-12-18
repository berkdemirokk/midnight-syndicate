class_name PauseMenu
extends Control
## Pause overlay. Runs with PROCESS_MODE_ALWAYS so it still answers while the tree is paused.
## The pause action toggles it. RESTART and QUIT TO MENU act by default (Router) unless a listener is connected.

signal resumed
signal restart_requested
signal quit_requested
signal reset_requested

const SETTINGS_SCENE: String = "res://ui/menus/settings_menu.tscn"
const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const DIM_LEFT: float = 0.94  ## the dim is a gradient: dark behind the menu column, the race still shows on the right
const DIM_RIGHT: float = 0.5
const TITLE_PX: int = 96  ## between TYPE_DISPLAY and TYPE_HERO: the one word this screen is about
const BUTTON_W: float = 520.0
const RESUME_W: float = 460.0
const RESUME_Y_K: float = 0.62  ## RESUME sits beside the menu rows at this share of the screen height
const GAP_PX: int = 16
const RULE_H: float = 4.0
const CONFIRM_S: float = 3.0  ## RESTART and QUIT TO MENU ask once: the same button turns into the question for this long

var _open: bool = false
var _column: VBoxContainer
var _centre: Control  ## the whole menu layer; hidden while the settings overlay is open
var _title: Label
var _resume_btn: Button
var _restart_btn: Button
var _settings_btn: Button
var _quit_btn: Button
var _settings: Node = null
var _reset_btn: Button = null
var _note: Label = null
var _keeps_running: bool = false  ## online race: the clock does not stop
var _text_nodes: Array = []
var _asking: Button = null  ## the button that shows its question now (a second press does the action)
var _ask_gen: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, DIM_LEFT))
	grad.set_color(1, Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, DIM_RIGHT))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 512
	gt.height = 4
	dim.texture = gt
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.stretch_mode = TextureRect.STRETCH_SCALE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var layer := Control.new()
	_centre = layer
	layer.name = "Menu"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	var ins: Vector4 = MSTheme.safe_insets()
	var edge: float = MSTheme.px(MSTheme.SP_3XL)

	# left: the title, a short red rule, then the secondary actions stacked under it
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", MSTheme.px(GAP_PX))
	_column.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_column.offset_left = ins.x + edge
	_column.offset_top = ins.y + edge
	_column.offset_bottom = -(ins.w + edge)
	_column.offset_right = ins.x + edge + MSTheme.px(BUTTON_W) + MSTheme.px(80)
	layer.add_child(_column)
	_title = MSTheme.make_label("", "slant", MSTheme.px(TITLE_PX), MSTheme.TEXT)
	_title.name = "Title"
	_column.add_child(_title)
	var rule := ColorRect.new()
	rule.color = MSTheme.ACCENT
	rule.custom_minimum_size = Vector2(MSTheme.px(96), MSTheme.px(RULE_H))
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_column.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size.y = MSTheme.px(MSTheme.SP_XL)
	_column.add_child(gap)
	_restart_btn = _button("pause.restart", _on_restart, true)
	_reset_btn = _button("pause.reset", _on_reset)
	_settings_btn = _button("pause.settings", _on_settings)
	_quit_btn = _button("pause.quit", _on_quit, true)
	# MENU is a plate like the other rows (it was a plain grey link, V4-UI-04); its second press is the red question

	_note = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.MUTED)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(MSTheme.px(BUTTON_W), 0.0)
	_note.visible = false
	_column.add_child(_note)

	# bottom-right thumb zone: RESUME, the one primary action
	_resume_btn = Button.new()
	_resume_btn.name = "Resume"
	_resume_btn.theme_type_variation = &"PrimaryButton"
	_resume_btn.custom_minimum_size = Vector2(MSTheme.px(RESUME_W), MSTheme.button_h() * 1.15)
	_resume_btn.add_theme_font_override("font", MSTheme.font("slant"))
	_resume_btn.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_TITLE)))
	_resume_btn.pressed.connect(func() -> void: UiSounds.click())
	_resume_btn.pressed.connect(_on_resume)
	MSTheme.press_feedback(_resume_btn)
	# Beside the menu rows, centred on them (it sat in the far bottom-right corner, V4-UI-04): the thumb moves a little, not across the screen
	_resume_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_resume_btn.anchor_top = RESUME_Y_K
	_resume_btn.anchor_bottom = RESUME_Y_K
	_resume_btn.grow_vertical = Control.GROW_DIRECTION_BOTH
	_resume_btn.offset_left = _column.offset_right + MSTheme.px(MSTheme.SP_M)
	_resume_btn.offset_right = _resume_btn.offset_left + _resume_btn.custom_minimum_size.x
	_resume_btn.offset_top = -_resume_btn.custom_minimum_size.y * 0.5
	_resume_btn.offset_bottom = _resume_btn.custom_minimum_size.y * 0.5
	layer.add_child(_resume_btn)
	_text_nodes.append([_resume_btn, "pause.resume"])

	visible = false
	Settings.changed.connect(_on_settings_changed)
	_refresh_text()


func _button(key: String, handler: Callable, ask: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(MSTheme.px(BUTTON_W), MSTheme.button_h())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func() -> void: UiSounds.click())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if ask:  # a wrong tap must not lose the race (UX-09): the first press asks, the second acts
		b.pressed.connect(_ask.bind(b, handler))
		b.focus_exited.connect(_disarm)
	else:
		b.pressed.connect(handler)
	MSTheme.press_feedback(b)
	_column.add_child(b)
	_text_nodes.append([b, key])
	return b


func _ask(b: Button, handler: Callable) -> void:
	if _asking == b:
		_disarm()
		handler.call()
		return
	_disarm()
	_asking = b
	_ask_gen += 1
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, MSTheme.DANGER)
	_refresh_text()
	var gen: int = _ask_gen
	get_tree().create_timer(CONFIRM_S, true, false, true).timeout.connect(func() -> void:
		if gen == _ask_gen:
			_disarm())


## Back to the plain label (time up, focus moved, menu closed or language changed).
func _disarm() -> void:
	if _asking == null:
		return
	var b: Button = _asking
	_asking = null
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.remove_theme_color_override(c)
	_refresh_text()


func is_asking() -> bool:
	return _asking != null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _settings == null:
		if _open:
			resume()
		else:
			pause()
		get_viewport().set_input_as_handled()


func is_paused_menu_open() -> bool:
	return _open


func pause() -> void:
	if _open:
		return
	_open = true
	visible = true
	_disarm()
	get_tree().paused = not _keeps_running
	MusicPlayer.get_instance().duck(-8.0)
	_resume_btn.grab_focus()
	MSTheme.stagger([_title, _restart_btn, _reset_btn, _settings_btn, _quit_btn, _resume_btn])


func resume() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_disarm()
	get_tree().paused = false
	MusicPlayer.get_instance().unduck()
	resumed.emit()


func _refresh_text() -> void:
	_title.text = I18n.t("pause.title")
	_note.text = I18n.t("pause.online_note")
	for pair: Array in _text_nodes:
		(pair[0] as Button).text = I18n.t(pair[1] + (".ask" if pair[0] == _asking else ""))


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		_refresh_text()


## Online race: the race keeps running under this menu, and restart is not possible (no new grid).
func set_keeps_running(on: bool) -> void:
	_keeps_running = on
	_restart_btn.visible = not on
	_note.visible = on


func _on_reset() -> void:
	resume()
	reset_requested.emit()


func _on_resume() -> void:
	resume()


func _on_restart() -> void:
	MusicPlayer.get_instance().unduck()
	get_tree().paused = false
	_open = false
	visible = false
	if restart_requested.get_connections().is_empty():
		Router.reload()
	restart_requested.emit()


func _on_quit() -> void:
	MusicPlayer.get_instance().unduck()
	get_tree().paused = false
	_open = false
	visible = false
	if quit_requested.get_connections().is_empty():
		Router.goto(MENU_SCENE)
	quit_requested.emit()


func _on_settings() -> void:
	if not ResourceLoader.exists(SETTINGS_SCENE):
		return
	var packed: PackedScene = load(SETTINGS_SCENE) as PackedScene
	var s: SettingsMenu = packed.instantiate() as SettingsMenu
	s.overlay = true
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	s.closed.connect(_on_settings_closed)
	_settings = s
	_centre.visible = false
	add_child(s)


func _on_settings_closed() -> void:
	_settings = null
	_centre.visible = true
	_resume_btn.grab_focus()
