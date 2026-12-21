class_name RecordsScreen
extends Control
## Personal records, one row per career event: best time (race) or best drift score, best position, stars and the car
## of that best result. Data: GameState.career_record. Local only, no online ranking. Back returns to the main menu.
## store: the GameState to read (null = the autoload). Tests and captures pass a temporary profile.

const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const BEST_W: float = 340.0  ## the time column; wide enough for "12:34.567" at TYPE_TITLE
const STARS_W: float = 230.0
const TAB_W: float = 360.0
const MAX_STARS: int = 3
const STAGGER_MAX: int = 10
const GOALS: GDScript = preload("res://core/goals.gd")
const STAR_PIPS: GDScript = preload("res://ui/theme/star_pips.gd")  ## drawn stars: the brand fonts have no star glyph

var store: Node = null
var nav: Callable = Router.goto  ## scene change; tests swap in a recorder so the runner scene stays

var _scroll := ScrollContainer.new()
var _list: VBoxContainer
var _back_btn: Button  ## the screen header's BACK
var _tab_records: Button
var _tab_goals: Button
var _tabs_row: Control
var _goals_note: Label
var _goals_mode: bool = false  ## the GOALS tab is showing instead of the records


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new(0.7))
	var ins: Vector4 = MSTheme.safe_insets()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", int(ins.x + MSTheme.px(MSTheme.SP_XL)))
	margin.add_theme_constant_override("margin_top", int(MSTheme.header_bottom()))
	margin.add_theme_constant_override("margin_right", int(ins.z + MSTheme.px(MSTheme.SP_2XL)))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + MSTheme.px(MSTheme.SP_L)))
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_M))
	margin.add_child(col)
	_tabs_row = _tabs()
	col.add_child(_tabs_row)
	_goals_note = MSTheme.make_label("", "tracked", MSTheme.px(MSTheme.TYPE_LABEL), MSTheme.TITANIUM)
	_goals_note.visible = false
	_goals_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_goals_note)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 20  # a finger drag that starts on a row scrolls the list (UX-02)
	col.add_child(_scroll)
	ScrollFade.attach(_scroll)  # a row cut by the bottom edge reads as "more below"
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	var head: Dictionary = MSTheme.screen_header(self, I18n.t("records.title"), _on_back)
	_back_btn = head["back"]
	populate()  # no grab_focus on BACK: its focus ring drew a boxed outline no other screen's back button has (V4-UI-03)
	var enter: Array = [_tabs_row]
	enter.append_array(_list.get_children().slice(0, STAGGER_MAX))
	MSTheme.stagger(enter)


## Fills the list from the store. Safe to call again.
func populate() -> void:
	_tab_records.text = I18n.t("records.title")
	_tab_goals.text = I18n.t("goals.title")
	# Selected tab = pressed toggle, as on the settings tabs: records has no primary action (brand rule).
	_tab_records.set_pressed_no_signal(not _goals_mode)
	_tab_goals.set_pressed_no_signal(_goals_mode)
	_goals_note.visible = _goals_mode
	for c: Node in _list.get_children():
		c.queue_free()
	var gs: Node = store if store != null else GameState
	if _goals_mode:
		_populate_goals(gs)
		return
	var any: bool = false
	var best_i: int = -1  ## the best row (most stars, first on a tie) gets the accent edge
	var best_stars: int = 0
	for i: int in EventCatalog.count():
		var rec: Dictionary = gs.career_record(EventCatalog.id_at(i))
		if not rec.is_empty():
			any = true
		if int(rec.get("stars", 0)) > best_stars:
			best_stars = int(rec["stars"])
			best_i = i
	if not any:
		var empty: Label = MSTheme.make_label(I18n.t("records.empty"), "body", MSTheme.px(MSTheme.TYPE_BODY), MSTheme.TITANIUM)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(empty)
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		_list.add_child(_row(i + 1, id, gs.career_record(id), i == best_i))


## Switches between the records list and the goals list. Showing goals pays the cash of goals completed outside a race
## (a car bought, a part maxed) and names the amount in the note line.
func show_goals(on: bool) -> void:
	if _goals_mode != on:
		_scroll.scroll_vertical = 0
	_goals_mode = on
	populate()


func is_goals_mode() -> bool:
	return _goals_mode


func _populate_goals(gs: Node) -> void:
	var claim: Dictionary = gs.claim_goals()
	var done_n: int = gs.goals_done_count()
	_goals_note.text = I18n.t("goals.summary") % [done_n, GOALS.count()]
	if int(claim["cash"]) > 0:
		_goals_note.text += "   " + I18n.t("goals.claimed") % RaceHUD.money(int(claim["cash"]))
	var order: Array[String] = []
	for pass_done: bool in [false, true]:  # open goals first, done ones below
		for i: int in GOALS.count():
			var id: String = GOALS.id_at(i)
			if gs.is_goal_done(id) == pass_done:
				order.append(id)
	for id: String in order:
		_list.add_child(_goal_row(id, gs.is_goal_done(id), gs.goal_progress(id)))


func _goal_row(id: String, done: bool, prog: Vector2i) -> Control:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # a drag that starts on a row reaches the ScrollContainer
	card.add_theme_stylebox_override("panel", MSTheme.edged(MSTheme.PANEL_BG, MSTheme.GO) if done else MSTheme.card(MSTheme.PANEL_BG, MSTheme.BORDER))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	card.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(_wrap(I18n.t(GOALS.name_key(id)), "bold", MSTheme.TYPE_HEADING, MSTheme.GO if done else MSTheme.TEXT))
	text.add_child(_wrap(I18n.t(GOALS.desc_key(id)), "body", MSTheme.TYPE_LABEL, MSTheme.MUTED))
	var state: String = I18n.t("goals.done") if done else ("%d / %d" % [prog.x, prog.y] if prog.y > 1 else "")
	var st: Label = MSTheme.make_label(state, "digits", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.GO if done else MSTheme.TITANIUM)
	st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(st)
	var cash: Label = MSTheme.make_label(RaceHUD.money(GOALS.reward(id)), "digits", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.GOLD if not done else MSTheme.MUTED)
	cash.custom_minimum_size = Vector2(MSTheme.px(STARS_W), 0.0)
	cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cash)
	return card


func row_count() -> int:
	return _list.get_child_count()


## Text of the best value column for a record (time, score or position), "Not yet" when nothing is recorded.
static func best_text(id: String, rec: Dictionary) -> String:
	if EventCatalog.is_score_event(id) and float(rec.get("best_score", 0.0)) > 0.0:
		return I18n.t("records.score") % int(rec["best_score"])
	if float(rec.get("best_time", 0.0)) > 0.0:
		return RaceHUD.fmt_time(float(rec["best_time"]))
	if int(rec.get("best_position", 0)) > 0:
		return I18n.t("records.pos") % int(rec["best_position"])
	return I18n.t("records.none")


static func car_name(car_id: String) -> String:
	if car_id.is_empty():
		return I18n.t("records.none")
	if CarBrands.brand_id(car_id) != "":
		return CarBrands.display_name(car_id)  # "Brand Model"
	var path: String = CarCatalog.spec_path(car_id)
	if path.is_empty() or not ResourceLoader.exists(path):
		return I18n.t("records.none")  # never a raw car id on screen (a retired or unknown car)
	var spec: Resource = load(path)
	return str(spec.get("display_name")) if spec != null and spec.get("display_name") is String else car_id


func _tabs() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)  # one segmented control: the two halves touch
	_tab_records = _tab_button(h, show_goals.bind(false))
	_tab_goals = _tab_button(h, show_goals.bind(true))
	return h


## A tab is a toggle: the selected one wears the red edge, the other a quiet plate.
func _tab_button(parent: Container, handler: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(MSTheme.px(TAB_W), MSTheme.button_h())
	b.add_theme_font_override("font", MSTheme.font("bold"))
	b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(MSTheme.TYPE_HEADING)))
	var plate: StyleBoxFlat = MSTheme.card(MSTheme.PANEL_BG, MSTheme.BORDER)
	var picked: StyleBoxFlat = MSTheme.edged(MSTheme.GRAPHITE_3, MSTheme.ACCENT)
	for state: String in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(state, plate)
	for state: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, picked)
	b.add_theme_color_override("font_color", MSTheme.TITANIUM)
	for c: String in ["font_pressed_color", "font_hover_pressed_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c, MSTheme.PEARL)
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	MSTheme.press_feedback(b)
	parent.add_child(b)
	return b


## One leaderboard row: rank, event and car, the best time big, the stars.
func _row(rank: int, id: String, rec: Dictionary, is_best: bool) -> Control:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS  # a drag that starts on a row reaches the ScrollContainer
	card.add_theme_stylebox_override("panel", MSTheme.edged(MSTheme.GRAPHITE_3, MSTheme.GO) if is_best else MSTheme.card(MSTheme.PANEL_BG, MSTheme.BORDER))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	card.add_child(row)
	var has: bool = not rec.is_empty()
	var rk: Label = MSTheme.make_label("%02d" % rank, "digits", MSTheme.px(MSTheme.TYPE_HEADING), MSTheme.MUTED)
	rk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(rk)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(_wrap(I18n.t(EventCatalog.name_key(id)), "bold", MSTheme.TYPE_HEADING, MSTheme.PEARL if has else MSTheme.TITANIUM))
	var car: String = str(rec.get("car", ""))
	text.add_child(_wrap(car_name(car) if has else I18n.t("records.none"), "body", MSTheme.TYPE_LABEL, MSTheme.STEEL))
	var best: Label = MSTheme.make_label(best_text(id, rec) if has else I18n.t("records.none"), "digits", MSTheme.px(MSTheme.TYPE_TITLE if has else MSTheme.TYPE_HEADING), MSTheme.PEARL if has else MSTheme.MUTED)
	best.custom_minimum_size = Vector2(MSTheme.px(BEST_W), 0.0)
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	best.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(best)
	var stars: int = clampi(int(rec.get("stars", 0)), 0, MAX_STARS)
	var pips: Control = STAR_PIPS.new(MSTheme.px(MSTheme.TYPE_HEADING), MAX_STARS)
	pips.call("set_earned", stars)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pips)
	return card


## Wrapping label: never clipped, so a longer Turkish string takes a second line.
func _wrap(text: String, kind: String, type_px: int, col: Color) -> Label:
	var l: Label = MSTheme.make_label(text, kind, MSTheme.px(type_px), col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = MSTheme.px(240.0)
	return l


func _on_back() -> void:
	nav.call(MENU_SCENE, {})
