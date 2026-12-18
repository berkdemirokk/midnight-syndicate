class_name PursuitSelect
extends Control
## Pursuit run select, opened from the main menu. Lists the open pursuit runs (EventCatalog rows with "pursuit" and
## "open"), one button each, and starts the picked run through Router with its RaceConfig. Tests swap nav for a recorder.

const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const PANEL_MIN_W: float = 560.0

var nav: Callable = Router.goto  ## scene change; tests swap in a recorder
var _list: VBoxContainer
var _back: Button
var _selected: String = ""
var _cards: Dictionary = {}  ## event id -> Button
var _d_name: Label
var _d_rules: Label
var _d_how: Label
var _d_best: Label
var _d_mult: Label
var _d_caption: Label
var _start_btn: Button


## Ids of the open pursuit runs, in catalog order. Pure data, so tests and the menu agree.
static func run_ids() -> Array[String]:
	var out: Array[String] = []
	for ev: Dictionary in EventCatalog.EVENTS:
		if bool(ev.get("pursuit", false)) and bool(ev.get("open", false)):
			out.append(str(ev["id"]))
	return out


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new(0.0, 0.7))
	var head: Dictionary = MSTheme.screen_header(self, I18n.t("pursuit.select.title"), back)
	_back = head["back"] as Button
	var ins: Vector4 = MSTheme.safe_insets()
	var body := HBoxContainer.new()
	body.name = "Body"
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = ins.x + MSTheme.px(MSTheme.SP_XL)
	body.offset_right = -(ins.z + MSTheme.px(MSTheme.SP_2XL))
	body.offset_top = MSTheme.header_bottom()
	body.offset_bottom = -(ins.w + MSTheme.px(MSTheme.SP_L))
	body.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_XL))
	add_child(body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 3.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 20  # a finger drag that starts on a card scrolls the list (UX-02)
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var first_open: String = ""
	# UX-V-POLICE6: five whole rows hid the sixth run behind a thin scroll bar. Size the cards so five and a half show: the
	# sixth peeks out under the fifth and says there is more (never below the height the two text lines need).
	var rows_n: int = run_ids().size()
	var gap: float = float(MSTheme.px(MSTheme.SP_M))
	var avail: float = get_viewport_rect().size.y - MSTheme.header_bottom() - (ins.w + MSTheme.px(MSTheme.SP_L))
	var card_h: float = maxf(MSTheme.button_h() * 1.15, MSTheme.px(MSTheme.TYPE_TITLE + MSTheme.TYPE_LABEL + MSTheme.SP_XL))
	if rows_n > 5:
		card_h = maxf(MSTheme.px(MSTheme.TYPE_TITLE + MSTheme.TYPE_LABEL + MSTheme.SP_M), (avail - 5.0 * gap) / 5.5)
	for id: String in run_ids():
		var b := Button.new()
		b.name = "Run_" + id
		b.custom_minimum_size = Vector2(0.0, card_h)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # the press also reaches the ScrollContainer, so a drag scrolls
		b.disabled = not GameState.is_event_unlocked(id)
		_fill_card(b, id)
		b.set_meta("event_id", id)
		b.pressed.connect(func() -> void: UiSounds.click())
		b.pressed.connect(select.bind(id))
		MSTheme.press_feedback(b)
		_list.add_child(b)
		_cards[id] = b
		if not b.disabled and (first_open.is_empty() or EventCatalog.reward_multiplier(id) < EventCatalog.reward_multiplier(first_open)):
			first_open = id  # the easiest open run (lowest reward multiplier) is preselected, not the hardest one
	var panel := PanelContainer.new()
	panel.name = "Detail"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 2.0
	panel.custom_minimum_size = Vector2(MSTheme.px(PANEL_MIN_W), 0.0)
	body.add_child(panel)
	_build_detail(panel)
	var ids: Array[String] = run_ids()
	select(first_open if not first_open.is_empty() else (ids[0] if not ids.is_empty() else ""))
	if not first_open.is_empty():
		(_cards[first_open] as Button).grab_focus()
	else:
		_back.grab_focus()
	var items: Array = _cards.values()
	items.append(panel)
	MSTheme.stagger(items)


## Right panel: the picked run big, its rules, the reward multiplier in gold and START bottom-right.
func _build_detail(panel: PanelContainer) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	panel.add_child(col)
	_d_name = MSTheme.make_label("", "slant", MSTheme.px(MSTheme.TYPE_DISPLAY), MSTheme.TEXT)
	_d_name.name = "DetailName"
	_d_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_d_name)
	_d_rules = MSTheme.make_label("", "body", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.TITANIUM)
	_d_rules.name = "DetailRules"
	_d_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_d_rules)
	_d_best = MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.TITANIUM)
	_d_best.name = "DetailBest"
	col.add_child(_d_best)
	_d_how = MSTheme.make_label(I18n.t("pursuit.how"), "body", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	_d_how.name = "DetailHow"
	_d_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_d_how)  # fills the empty middle of the panel: how a run is won
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)
	_d_mult = MSTheme.make_label("", "digits", MSTheme.px(MSTheme.TYPE_DISPLAY), MSTheme.GOLD)
	_d_mult.name = "DetailReward"
	col.add_child(_d_mult)
	_d_caption = MSTheme.make_label(I18n.t("pursuit.reward"), "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	col.add_child(_d_caption)
	_start_btn = Button.new()
	_start_btn.name = "Start"
	_start_btn.theme_type_variation = &"PrimaryButton"
	_start_btn.text = I18n.t("event.start")
	_start_btn.custom_minimum_size = Vector2(MSTheme.px(320.0), MSTheme.button_h() * 1.15)
	_start_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_start_btn.add_theme_font_override("font", MSTheme.font("slant"))
	_start_btn.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_HEADING)))
	_start_btn.pressed.connect(func() -> void: UiSounds.click())
	_start_btn.pressed.connect(func() -> void: start_run(_selected))
	MSTheme.press_feedback(_start_btn)
	col.add_child(_start_btn)


## short: the survive time alone ("2:30"). A card has one line of about 690 px on a phone, where the whole goal was cut
## off with an ellipsis; the run's name says the rule there, and the detail panel shows the goal in full.
func _goal(ev: Dictionary, short: bool = false) -> String:
	if ev.has("survive_s"):
		var mmss: Array = [int(ev["survive_s"]) / 60, int(ev["survive_s"]) % 60]
		return "%d:%02d" % mmss if short else I18n.t("pursuit.goal.survive") % mmss
	return I18n.t("pursuit.goal.escape")


func _meta(ev: Dictionary, short: bool = false) -> String:
	return "%s  \u00b7  %s  \u00b7  %s" % [I18n.t("place." + str(ev.get("place", "ortakoy"))), I18n.t("tod." + str(ev.get("tod", "night"))), _goal(ev, short)]


## Marks one run as picked (red edge) and shows it in the detail panel. A tap on a card only picks; START starts.
func select(id: String) -> void:
	_selected = id
	for cid: String in _cards:
		var b: Button = _cards[cid]
		for state: String in ["normal", "hover", "pressed"]:
			if cid == id:
				b.add_theme_stylebox_override(state, MSTheme.edged(MSTheme.GRAPHITE_3, MSTheme.ACCENT))
			else:
				b.remove_theme_stylebox_override(state)
	if id.is_empty():
		return
	var ev: Dictionary = EventCatalog.find(id)
	_d_name.text = I18n.t(EventCatalog.name_key(id))
	_d_rules.text = _meta(ev)
	var best: float = GameState.best_time(id)
	_d_best.text = "%s  %s" % [I18n.t("event.best"), RaceHUD.fmt_time(best)] if best > 0.0 else ""
	_d_best.visible = best > 0.0
	_d_mult.text = "x" + I18n.decimal(EventCatalog.reward_multiplier(id), 2)
	_start_btn.disabled = not GameState.is_event_unlocked(id)


## Run card: the name, a meta line (place, time of day, goal) and the reward multiplier on the right in gold. The
## labels ignore the mouse, so the button underneath takes the press.
func _fill_card(b: Button, id: String) -> void:
	var ev: Dictionary = EventCatalog.find(id)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = MSTheme.px(MSTheme.SP_L)
	row.offset_right = -MSTheme.px(MSTheme.SP_L)
	b.add_child(row)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var name_l: Label = MSTheme.make_label(I18n.t(EventCatalog.name_key(id)), "display", MSTheme.px(MSTheme.TYPE_TITLE), MSTheme.PEARL, false, true)  # fit: a long name shrinks, it never pushes the multiplier past the card
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_l.clip_text = true
	col.add_child(name_l)
	var meta_l: Label = MSTheme.make_label(_meta(ev, true), "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.STEEL)
	meta_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_l.clip_text = true
	meta_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(meta_l)
	var mult_l: Label = MSTheme.make_label("x" + I18n.decimal(EventCatalog.reward_multiplier(id), 2), "digits", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.GOLD)
	mult_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mult_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mult_l)


## Starts one pursuit run through Router with its config (no config for a locked run).
func start_run(id: String) -> void:
	if not GameState.is_event_unlocked(id):
		return
	nav.call(EventSelect.RACE_SCENE, {RaceScene.CONFIG_PARAM: EventCatalog.config_for(id)})


func back() -> void:
	nav.call(MENU_SCENE, {})
