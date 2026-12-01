extends Control
## Free race setup, a modal panel over the career screen: track (only tracks with an unlocked event), time of day,
## direction and rival count, then START hands the RaceConfig to the loading card. Logic lives in core/free_race.gd;
## GameState pays 25% of the base event and keeps no stars or record. No class_name: EventSelect preloads this file.
## store: the GameState to read (null = the autoload). nav: scene change, tests swap in a recorder.

const FREE: GDScript = preload("res://core/free_race.gd")
const RACE_SCENE: String = "res://race/race_scene.tscn"
const TITLE_PX: int = 40
const SUB_PX: int = 16
const CAPTION_PX: int = 16
const VALUE_PX: int = 24
const NOTE_PX: int = 18
const PANEL_W: float = 760.0
const LABEL_W: float = 220.0
const VALUE_W: float = 300.0

signal closed

var store: Node = null
var nav: Callable = Router.goto

var _tracks: Array[String] = []
var _track_i: int = 0
var _tod_i: int = 2  ## night
var _reverse: bool = false
var _rivals: int = FREE.DEFAULT_RIVALS
var _value_labels: Array[Label] = []
var _reward_label: Label
var _laps_label: Label
var _start_btn: Button
var _first_focus: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tracks = FREE.available_tracks(_gs())
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MSTheme.card(Color(0.063, 0.071, 0.086, 0.97), MSTheme.BORDER))
	panel.custom_minimum_size.x = PANEL_W * MSTheme.k()
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	panel.add_child(v)
	v.add_child(MSTheme.make_label(I18n.t("free.title"), "display", MSTheme.px(TITLE_PX), MSTheme.TEXT))
	var sub: Label = MSTheme.make_label(I18n.t("free.sub"), "tracked", MSTheme.px(SUB_PX), MSTheme.MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	if _tracks.is_empty():
		v.add_child(MSTheme.make_label(I18n.t("free.none"), "body", MSTheme.px(NOTE_PX), MSTheme.DANGER))
	else:
		_stepper(v, "free.track")
		_stepper(v, "free.tod")
		_stepper(v, "free.direction")
		_stepper(v, "free.rivals")
		_laps_label = MSTheme.make_label("", "tracked", MSTheme.px(CAPTION_PX), MSTheme.MUTED)
		v.add_child(_laps_label)
		_reward_label = MSTheme.make_label("", "body", MSTheme.px(NOTE_PX), MSTheme.GOLD)
		_reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(_reward_label)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	v.add_child(foot)
	var back: Button = _button(foot, I18n.t("common.back"), close, false)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(spacer)
	_start_btn = _button(foot, I18n.t("event.start"), start, true)
	_start_btn.disabled = _tracks.is_empty()
	_refresh()
	if _first_focus != null:
		_first_focus.grab_focus()
	else:
		back.grab_focus()


# --- options (public: tests drive these) -----------------------------------------------------------------

func get_track() -> String:
	return _tracks[_track_i] if not _tracks.is_empty() else ""


func get_tod() -> String:
	return FREE.TODS[_tod_i]


func is_reverse() -> bool:
	return _reverse


func get_rivals() -> int:
	return _rivals


func track_count() -> int:
	return _tracks.size()


## Moves option row (0 track, 1 time of day, 2 direction, 3 rivals) by delta, wrapping at both ends.
func step(row: int, delta: int) -> void:
	match row:
		0:
			if not _tracks.is_empty():
				_track_i = posmod(_track_i + delta, _tracks.size())
		1:
			_tod_i = posmod(_tod_i + delta, FREE.TODS.size())
		2:
			_reverse = not _reverse
		3:
			_rivals = FREE.MIN_RIVALS + posmod(_rivals - FREE.MIN_RIVALS + delta, FREE.MAX_RIVALS - FREE.MIN_RIVALS + 1)
	_refresh()


## The RaceConfig the current options start, null when no track is open.
func build_config() -> RaceConfig:
	return FREE.build(_gs(), get_track(), get_tod(), _reverse, _rivals)


## Cash a win pays with the current options.
func win_payout() -> int:
	return FREE.payout(FREE.base_event(_gs(), get_track()), 1, GameState.REWARD_CASH)


func start() -> void:
	var cfg: RaceConfig = build_config()
	if cfg == null:
		return
	var gs: Node = _gs()
	gs.free_race_ctx = FREE.context(gs, get_track(), get_tod(), _reverse, _rivals)
	UiSounds.click()
	nav.call(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, {RaceScene.CONFIG_PARAM: cfg}))


func close() -> void:
	closed.emit()
	queue_free()


# --- build ---------------------------------------------------------------------------------------------

func _gs() -> Node:
	return store if store != null else GameState


## One option row: caption, previous button, value, next button. Rows are built in step() order.
func _stepper(parent: Container, caption_key: String) -> void:
	var row_i: int = _value_labels.size()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	parent.add_child(h)
	var cap: Label = MSTheme.make_label(I18n.t(caption_key), "tracked", MSTheme.px(CAPTION_PX), MSTheme.MUTED)
	cap.custom_minimum_size.x = LABEL_W * MSTheme.k()
	h.add_child(cap)
	var prev: Button = _arrow(h, "<", row_i, -1)
	var val: Label = MSTheme.make_label("", "bold", MSTheme.px(VALUE_PX), MSTheme.TEXT)
	val.custom_minimum_size.x = VALUE_W * MSTheme.k()
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(val)
	_arrow(h, ">", row_i, 1)
	_value_labels.append(val)
	if _first_focus == null:
		_first_focus = prev


func _arrow(parent: Container, text: String, row: int, delta: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(MSTheme.button_h(), MSTheme.button_h())
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(step.bind(row, delta))
	parent.add_child(b)
	return b


func _button(parent: Container, text: String, handler: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W * (0.75 if primary else 0.5), MSTheme.button_h())
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
	parent.add_child(b)
	return b


func _refresh() -> void:
	if _tracks.is_empty() or _value_labels.size() < 4:
		return
	_value_labels[0].text = I18n.t(FREE.TRACK_NAME_KEYS[get_track()])
	_value_labels[1].text = I18n.t("tod." + get_tod())
	_value_labels[2].text = I18n.t("free.reverse" if _reverse else "free.forward")
	_value_labels[3].text = str(_rivals)
	var cfg: RaceConfig = build_config()
	_laps_label.text = (I18n.t("free.laps") % cfg.laps) if cfg != null else ""
	_reward_label.text = I18n.t("free.reward") % RaceHUD.money(win_payout())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
