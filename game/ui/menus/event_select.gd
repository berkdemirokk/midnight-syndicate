class_name EventSelect
extends Control
## Career event list: lock state, stars, best time and rewards per event, a detail panel for the selected one,
## START and BACK. START hands the event's RaceConfig to race_scene through Router params["config"].
## Draw cost: like ResultsScreen, containers only place empty slots and invisible-label buttons; one canvas item
## (the Board) paints every panel, star and text in passes, so the screen is the backdrop plus a handful of draws.
## Keyboard and controller: up/down moves through the rows (the focused row is the selected one), accept on a row
## jumps to START. Touch: tap a row to select, tap START.

const RACE_SCENE: String = "res://race/race_scene.tscn"
const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const DESKTOP_WINDOW_ROWS: int = 10
const PHONE_WINDOW_ROWS: int = 4  ## rows shown at once on a phone: 44 pt rows do not fit ten at a time
const TITLE_PX: int = 40
const SUB_PX: int = 18
const ROW_PX: int = 22
const ROW_INFO_PX: int = 15
const DETAIL_TITLE_PX: int = 32
const VAL_PX: int = 26
const ROW_W: float = 760.0
const ROW_H: float = 56.0  ## ten events (Arden Bay + Istanbul) fit above the Back/Start bar on desktop
const ACCENT_W: float = 6.0
const ROW_GAP_PX: float = 6.0
const DETAIL_MIN_W: float = 520.0
const EDGE_PX: float = 96.0
const EDGE_Y_PX: float = 56.0
const NUM_W: float = 64.0
const STAR_R: float = 11.0
const STAR_STEP: float = 30.0
const DETAIL_STAR_R: float = 18.0
const FOCUS_PX: float = 2.0
const RULE_LINES: int = 3
const ROUTE_PTS: int = 64  ## vertices of the stylised route preview
const ROUTE_WIDTH: float = 4.0
const ARROW_R: float = 16.0
const STAR_OFF: Color = Color(0.541, 0.580, 0.651, 0.3)

## The single canvas item the screen paints into.
class Board:
	extends Control
	var painter: Callable

	func _draw() -> void:
		painter.call(self)


var _board: Board
var _title_slot: Control
var _sub_slot: Control
var _detail_slot: Control
var _title: HudText
var _subtitle: HudText
var _row_btns: Array[Button] = []
var _row_num: Array[HudText] = []
var _row_name: Array[HudText] = []
var _row_info: Array[HudText] = []
var _row_lock: Array[HudText] = []
var _d_title: HudText
var _d_state: HudText
var _d_caps: Array[HudText] = []  ## rival level, laps, rivals, winner pays, best time
var _d_vals: Array[HudText] = []  ## the matching values; the winner-pays value is cash, _d_rep follows it
var _d_rep: HudText
var _d_rules: Array[HudText] = []
var _all_texts: Array[HudText] = []
var _start_btn: Button
var _back_btn: Button
var _up_btn: Button
var _down_btn: Button
var _win: int = 0  ## first visible row (phone only)
var _buttons: Array[Button] = []
var _text_nodes: Array = []  ## [button, i18n key]
var _sel: int = 0


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new(0.0, 0.7))
	_board = Board.new()
	_board.painter = _paint_board
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)

	var ins: Vector4 = MSTheme.safe_insets()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(ins.x + EDGE_PX))
	margin.add_theme_constant_override("margin_top", int(ins.y + EDGE_Y_PX))
	margin.add_theme_constant_override("margin_right", int(ins.z + EDGE_PX))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + EDGE_Y_PX))
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	margin.add_child(col)

	_title = _text("bold", TITLE_PX, MSTheme.TEXT)
	_subtitle = _text("tracked", SUB_PX, MSTheme.CYAN)
	_title_slot = _slot(col, Vector2(0.0, _title.height()))
	_sub_slot = _slot(col, Vector2(0.0, _subtitle.height()))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 4))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", int(ROW_GAP_PX))
	body.add_child(list)
	for i: int in EventCatalog.count():
		_row_btns.append(_row_button(list, i))
		_row_num.append(_text("digits", ROW_PX, MSTheme.CYAN))
		_row_name.append(_text("bold", ROW_PX, MSTheme.TEXT))
		_row_info.append(_text("tracked", ROW_INFO_PX, MSTheme.MUTED))
		_row_lock.append(_text("tracked", ROW_INFO_PX, MSTheme.DANGER))
	_detail_slot = _slot(body, Vector2(DETAIL_MIN_W, 0.0))
	_detail_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_d_title = _text("bold", DETAIL_TITLE_PX, MSTheme.TEXT)
	_d_state = _text("tracked", SUB_PX, MSTheme.DANGER)
	for i: int in 5:
		_d_caps.append(_text("tracked", SUB_PX, MSTheme.MUTED))
		_d_vals.append(_text("digits", VAL_PX, MSTheme.TEXT))
	_d_vals[3].color = MSTheme.AMBER
	_d_rep = _text("digits", VAL_PX, MSTheme.CYAN)
	for i: int in RULE_LINES:
		_d_rules.append(_text("bold", SUB_PX, MSTheme.MUTED))

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	col.add_child(footer)
	_back_btn = _button(footer, "common.back", _on_back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(spacer)
	# Phone: the list shows a window of rows, these two buttons move it (touch has no focus keys).
	_up_btn = _plain_button(footer, Vector2(MSTheme.button_h(), MSTheme.button_h()))
	_up_btn.pressed.connect(_step.bind(-1))
	_down_btn = _plain_button(footer, Vector2(MSTheme.button_h(), MSTheme.button_h()))
	_down_btn.pressed.connect(_step.bind(1))
	_up_btn.visible = true
	_down_btn.visible = true
	_up_btn.focus_mode = Control.FOCUS_ALL
	_start_btn = _button(footer, "event.start", start_race)
	_start_btn.custom_minimum_size.x = MSTheme.BUTTON_MIN_W * 0.75
	_start_btn.theme_type_variation = &"PrimaryButton"
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_start_btn.add_theme_stylebox_override(state, StyleBoxEmpty.new())

	_wire_neighbours()
	_sel = _default_selection()
	_update_window()
	Settings.changed.connect(_on_settings_changed)
	_refresh_text()
	_sort_texts()
	_row_btns[_sel].grab_focus()


# --- public --------------------------------------------------------------------------------------------

func get_selected_id() -> String:
	return EventCatalog.id_at(_sel)


func get_row_count() -> int:
	return _row_btns.size()


func is_start_enabled() -> bool:
	return not _start_btn.disabled


func select(index: int) -> void:
	if index < 0 or index >= _row_btns.size() or index == _sel:
		return
	_sel = index
	_update_window()
	_refresh_text()


## Keep the selected row in a bounded window on both phone and desktop.
func _update_window() -> void:
	var n: int = _row_btns.size()
	var capacity: int = PHONE_WINDOW_ROWS if MSTheme.phone else DESKTOP_WINDOW_ROWS
	_win = clampi(_win, 0, maxi(n - capacity, 0))
	if _sel < _win:
		_win = _sel
	elif _sel >= _win + capacity:
		_win = _sel - capacity + 1
	for i: int in n:
		_row_btns[i].visible = i >= _win and i < _win + capacity
	if _up_btn != null:
		_up_btn.disabled = _sel <= 0
		_down_btn.disabled = _sel >= n - 1
		_start_btn.focus_neighbor_top = _start_btn.get_path_to(_row_btns[_sel])
		_back_btn.focus_neighbor_top = _back_btn.get_path_to(_row_btns[_sel])


func get_visible_row_count() -> int:
	var count: int = 0
	for b: Button in _row_btns:
		if b.visible:
			count += 1
	return count


func is_selected_row_visible() -> bool:
	return _row_btns[_sel].visible


func _step(delta: int) -> void:
	var ni: int = clampi(_sel + delta, 0, _row_btns.size() - 1)
	select(ni)
	UiSounds.click()
	_board.queue_redraw()


## Router params for the selected event: {"config": RaceConfig}. Empty when the event is locked.
func build_start_params() -> Dictionary:
	var id: String = get_selected_id()
	if not GameState.is_event_unlocked(id):
		return {}
	return {RaceScene.CONFIG_PARAM: EventCatalog.config_for(id)}


func start_race() -> void:
	var params: Dictionary = build_start_params()
	if params.is_empty():
		return
	UiSounds.click()
	Router.goto(RACE_SCENE, params)


# --- build ---------------------------------------------------------------------------------------------

func _text(kind: String, px: int, col: Color) -> HudText:
	var t := HudText.new(kind, MSTheme.px(px), col, false)
	_all_texts.append(t)
	return t


func _sort_texts() -> void:
	_all_texts.sort_custom(func(a: HudText, b: HudText) -> bool: return a.size_px < b.size_px)


func _slot(parent: Container, min_size: Vector2) -> Control:
	var s := Control.new()
	s.custom_minimum_size = min_size
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.resized.connect(_board.queue_redraw)
	parent.add_child(s)
	return s


## A button that only takes the layout space and the input; the board paints its look.
func _plain_button(parent: Container, min_size: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = min_size
	var none := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, none)
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited, b.button_down, b.button_up, b.visibility_changed]:
		sig.connect(_board.queue_redraw)
	parent.add_child(b)
	_buttons.append(b)
	return b


func _button(parent: Container, key: String, handler: Callable) -> Button:
	var b: Button = _plain_button(parent, Vector2(MSTheme.BUTTON_MIN_W * 0.5, MSTheme.button_h()))
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	_text_nodes.append([b, key])
	return b


func _row_button(parent: Container, index: int) -> Button:
	var b: Button = _plain_button(parent, Vector2(ROW_W, MSTheme.button_h() if MSTheme.phone else ROW_H))
	b.focus_entered.connect(select.bind(index))
	b.pressed.connect(_on_row_pressed.bind(index))
	return b


## Rows stay in one column; the footer buttons are reached from the first/last row.
func _wire_neighbours() -> void:
	var last: Button = _row_btns[_row_btns.size() - 1]
	last.focus_neighbor_bottom = last.get_path_to(_start_btn)
	_start_btn.focus_neighbor_top = _start_btn.get_path_to(last)
	_back_btn.focus_neighbor_top = _back_btn.get_path_to(last)
	_row_btns[0].focus_neighbor_top = _row_btns[0].get_path_to(_row_btns[0])
	if _up_btn.visible:
		_start_btn.focus_neighbor_left = _start_btn.get_path_to(_down_btn)
		_down_btn.focus_neighbor_left = _down_btn.get_path_to(_up_btn)
		_up_btn.focus_neighbor_left = _up_btn.get_path_to(_back_btn)
		_back_btn.focus_neighbor_right = _back_btn.get_path_to(_up_btn)
		_up_btn.focus_neighbor_right = _up_btn.get_path_to(_down_btn)
		_down_btn.focus_neighbor_right = _down_btn.get_path_to(_start_btn)
	else:
		_start_btn.focus_neighbor_left = _start_btn.get_path_to(_back_btn)
		_back_btn.focus_neighbor_right = _back_btn.get_path_to(_start_btn)


## First unlocked event without a star, else the last one (the whole ladder is done).
func _default_selection() -> int:
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if GameState.is_event_unlocked(id) and GameState.event_stars(id) == 0:
			return i
	return EventCatalog.count() - 1


# --- text ----------------------------------------------------------------------------------------------

func _refresh_text() -> void:
	for pair: Array in _text_nodes:
		(pair[0] as Button).text = I18n.t(pair[1])
	_title.set_text(I18n.t("event.title"))
	_subtitle.set_text(I18n.t("event.subtitle") % [GameState.total_stars(), EventCatalog.count() * GameState.MAX_STARS])
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var ev: Dictionary = EventCatalog.find(id)
		var open: bool = GameState.is_event_unlocked(id)
		_row_num[i].set_text("%02d" % (i + 1))
		_row_num[i].color = MSTheme.CYAN if open else MSTheme.MUTED
		_row_name[i].set_text(I18n.t(EventCatalog.name_key(id)))
		_row_name[i].color = MSTheme.TEXT if open else MSTheme.MUTED
		_row_info[i].set_text(_info_line(ev))
		_row_lock[i].set_text(I18n.t("event.locked"))
		_row_lock[i].visible = not open
	_refresh_detail()
	_start_btn.disabled = not GameState.is_event_unlocked(get_selected_id())
	_board.queue_redraw()


func _info_line(ev: Dictionary) -> String:
	var laps: int = int(ev["laps"])
	var mode: String = str(ev.get("mode", RaceConfig.MODE_RACE))
	if mode == RaceConfig.MODE_DRIFT:
		return "%s  ·  %s  ·  %s" % [I18n.t("mode.drift"), I18n.t("tod.%s" % str(ev.get("tod", "night"))), I18n.t("event.time_limit_value") % int(ev["time_limit"])]
	var prefix: String = I18n.t("mode.elimination") + "  ·  " if mode == RaceConfig.MODE_ELIMINATION else ""
	return prefix + "%s  ·  %s  ·  %d %s  ·  %d %s" % [I18n.t("place.%s" % str(ev.get("place", "arden"))), I18n.t("tod.%s" % str(ev.get("tod", "night"))), laps, I18n.t("event.lap" if laps == 1 else "event.laps"), (ev["skills"] as Array).size(), I18n.t("event.rival" if (ev["skills"] as Array).size() == 1 else "event.rivals")]


func _refresh_detail() -> void:
	var id: String = get_selected_id()
	var ev: Dictionary = EventCatalog.find(id)
	var open: bool = GameState.is_event_unlocked(id)
	_d_title.set_text(I18n.t(EventCatalog.name_key(id)))
	_d_state.set_text("" if open else I18n.t("event.locked_hint"))
	var caps: Array[String] = ["event.ai", "event.laps", "event.rivals", "event.win_reward", "event.best"]
	var mode: String = EventCatalog.mode_of(id)
	if mode == RaceConfig.MODE_DRIFT:
		caps[1] = "event.time_limit"
	for i: int in caps.size():
		_d_caps[i].set_text(I18n.t(caps[i]))
	var reward: Dictionary = EventCatalog.win_rewards(id)
	var best: float = GameState.best_time(id)
	_d_vals[0].set_text(I18n.t("event.level_%d" % int(ev["level"])))
	_d_vals[1].set_text(I18n.t("event.time_limit_value") % int(ev["time_limit"]) if mode == RaceConfig.MODE_DRIFT else str(ev["laps"]))
	_d_vals[2].set_text(str((ev["skills"] as Array).size()))
	_d_vals[3].set_text(I18n.t("garage.money") % int(reward["cash"]))
	_d_rep.set_text("%s %s" % [RaceHUD.group_int(int(reward["rep"])), I18n.t("results.reward_rep")])
	_d_vals[4].set_text(RaceHUD.fmt_time(best) if best > 0.0 else I18n.t("hud.no_time"))
	var rules: Array[String] = []
	if EventCatalog.is_time_event(id):
		var limits: Array = ev["star_times"]
		for i: int in limits.size():
			var n: int = 3 - i
			rules.append(I18n.t("event.rule_time") % [RaceHUD.fmt_time(float(limits[i])), n, I18n.t("event.star" if n == 1 else "event.stars")])
	elif EventCatalog.is_score_event(id):
		var scores: Array = ev["star_scores"]
		for i: int in scores.size():
			var n: int = 3 - i
			rules.append(I18n.t("event.rule_score") % [RaceHUD.group_int(int(scores[i])), n, I18n.t("event.star" if n == 1 else "event.stars")])
	elif mode == RaceConfig.MODE_ELIMINATION:
		rules = [I18n.t("event.rule_win"), I18n.t("event.rule_podium"), I18n.t("event.rule_elim")]
	else:
		rules = [I18n.t("event.rule_win"), I18n.t("event.rule_podium"), I18n.t("event.rule_finish")]
	for i: int in RULE_LINES:
		_d_rules[i].set_text(rules[i])


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		_refresh_text()


func _on_row_pressed(index: int) -> void:
	select(index)
	UiSounds.click()
	if not _start_btn.disabled:
		_start_btn.grab_focus()


func _on_back() -> void:
	Router.goto(MENU_SCENE)


func _input(event: InputEvent) -> void:
	var down: bool = event.is_action_pressed("ui_down")
	if not (down or event.is_action_pressed("ui_up")):
		return
	var i: int = _row_btns.find(get_viewport().gui_get_focus_owner())
	var ni: int = i + (1 if down else -1)
	if i < 0 or ni < 0 or ni >= _row_btns.size():
		return
	select(ni)
	_row_btns[ni].grab_focus()
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


# --- painting ------------------------------------------------------------------------------------------

func _local_rect(n: Control) -> Rect2:
	var g: Rect2 = n.get_global_rect()
	return Rect2(g.position - _board.get_global_rect().position, g.size)


## Five-point star polygon centred at c.
static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in 10:
		var a: float = -PI * 0.5 + float(i) * PI / 5.0
		var rr: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


## Three stars (earned ones lit) with the right edge of the last star at right_x. Call in the rect pass.
static func draw_stars(c: CanvasItem, right_x: float, cy: float, r: float, earned: int, step: float) -> void:
	for i: int in GameState.MAX_STARS:
		var cx: float = right_x - r - float(GameState.MAX_STARS - 1 - i) * step
		c.draw_colored_polygon(star_points(Vector2(cx, cy), r), MSTheme.AMBER if i < earned else STAR_OFF)


func _paint_board(c: Control) -> void:
	var k: float = MSTheme.k()
	var sep: float = float(MSTheme.GRID_PX) * (1.0 + (k - 1.0) * 0.5)
	_title.pos = _local_rect(_title_slot).position
	_subtitle.pos = _local_rect(_sub_slot).position
	var detail: Rect2 = _local_rect(_detail_slot)

	# Rows (only the visible ones: on a phone the list is a window).
	var star_rights: Array[float] = []
	for i: int in _row_btns.size():
		var vis: bool = _row_btns[i].visible
		var open_i: bool = GameState.is_event_unlocked(EventCatalog.id_at(i))
		for t: HudText in [_row_num[i], _row_name[i], _row_info[i]]:
			t.visible = vis
		_row_lock[i].visible = vis and not open_i
		if not vis:
			star_rights.append(0.0)
			continue
		var r: Rect2 = _local_rect(_row_btns[i])
		var right: float = r.end.x - MSTheme.BUTTON_PAD_X
		star_rights.append(right)
		var x: float = r.position.x + MSTheme.BUTTON_PAD_X + ACCENT_W
		_row_num[i].pos = Vector2(x, r.position.y + (r.size.y - _row_num[i].height()) * 0.5)
		var nx: float = x + NUM_W * k
		var block: float = _row_name[i].height() + _row_info[i].height()
		var top: float = r.position.y + (r.size.y - block) * 0.5
		_row_name[i].pos = Vector2(nx, top)
		_row_info[i].pos = Vector2(nx, top + _row_name[i].height())
		_row_lock[i].pos = Vector2(right - _row_lock[i].width(), r.position.y + (r.size.y - _row_lock[i].height()) * 0.5)

	# Detail panel: title, stars, then caption left and value right on one line each.
	var pad: float = MSTheme.BUTTON_PAD_X * 1.5
	var rx: float = detail.position.x + pad
	var rr: float = detail.end.x - pad - detail.size.y * MSTheme.SKEW_RATIO * 0.25
	var y: float = detail.position.y + MSTheme.BUTTON_PAD_Y * 1.5
	_d_title.pos = Vector2(rx, y)
	y += _d_title.height() + sep
	var star_r: float = DETAIL_STAR_R * k
	var star_y: float = y + star_r
	y += star_r * 2.0 + sep * 1.5
	_d_state.pos = Vector2(rx, y)
	if _d_state.text != "":
		y += _d_state.height() + sep
	for i: int in _d_caps.size():
		var row_h: float = maxf(_d_caps[i].height(), _d_vals[i].height())
		_d_caps[i].pos = Vector2(rx, y + (row_h - _d_caps[i].height()) * 0.5)
		var vx: float = rr - _d_vals[i].width()
		if i == 3:
			_d_rep.pos = Vector2(rr - _d_rep.width(), y + (row_h - _d_rep.height()) * 0.5)
			vx = _d_rep.pos.x - MSTheme.BUTTON_PAD_X - _d_vals[i].width()
		_d_vals[i].pos = Vector2(vx, y + (row_h - _d_vals[i].height()) * 0.5)
		y += row_h + sep
	y += sep
	for t: HudText in _d_rules:
		t.pos = Vector2(rx, y)
		y += t.height() + sep * 0.5
	# Route preview fills the rest of the panel: a stylised loop per event, not the real road.
	var route_top: float = y + sep
	var route_rect := Rect2(rx, route_top, rr - rx, detail.end.y - pad - route_top)

	# Pass 1: rects and stars.
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, 0.5))
	ResultsScreen._fill_skewed(c, detail, MSTheme.PLATE_BG)
	# No phone flag here: on a phone the detail panel has no spare height, so the free rect is empty and nothing is drawn.
	if route_rect.size.x > 0.0 and route_rect.size.y > 0.0:
		_draw_route(c, route_rect, get_selected_id())
	for i: int in _row_btns.size():
		if not _row_btns[i].visible:
			continue
		var r2: Rect2 = _local_rect(_row_btns[i])
		var open: bool = GameState.is_event_unlocked(EventCatalog.id_at(i))
		var fill: Color = MSTheme.PLATE_BG if open else MSTheme.DISABLED_BG
		if i == _sel:
			fill = MSTheme.tint(MSTheme.CYAN, 0.2 if open else 0.08)
		ResultsScreen._fill_skewed(c, r2, fill)
		if i == _sel:
			ResultsScreen._fill_skewed(c, Rect2(r2.position, Vector2(ACCENT_W, r2.size.y)), MSTheme.CYAN if open else MSTheme.MUTED)
		if open:
			draw_stars(c, star_rights[i], _row_name[i].pos.y + _row_name[i].height() * 0.5, STAR_R * k, GameState.event_stars(EventCatalog.id_at(i)), STAR_STEP * k)
	if GameState.is_event_unlocked(get_selected_id()):
		draw_stars(c, rx + star_r * 2.0 + star_r * 2.4 * 2.0, star_y, star_r, GameState.event_stars(get_selected_id()), star_r * 2.4)
	for b: Button in _buttons:
		if _is_footer(b) and b.visible:
			ResultsScreen._fill_skewed(c, _local_rect(b), _button_fill(b))
			if b == _up_btn or b == _down_btn:
				_draw_arrow(c, _local_rect(b), b == _up_btn, MSTheme.MUTED if b.disabled else MSTheme.CYAN)
	# Pass 2: lines.
	ResultsScreen._outline_skewed(c, detail, MSTheme.BORDER, 1.0)
	for i: int in _row_btns.size():
		if not _row_btns[i].visible:
			continue
		var r3: Rect2 = _local_rect(_row_btns[i])
		ResultsScreen._outline_skewed(c, r3, MSTheme.CYAN if i == _sel else MSTheme.BORDER, 1.0)
		if _row_btns[i].has_focus():
			ResultsScreen._outline_skewed(c, r3, MSTheme.MAGENTA, FOCUS_PX)
	for b: Button in _buttons:
		if _is_footer(b) and b.visible:
			ResultsScreen._outline_skewed(c, _local_rect(b), _button_edge(b), 1.0)
			if b.has_focus():
				ResultsScreen._outline_skewed(c, _local_rect(b), MSTheme.MAGENTA, FOCUS_PX)
	# Pass 3: text, one draw per pixel size.
	HudText.paint(c, _all_texts)


## Stylised route preview: a closed loop derived from the event id, so every event has its own shape.
static func route_points(seed_key: String, count: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_key.hash()
	var phase: Array[float] = [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var amp: Array[float] = [0.10 + rng.randf() * 0.12, 0.04 + rng.randf() * 0.08, 0.02 + rng.randf() * 0.04]
	var pts := PackedVector2Array()
	for i: int in count:
		var t: float = TAU * float(i) / float(count)
		# Radius stays above 0.6, so the loop is star-shaped and never crosses itself.
		var r: float = 1.0 + amp[0] * sin(2.0 * t + phase[0]) + amp[1] * sin(3.0 * t + phase[1]) + amp[2] * sin(5.0 * t + phase[2])
		pts.append(Vector2(cos(t) * r, sin(t) * r * 0.62))
	return pts


func _draw_route(c: CanvasItem, r: Rect2, id: String) -> void:
	var unit: PackedVector2Array = route_points(id, ROUTE_PTS)
	var sc: float = minf(r.size.x, r.size.y) * 0.42
	var pts := PackedVector2Array()
	for u: Vector2 in unit:
		pts.append(r.get_center() + u * sc)
	var col: Color = MSTheme.CYAN if GameState.is_event_unlocked(id) else MSTheme.MUTED
	pts.append(pts[0])
	c.draw_polyline(pts, Color(col.r, col.g, col.b, 0.35), ROUTE_WIDTH * 3.0, true)
	c.draw_polyline(pts, col, ROUTE_WIDTH, true)
	c.draw_circle(pts[0], ROUTE_WIDTH * 1.6, MSTheme.MAGENTA if GameState.is_event_unlocked(id) else MSTheme.MUTED)


## Chevron inside a footer button.
func _draw_arrow(c: CanvasItem, r: Rect2, up: bool, col: Color) -> void:
	var m: Vector2 = r.get_center()
	var d: float = ARROW_R * MSTheme.k()
	var sgn: float = -1.0 if up else 1.0
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(m.x - d, m.y - sgn * d * 0.5), Vector2(m.x + d, m.y - sgn * d * 0.5), Vector2(m.x, m.y + sgn * d * 0.5)]), col)


func _is_footer(b: Button) -> bool:
	return b == _start_btn or b == _back_btn or b == _up_btn or b == _down_btn



func _button_fill(b: Button) -> Color:
	if b == _start_btn and not b.disabled:
		var hot: bool = b.get_draw_mode() in [BaseButton.DRAW_HOVER, BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
		return Color(0.45, 0.95, 1.0, 1.0) if hot else MSTheme.PRIMARY_FILL
	match b.get_draw_mode():
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
			return MSTheme.tint(MSTheme.CYAN, 0.32)
		BaseButton.DRAW_HOVER:
			return MSTheme.tint(MSTheme.CYAN, 0.16)
		BaseButton.DRAW_DISABLED:
			return MSTheme.DISABLED_BG
	return MSTheme.PANEL_BG


func _button_edge(b: Button) -> Color:
	match b.get_draw_mode():
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED, BaseButton.DRAW_HOVER:
			return MSTheme.CYAN
		BaseButton.DRAW_DISABLED:
			return MSTheme.tint(MSTheme.MUTED, 0.3)
	return MSTheme.BORDER
