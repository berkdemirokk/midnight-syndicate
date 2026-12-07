class_name RecordsScreen
extends Control
## Personal records, one row per career event: best time (race) or best drift score, best position, stars and the car
## of that best result. Data: GameState.career_record. Local only, no online ranking. Back returns to the main menu.
## store: the GameState to read (null = the autoload). Tests and captures pass a temporary profile.

const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const EDGE_PX: float = 96.0
const EDGE_Y_PX: float = 56.0
const TITLE_PX: int = 40
const HEAD_PX: int = 16
const ROW_PX: int = 22
const ROW_W: float = 1040.0
const COL_EVENT_W: float = 380.0
const COL_BEST_W: float = 220.0
const COL_STARS_W: float = 120.0
const COL_CAR_W: float = 320.0
const ROW_GAP_PX: int = 6
const MAX_STARS: int = 3
const GOALS: GDScript = preload("res://core/goals.gd")
const STAR_PIPS: GDScript = preload("res://ui/theme/star_pips.gd")  ## drawn stars: the brand fonts have no star glyph

var store: Node = null
var nav: Callable = Router.goto  ## scene change; tests swap in a recorder so the runner scene stays

var _col: VBoxContainer
var _list: VBoxContainer
var _back_btn: Button
var _header_row: Control
var _tab_records: Button
var _tab_goals: Button
var _goals_note: Label
var _goals_mode: bool = false  ## the GOALS tab is showing instead of the records


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new(0.7))
	var ins: Vector4 = MSTheme.safe_insets()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(ins.x + EDGE_PX * 0.6))
	margin.add_theme_constant_override("margin_top", int(ins.y + EDGE_Y_PX))
	margin.add_theme_constant_override("margin_right", int(ins.z + EDGE_PX * 0.6))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + EDGE_Y_PX))
	add_child(margin)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	margin.add_child(_col)
	_col.add_child(MSTheme.make_label(I18n.t("records.title"), "display", MSTheme.px(TITLE_PX), MSTheme.TEXT))
	_col.add_child(_tabs())
	_header_row = _header()
	_col.add_child(_header_row)
	_goals_note = MSTheme.make_label("", "tracked", MSTheme.px(HEAD_PX), MSTheme.MUTED)
	_goals_note.visible = false
	_col.add_child(_goals_note)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_col.add_child(scroll)
	ScrollFade.attach(scroll)  # a row cut by the bottom edge reads as "more below"
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", ROW_GAP_PX)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_back_btn = Button.new()
	_back_btn.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W, MSTheme.button_h())
	_back_btn.pressed.connect(func() -> void: UiSounds.click())
	_back_btn.pressed.connect(_on_back)
	_col.add_child(_back_btn)
	populate()
	_back_btn.grab_focus()


## Fills the list from the store. Safe to call again.
func populate() -> void:
	_back_btn.text = I18n.t("common.back")
	_tab_records.text = I18n.t("records.title")
	_tab_goals.text = I18n.t("goals.title")
	# Selected tab = pressed toggle, as on the settings tabs: records has no primary action (brand rule).
	_tab_records.set_pressed_no_signal(not _goals_mode)
	_tab_goals.set_pressed_no_signal(_goals_mode)
	_header_row.visible = not _goals_mode
	_goals_note.visible = _goals_mode
	for c: Node in _list.get_children():
		c.queue_free()
	var gs: Node = store if store != null else GameState
	if _goals_mode:
		_populate_goals(gs)
		return
	var any: bool = false
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var rec: Dictionary = gs.career_record(id)
		if not rec.is_empty():
			any = true
		_list.add_child(_row(id, rec))
	if not any:
		var empty: Label = MSTheme.make_label(I18n.t("records.empty"), "body", MSTheme.px(ROW_PX), MSTheme.MUTED)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(empty)


## Switches between the records list and the goals list. Showing goals pays the cash of goals completed outside a race
## (a car bought, a part maxed) and names the amount in the note line.
func show_goals(on: bool) -> void:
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
	card.add_theme_stylebox_override("panel", MSTheme.card(MSTheme.PANEL_BG, MSTheme.tint(MSTheme.GO, 0.5) if done else MSTheme.BORDER))
	card.custom_minimum_size = Vector2(ROW_W * MSTheme.k(), 0.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	card.add_child(row)
	var text := VBoxContainer.new()
	text.custom_minimum_size = Vector2(COL_EVENT_W * 1.6 * MSTheme.k(), 0.0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(_cell(I18n.t(GOALS.name_key(id)), COL_EVENT_W * 1.6, ROW_PX, MSTheme.GO if done else MSTheme.TEXT, "bold"))
	var desc: Label = _cell(I18n.t(GOALS.desc_key(id)), COL_EVENT_W * 1.6, HEAD_PX, MSTheme.MUTED, "body")
	desc.clip_text = false
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(desc)
	var state: String = I18n.t("goals.done") if done else ("%d / %d" % [prog.x, prog.y] if prog.y > 1 else "")
	row.add_child(_cell(state, COL_STARS_W, ROW_PX, MSTheme.GO if done else MSTheme.TITANIUM, "digits"))
	var cash: Label = _cell(RaceHUD.money(GOALS.reward(id)), COL_BEST_W * 0.8, ROW_PX, MSTheme.GOLD if not done else MSTheme.MUTED, "digits")
	cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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
	h.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	_tab_records = _tab_button(h, show_goals.bind(false))
	_tab_goals = _tab_button(h, show_goals.bind(true))
	return h


func _tab_button(parent: Container, handler: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W * 0.6, MSTheme.button_h())
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	parent.add_child(b)
	return b


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	row.add_child(_cell(I18n.t("records.col_event"), COL_EVENT_W, HEAD_PX, MSTheme.MUTED, "tracked"))
	row.add_child(_cell(I18n.t("records.col_best"), COL_BEST_W, HEAD_PX, MSTheme.MUTED, "tracked"))
	row.add_child(_cell(I18n.t("records.col_stars"), COL_STARS_W, HEAD_PX, MSTheme.MUTED, "tracked"))
	row.add_child(_cell(I18n.t("records.col_car"), COL_CAR_W, HEAD_PX, MSTheme.MUTED, "tracked"))
	return row


func _row(id: String, rec: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", MSTheme.card(MSTheme.PANEL_BG, MSTheme.BORDER))
	card.custom_minimum_size = Vector2(ROW_W * MSTheme.k(), 0.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	card.add_child(row)
	var has: bool = not rec.is_empty()
	row.add_child(_cell(I18n.t(EventCatalog.name_key(id)), COL_EVENT_W, ROW_PX, MSTheme.TEXT, "bold"))
	row.add_child(_cell(best_text(id, rec) if has else I18n.t("records.none"), COL_BEST_W, ROW_PX, MSTheme.RED if has else MSTheme.MUTED, "digits"))
	var stars: int = clampi(int(rec.get("stars", 0)), 0, MAX_STARS)
	var star_cell := HBoxContainer.new()
	star_cell.custom_minimum_size = Vector2(COL_STARS_W * MSTheme.k(), 0.0)
	star_cell.add_theme_constant_override("separation", MSTheme.GRID_PX)
	var pips: Control = STAR_PIPS.new(MSTheme.px(ROW_PX * 0.9), MAX_STARS)
	pips.call("set_earned", stars)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	star_cell.add_child(pips)
	star_cell.add_child(_cell("%d/%d" % [stars, MAX_STARS], COL_STARS_W * 0.4, ROW_PX, MSTheme.MUTED, "digits"))
	row.add_child(star_cell)
	var car: String = str(rec.get("car", ""))
	row.add_child(_cell(car_name(car) if has else I18n.t("records.none"), COL_CAR_W, ROW_PX, MSTheme.TEXT if has else MSTheme.MUTED, "body"))
	return card


func _cell(text: String, w: float, px: int, col: Color, kind: String) -> Label:
	var l: Label = MSTheme.make_label(text, kind, MSTheme.px(px), col)
	l.custom_minimum_size = Vector2(w * MSTheme.k(), 0.0)
	l.clip_text = true
	return l


func _on_back() -> void:
	nav.call(MENU_SCENE, {})
