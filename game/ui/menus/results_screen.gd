class_name ResultsScreen
extends Control
## Race results: finishing order with times and gaps, best laps, the player row highlighted, and rewards
## that count up. Emits retry_pressed, garage_pressed or menu_pressed.
## Draw cost: containers only place empty slots and the four buttons. Every panel, row and text is painted by one
## canvas item (_paint_board) in passes (rects, lines, text by size), so the overlay batches to a handful of draws.
## The buttons draw only their label; their chamfered backgrounds are painted under them by the same board.

signal retry_pressed
signal garage_pressed
signal menu_pressed
signal replay_pressed
signal next_pressed

const RACE_SCENE: String = "res://race/race_scene.tscn"
const GOALS: GDScript = preload("res://core/goals.gd")
const TOAST_S: float = 5.0  ## goal-complete toast: visible time before it fades
const TOAST_PX: int = 22
const TOAST_BONUS_PX: int = 30  ## the first-race bonus toast: the player's first reward, read at a glance
const STAR_R: float = 32.0
const STAR_STEP: float = 80.0
const COUNT_UP_S: float = 1.2
const CASH_POP: float = 1.16  ## the cash figure lands this much larger and settles
const HERO_PX: int = roundi(MSTheme.TYPE_HERO * 1.75)  ## docs/ui/UI_SYSTEM.md: the finish place is the one number this screen is about
const HERO_SUFFIX_PX: int = 44
const HERO_BASE_K: float = 0.8  ## the place's base rule sits this far down its line box: just under the digits, not under the descent
const STAR_POP_S: float = 0.55
const STAR_DELAY_S: float = 0.45  ## first star pops this long after the count-up starts, then one per step
const STAR_STEP_S: float = 0.38
const BURST_GROW: float = 1.9
const ROW_MAX_H: float = 92.0  ## rows share the slot height, so the table plate ends level with the hero plate
const PANEL_TEXT_MAX_K: float = 1.25  ## the reward panel is narrow, so its type grows less than the rest on a phone
const TITLE_PX: int = 40
const SUB_PX: int = 18
const ROW_PX: int = 22
const REWARD_PX: int = MSTheme.TYPE_DISPLAY + 8  ## cash and REP: the count-up reads as the reward, not a table cell
const REWARD_LABEL_PX: int = 18
const COL_POS_W: float = 72.0
const COL_TIME_W: float = 176.0
const COL_GAP_W: float = 176.0  ## fits "+1:05.48" at the phone font size
const COL_BEST_W: float = 176.0
const ROW_MIN_H: float = 56.0
const ROW_MIN_H_RACE: float = 40.0  ## over the race world the rows are tighter so the plates end high and the car shows below
const HERO_RACE_K: float = 0.4  ## over the race world the place and the cash figures are smaller for the same reason
const REWARD_RACE_K: float = 0.65
const EDGE_Y_RACE_PX: float = 32.0  ## top edge over the race world: the title sits higher so the plates end higher
const TABLE_W: float = 760.0  ## minimum; the table takes the rest of the row after the hero column
const REWARD_W: float = 520.0
const REWARD_W_PHONE: float = 600.0
const HERO_STRETCH: float = 0.62  ## the hero column (place, stars, cash, REP) gets this share of the row against 1.0 for the table
const PRIMARY_W_K: float = 2.0  ## the one primary button is this much wider than its base, the quiet ones sit at SECONDARY_W_K
const SECONDARY_W_K: float = 0.7  ## quiet buttons shrink to their label
const PRIMARY_H_K: float = 1.25  ## the primary is taller than the 88 px row, the quiet ones shorter
const SECONDARY_H_K: float = 1.0
const CAR_IMG_K: float = 1.55
const CAR_STEP_PX: float = 3.0  ## the podium rule under the player's car
const EDGE_PX: float = 96.0
const EDGE_Y_PX: float = 56.0
const BUTTON_GAP_PX: float = 16.0
const ROW_PAD_Y: float = MSTheme.BUTTON_PAD_Y * 0.5
const FOCUS_COL_PX: float = 2.0
const CHIP_W: float = 12.0  ## car paint chip beside each driver name
const BUTTON_MIN_H_PX: float = 88.0  ## footer buttons, desktop and phone (the phone height is larger)
const REVIEW_DELAY_S: float = 1.5  ## the rating sheet waits for the board's entrance
const CHECKER_CELL: float = 6.0  ## finish-line checker beside the title
const CHECKER_W: float = 120.0
const CHECKER_H: float = 12.0
const CHECKER_GAP_PX: float = 28.0  ## air between the title and its checker
const HEAD_RULE_PX: float = 2.0  ## red rule under the column headers
const ROW_EDGE_PX: float = 4.0  ## red edge on the player's row


## The single canvas item the screen paints into.
class Board:
	extends Control
	var painter: Callable

	func _draw() -> void:
		painter.call(self)


var _board: Board
var _title_slot: Control
var _sub_slot: Control
var _table_slot: Control
var _reward_slot: Control
var _title: HudText
var _subtitle: HudText
var _head_texts: Array[HudText] = []  ## POS, DRIVER, TIME, GAP, BEST LAP
var _row_texts: Array = []  ## per result row: Array[HudText] (pos, name, time, gap, best)
var _row_player: Array[bool] = []
var _cash_caption: HudText
var _rep_caption: HudText
var _hero_pos: HudText
var _hero_suffix: HudText
var _hero_place: int = 0
var _primary: Button = null
var _star_pop: Array[float] = [0.0, 0.0, 0.0]  ## 0..1 pop progress per star
var _star_tw: Tween = null
var _cash_val: HudText
var _rep_val: HudText
var _best_tag: HudText  ## NEW BEST, shown when the record improved
var _xp_tag: HudText  ## XP earned and the player level, under the REP value
var _lvl_moved: bool = false  ## the XP line was wider than the panel (phone layout): LEVEL UP went to the subtitle
var _xp_full: String = ""  ## the whole XP line (xp_text)
var _xp_short: String = ""  ## the XP line without the LEVEL UP prefix
var _row_paint: Array[Color] = []  ## per result row: the car's paint colour for its chip
var _all_texts: Array[HudText] = []  ## sorted by pixel size, the order HudText.paint needs
var _next_btn: Button
var _retry_btn: Button
var _show_stars: bool = false  ## the finished event is on the career ladder: paint its stars under the rewards
var _stars: int = 0
var _next_id: String = ""  ## the unlocked event the NEXT EVENT button starts, "" = button hidden
var _event_id_override: String = ""
var _toast: Control = null  ## goal-complete toast, top right
var _toast_label: Label = null
var _toast_tw: Tween = null
var _mode: String = RaceConfig.MODE_RACE  ## race mode of the finished run: title and the drift score / elimination cells
var _garage_btn: Button
var _menu_btn: Button
var _replay_btn: Button
var _buttons: Array[Button] = []
var _footer_gap: Control  ## pushes MENU to the left edge, the rest of the row to the right
var _car_tex: Texture2D = null  ## the player's car thumbnail: the podium moment beside the title
var _car_name: HudText
var _count_tw: Tween = null
var _fade_tw: Tween = null  ## entrance fade of the board, killed before a new one starts
var _row_tw: Tween = null  ## entrance cascade of the result rows
var _text_nodes: Array = []  ## [node, i18n key]
var _over_race: bool = false  ## shown over the race world: no backdrop, the finish orbit shows through
var _dim_alpha: float = 0.84  ## the board's full-screen dim: lighter over the race so the car reads
var _margin: MarginContainer  ## title, table slots and the footer buttons (hidden under the reward sequence)
var intro: ResultsIntro = null  ## the full-screen reward sequence over the board, null once it ends (or reduced motion)
var _victory: bool = false  ## the player finished first: a gold rule under the title marks the win
var _cash_final_w: float = 0.0  ## width of the final cash figure: the REP column starts after it
var _rep_final_w: float = 0.0  ## width of the final REP figure at the full reward size
var _reward_px: int = 0  ## cash and REP size before the fit to a narrow column


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over_race = _in_race_world()
	_dim_alpha = 0.45 if _over_race else 0.84
	if not _over_race:
		add_child(MenuBackdrop.new(0.0, 0.5))
	_board = Board.new()
	_board.painter = _paint_board
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)

	var ins: Vector4 = MSTheme.safe_insets()
	var margin := MarginContainer.new()
	_margin = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(ins.x + EDGE_PX))
	margin.add_theme_constant_override("margin_top", int(ins.y + (EDGE_Y_RACE_PX if _over_race else EDGE_Y_PX)))
	margin.add_theme_constant_override("margin_right", int(ins.z + EDGE_PX))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + EDGE_Y_PX))
	add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	margin.add_child(col)

	_title = _text("display", TITLE_PX + 16, MSTheme.TEXT)
	_subtitle = _text("tracked", SUB_PX, MSTheme.TITANIUM)
	_title_slot = _slot(col, Vector2(0.0, _title.height()))
	_sub_slot = _slot(col, Vector2(0.0, _subtitle.height()))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 4))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	# The payoff leads (UI_AUDIT 2026-12-08 #2): the hero column with the place, stars, cash and REP on the left,
	# the timing table secondary on the right.
	_reward_slot = _slot(body, Vector2(REWARD_W_PHONE if MSTheme.phone else REWARD_W, 0.0))
	_reward_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reward_slot.size_flags_stretch_ratio = HERO_STRETCH
	_table_slot = _slot(body, Vector2(TABLE_W, 0.0))
	_table_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _over_race:
		# The panels hug their content and the footer keeps the bottom edge, so the car stays visible in the open
		# lower part of the frame instead of sitting under a plate that runs down to the buttons.
		body.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var open_h := Control.new()
		open_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		open_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(open_h)
		_reward_slot.resized.connect(_fit_body)

	var hero_k: float = HERO_RACE_K if _over_race else 1.0
	var reward_k: float = REWARD_RACE_K if _over_race else 1.0
	_hero_pos = _ptext("display", roundi(HERO_PX * hero_k), MSTheme.TEXT)
	_hero_suffix = _ptext("display", roundi(HERO_SUFFIX_PX * maxf(hero_k, 0.7)), MSTheme.TITANIUM)
	_cash_caption = _ptext("tracked", REWARD_LABEL_PX, MSTheme.MUTED)
	_cash_val = _ptext("digits", roundi(REWARD_PX * reward_k), MSTheme.GOLD)
	_rep_caption = _ptext("tracked", REWARD_LABEL_PX, MSTheme.MUTED)
	_rep_val = _ptext("digits", roundi(REWARD_PX * reward_k), MSTheme.TEXT)  # cash and REP both count up at display size, cash in gold
	_reward_px = _cash_val.size_px
	_best_tag = _ptext("tracked", REWARD_LABEL_PX, MSTheme.GO)
	_best_tag.set_text("")
	_xp_tag = _ptext("tracked", REWARD_LABEL_PX, MSTheme.TITANIUM)
	_xp_tag.set_text("")
	_cash_val.set_text(RaceHUD.money(0))
	_rep_val.set_text("0")
	for i: int in 5:
		_head_texts.append(_text("bold", SUB_PX, MSTheme.MUTED))

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", int(BUTTON_GAP_PX))
	col.add_child(footer)
	_next_btn = _button(footer, "results.next", _on_next)
	_next_btn.custom_minimum_size.x = MSTheme.BUTTON_MIN_W * 0.75  # the label is wider than the other footer buttons
	_next_btn.visible = false
	_retry_btn = _button(footer, "results.retry", func() -> void: retry_pressed.emit())
	_replay_btn = _button(footer, "results.replay", func() -> void: replay_pressed.emit())
	_garage_btn = _button(footer, "results.garage", func() -> void: garage_pressed.emit())
	_menu_btn = _button(footer, "results.menu", func() -> void: menu_pressed.emit())
	_footer_gap = Control.new()
	_footer_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_footer_gap)
	_car_name = _text("bold", SUB_PX, MSTheme.PEARL)

	Settings.changed.connect(_on_settings_changed)
	_refresh_text()
	_sort_texts()
	_retry_btn.grab_focus()


## Shrink factor of the CASH and REP figures for a hero column col_w wide. One copy, so _fit_body measures the same
## figures _paint_board draws.
func _reward_fit(col_w: float) -> float:
	var sep: float = float(MSTheme.GRID_PX * 2)
	var pair_w: float = maxf(_cash_final_w, _cash_caption.width()) + maxf(_rep_final_w, _rep_caption.width())
	return clampf((col_w - sep * 4.0) / maxf(pair_w, 1.0), 0.6, 1.0)


## Over the race world: sets the body height to the taller of the hero column and the timing table, so both plates
## end level and no lower than their content needs. Mirrors the hero column's own height maths in _paint_board.
func _fit_body() -> void:
	if not _over_race or _head_texts.is_empty():
		return
	var sep: float = float(MSTheme.GRID_PX * 2)
	var star_r: float = STAR_R * minf(MSTheme.k(), PANEL_TEXT_MAX_K)
	var star_step: float = STAR_STEP * minf(MSTheme.k(), PANEL_TEXT_MAX_K)
	var stars_w: float = star_step * float(GameState.MAX_STARS - 1) + star_r * 2.0
	var hero_w: float = _hero_pos.width() + ((float(MSTheme.GRID_PX) + _hero_suffix.width()) if _hero_suffix.text != "" else 0.0)
	var col_w: float = _reward_slot.size.x - MSTheme.BUTTON_PAD_X * 2.5
	var stars_beside: bool = col_w <= 0.0 or hero_w + sep * 2.0 + stars_w <= col_w
	var best_h: float = (_best_tag.height() + sep * 0.5) if _best_tag.text != "" else 0.0
	var stars_h: float = (star_r * 2.0 + sep + best_h) if _show_stars and not stars_beside else 0.0
	var fit: float = _reward_fit(col_w)
	_set_px(_cash_val, roundi(float(_reward_px) * fit))
	_set_px(_rep_val, roundi(float(_reward_px) * fit))
	var xp_h: float = (_xp_tag.height() + sep * 0.5) if _xp_tag.text != "" else 0.0
	var text_h: float = _hero_pos.height() + _cash_caption.height() + _cash_val.height() + sep * 2.0 + xp_h
	var hero_h: float = MSTheme.BUTTON_PAD_Y * 3.0 + text_h + stars_h + sep * 1.5  # the free height between hero and CASH is 0.75 sep: tight, the plates end high
	var head_h: float = _head_texts[0].height() + ROW_PAD_Y * 2.0
	var table_h: float = MSTheme.BUTTON_PAD_Y * 2.0 + head_h + float(_row_texts.size()) * _row_min_h()
	var h: float = maxf(hero_h, table_h)
	if not is_equal_approx(_reward_slot.custom_minimum_size.y, h):
		_reward_slot.custom_minimum_size.y = h
		_table_slot.custom_minimum_size.y = h


func _row_min_h() -> float:
	return ROW_MIN_H_RACE if _over_race else ROW_MIN_H


## True when a race scene owns this screen (its results overlay), so the 3D world is behind it. Checked by the
## owner's `results_screen` field, not by class, so this script does not load the race scene.
func _in_race_world() -> bool:
	var n: Node = get_parent()
	while n != null:
		if n.get("results_screen") == self:
			return true
		n = n.get_parent()
	return false


## HudText.paint needs the texts sorted by pixel size so each size is one batch.
func _sort_texts() -> void:
	_all_texts.sort_custom(func(a: HudText, b: HudText) -> bool: return a.size_px < b.size_px)


## An empty Control the containers size; the board reads its rect.
func _slot(parent: Container, min_size: Vector2) -> Control:
	var s := Control.new()
	s.custom_minimum_size = min_size
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.resized.connect(_board.queue_redraw)
	parent.add_child(s)
	return s


func _text(kind: String, px: int, col: Color) -> HudText:
	var t := HudText.new(kind, MSTheme.font_px(MSTheme.px(px)), col, false)
	_all_texts.append(t)
	return t


## Text for the narrow reward panel (grows less than the table text on a phone).
func _ptext(kind: String, px: int, col: Color) -> HudText:
	var t := HudText.new(kind, MSTheme.font_px(roundi(px * minf(MSTheme.k(), PANEL_TEXT_MAX_K))), col, false)
	_all_texts.append(t)
	return t


func _button(parent: Container, key: String, handler: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W * 0.5 * (1.0 + (MSTheme.k() - 1.0) * 0.8), maxf(MSTheme.button_h(), BUTTON_MIN_H_PX))
	b.set_meta("base_w", b.custom_minimum_size.x)  # the label may widen it (Turkish), never shrink it
	b.set_meta("base_w0", b.custom_minimum_size.x)
	b.pressed.connect(handler)
	# The board paints the background; the button keeps only its label (same font, colours and size from the theme).
	var none := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, none)
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited, b.button_down, b.button_up, b.visibility_changed]:
		sig.connect(_board.queue_redraw)
	parent.add_child(b)
	_text_nodes.append([b, key])
	_buttons.append(b)
	return b


func _refresh_text() -> void:
	for pair: Array in _text_nodes:
		var btn: Button = pair[0]
		btn.text = I18n.t(pair[1])
		var text_w: float = btn.get_theme_font("font").get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, btn.get_theme_font_size("font_size")).x
		btn.custom_minimum_size.x = maxf(float(btn.get_meta("base_w", 0.0)), text_w + 40.0)
	_cash_caption.set_text(I18n.t("results.reward_cash"))
	_rep_caption.set_text(I18n.t("results.reward_rep"))
	var keys: Array[String] = ["results.col_pos", "results.col_driver", "results.col_time", "results.col_gap", "results.col_best"]
	for i: int in keys.size():
		_head_texts[i].set_text(I18n.t(keys[i]))
	_board.queue_redraw()


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		_refresh_text()
		_fit_body()  # a new language changes the text heights


## Event the results belong to, for the NEXT EVENT button. Normally read from the RaceScene above this screen;
## set it by hand where there is none (capture, tests). Call before show_results.
func set_event_id(id: String) -> void:
	_event_id_override = id


func get_next_event_id() -> String:
	return _next_id


func _current_event_id() -> String:
	if not _event_id_override.is_empty():
		return _event_id_override
	var n: Node = get_parent()
	while n != null:
		if n is RaceScene:
			return (n as RaceScene).config_used.event_id
		n = n.get_parent()
	return ""


## Starts the next event of the ladder (already unlocked by the result that was just recorded).
func _on_next() -> void:
	next_pressed.emit()
	if not _next_id.is_empty():
		Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, {RaceScene.CONFIG_PARAM: EventCatalog.config_for(_next_id)}))


## Shows the REPLAY button only when the race has a recording to play.
func set_replay_enabled(on: bool) -> void:
	_replay_btn.visible = on


## Rows currently shown, not counting the header.
func get_row_count() -> int:
	return _row_texts.size()


## XP line of the reward panel: "+120 XP  ·  LEVEL 4", "LEVEL UP" in front when the result raised the level.
## Empty when the result paid no XP (a busted pursuit, an unrecorded run).
static func xp_text(rewards: Dictionary) -> String:
	if int(rewards.get("xp", 0)) <= 0:
		return ""
	var line: String = I18n.t("results.xp") % [int(rewards["xp"]), int(rewards.get("level", 1))]
	return "%s  ·  %s" % [I18n.t("results.level_up"), line] if bool(rewards.get("level_up", false)) else line


## Subtitle of a result that conquered a district: its name, the cash paid and the trophy car when there is one.
static func conquest_text(rewards: Dictionary) -> String:
	var parts: PackedStringArray = [I18n.t("results.conquered") % I18n.t(DistrictCatalog.name_key(int(rewards["conquered"])))]
	if int(rewards.get("conquest_cash", 0)) > 0:
		parts.append("+" + RaceHUD.money(int(rewards["conquest_cash"])))
	if not str(rewards.get("conquest_car", "")).is_empty():
		parts.append(RecordsScreen.car_name(str(rewards["conquest_car"])))
	return "  ·  ".join(parts)


func get_xp_text() -> String:
	return _xp_full


func get_subtitle_text() -> String:
	return _subtitle.text


## The reward texts as displayed: {"cash": String, "rep": String}.
func get_reward_text() -> Dictionary:
	return {"cash": _cash_val.text, "rep": _rep_val.text}


## results: one Dictionary per car, sorted by position. Keys: name, position, total_time, best_lap, is_player.
## rewards: {"cash": int, "rep": int}. Missing keys count as zero.
func show_results(results: Array[Dictionary], rewards: Dictionary) -> void:
	var leader_time: float = 0.0
	var player_won: bool = false
	for r: Dictionary in results:
		if int(r.get("position", 0)) == 1:
			leader_time = float(r.get("total_time", 0.0))
			player_won = bool(r.get("is_player", false))
	_mode = str(rewards.get("mode", RaceConfig.MODE_RACE))
	_victory = player_won
	_title.set_text(I18n.t("results.title") if _mode == RaceConfig.MODE_RACE else "%s · %s" % [I18n.t("results.title"), I18n.t("mode.%s" % _mode)])
	_subtitle.set_text(I18n.t("results.won") if player_won else I18n.t("results.done"))
	if int(rewards.get("evade_bonus", 0)) > 0:
		_subtitle.set_text("%s  ·  %s" % [_subtitle.text, I18n.t("pursuit.evade") % int(rewards["evade_bonus"])])
	if _row_tw != null and _row_tw.is_valid():
		_row_tw.kill()
	for row: Array in _row_texts:
		for t: HudText in row:
			_all_texts.erase(t)
	_row_texts.clear()
	_row_player.clear()
	_row_paint.clear()
	for r: Dictionary in results:
		_row_texts.append(_result_row(r, leader_time))
		_row_player.append(bool(r.get("is_player", false)))
		_row_paint.append(_paint_of(r))
	_sort_texts()
	_cascade_rows()
	_count_rewards(int(rewards.get("cash", 0)), int(rewards.get("rep", 0)))
	_best_tag.set_text(I18n.t("results.new_best") if bool(rewards.get("new_best", false)) else "")
	_xp_full = xp_text(rewards)
	_xp_short = xp_text(rewards.merged({"level_up": false}, true))
	_xp_tag.set_text(_xp_full)
	_lvl_moved = false
	_xp_tag.color = MSTheme.GOLD if bool(rewards.get("level_up", false)) else MSTheme.TITANIUM
	if int(rewards.get("conquered", 0)) > 0:
		_subtitle.set_text(conquest_text(rewards))
	elif int(rewards.get("defended", 0)) > 0:  # the defence race of an owned district (DistrictCatalog.DEFENCE_AFTER_RACES)
		_subtitle.set_text(I18n.t("results.defended") % I18n.t(DistrictCatalog.name_key(int(rewards["defended"]))))
	elif int(rewards.get("lost", 0)) > 0:
		_subtitle.set_text(I18n.t("results.lost") % I18n.t(DistrictCatalog.name_key(int(rewards["lost"]))))
	_fit_body()
	_board.modulate.a = 0.0  # entrance: the board fades in (one alpha tween, no per-frame cost)
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	_fade_tw = create_tween()
	_fade_tw.tween_property(_board, "modulate:a", 1.0, 0.3)
	var event_id: String = _current_event_id()
	_show_stars = EventCatalog.index_of(event_id) >= 0
	_stars = int(rewards.get("stars", 0))
	var next: String = EventCatalog.next_id(event_id)
	_next_id = next if not next.is_empty() and GameState.is_event_unlocked(next) else ""
	_next_btn.visible = not _next_id.is_empty()
	_primary = _next_btn if _next_btn.visible else _retry_btn
	var guided: bool = GarageHud.guided_part() != ""  # the first upgrade waits: GARAGE leads, as UPGRADE (ROADMAP step 7)
	for pair: Array in _text_nodes:
		if pair[0] == _garage_btn:
			pair[1] = "results.upgrade" if guided else "results.garage"
	_refresh_text()
	if guided and not _next_btn.visible:  # the career leads (owner 2026-12-11): UPGRADE is primary only when no next race is open
		_primary = _garage_btn
	for b: Button in _buttons:
		var lead: bool = b == _primary
		b.theme_type_variation = &"PrimaryButton" if lead else &""
		b.set_meta("base_w", float(b.get_meta("base_w0", 0.0)) * (PRIMARY_W_K if lead else SECONDARY_W_K))
		b.custom_minimum_size.y = maxf(MSTheme.button_h(), BUTTON_MIN_H_PX) * (PRIMARY_H_K if lead else SECONDARY_H_K)
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		# The quiet buttons: titanium labels on a ghost plate, so the one red action is the only thing that calls.
		if lead:
			b.remove_theme_color_override("font_color")
		else:
			b.add_theme_color_override("font_color", MSTheme.TITANIUM)
	_refresh_text()
	# UI_SYSTEM thumb zone: the one primary action sits bottom-right, MENU (the way out) bottom-left of the row.
	_menu_btn.get_parent().move_child(_menu_btn, 0)
	_footer_gap.get_parent().move_child(_footer_gap, 1)
	var car_id: String = GameState.get_selected_car()
	var thumb: String = GarageHud.THUMB_DIR + car_id + ".png"
	_car_tex = load(thumb) as Texture2D if ResourceLoader.exists(thumb) else null
	_car_name.set_text(CarBrands.display_name(car_id).to_upper() if _car_tex != null else "")
	_primary.get_parent().move_child(_primary, -1)
	_primary.grab_focus()
	var player_pos: int = 0
	for r: Dictionary in results:
		if bool(r.get("is_player", false)):
			player_pos = int(r.get("position", 0))
	var tr_dot: bool = Settings.language == "tr" and player_pos > 0  # the Turkish ordinal is a lone dot: set it in the hero face
	_hero_pos.set_text((str(player_pos) + ("." if tr_dot else "")) if player_pos > 0 else "-")
	_hero_pos.color = MSTheme.GOLD if player_pos == 1 else MSTheme.TEXT
	_hero_suffix.set_text(I18n.ordinal(player_pos) if player_pos > 0 and not tr_dot else "")
	_hero_suffix.color = MSTheme.GOLD if player_pos == 1 else MSTheme.TITANIUM
	_hero_place = player_pos
	_subtitle.color = MSTheme.GOLD if _victory else MSTheme.TITANIUM
	_pop_stars()
	_play_intro(player_pos, rewards)
	_show_goal_toast(rewards)
	if player_won and ReviewPrompt.available():  # the system rating sheet, after the board has settled (ROADMAP step 8)
		var wins: int = int((GameState.profile.get("stats", {}) as Dictionary).get("wins", 0))
		get_tree().create_timer(REVIEW_DELAY_S).timeout.connect(func() -> void: ReviewPrompt.after_race(true, wins))
	_board.queue_redraw()


## Full-screen reward sequence first (place, stars, cash with a burst, REP/XP); the board under it is the second view.
## The board's own entrance runs underneath, so it is settled when the sequence fades. Reduced motion "off" skips it.
func _play_intro(player_pos: int, rewards: Dictionary) -> void:
	if intro != null and is_instance_valid(intro):
		intro.queue_free()
	intro = null
	_margin.modulate.a = 1.0
	if MSTheme._still():
		return
	var tr_dot: bool = Settings.language == "tr" and player_pos > 0
	intro = ResultsIntro.new()
	intro.setup(player_pos, I18n.ordinal(player_pos) if player_pos > 0 and not tr_dot else "",
		_subtitle.text, _stars if _show_stars else -1, int(rewards.get("cash", 0)), int(rewards.get("rep", 0)), _xp_full, _over_race)
	if tr_dot:
		intro.place_label.text += "."
	add_child(intro)
	# The board and its buttons stay fully hidden during the sequence (lead 2026-12-08: the dimmed table read as clutter),
	# then fade in as the second view. Alpha only: layout and the board's own count-up run on underneath.
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	_board.modulate.a = 0.0
	_margin.modulate.a = 0.0
	intro.finished.connect(func() -> void:
		intro = null
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(_board, "modulate:a", 1.0, 0.35)
		tw.tween_property(_margin, "modulate:a", 1.0, 0.35)
		_primary.grab_focus())


## rewards["goals"] (set by GameState.record_result) lists the goals this result completed. Their cash is claimed here
## (GameState.claim_goals also pays goals completed earlier by a purchase) and one toast names the goal or the count.
func _show_goal_toast(rewards: Dictionary) -> void:
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	if _toast != null:
		_toast.queue_free()
		_toast = null
		_toast_label = null
	var lines := PackedStringArray()
	if int(rewards.get("first_bonus", 0)) > 0:  # the guided first race: the starter car is the player's, plus a one-time bonus
		lines.append(I18n.t("onboard.car_yours") % CarBrands.display_name(str(rewards.get("first_car", ""))))
		lines.append(I18n.t("onboard.bonus") % RaceHUD.money(int(rewards["first_bonus"])))
	var fresh: Variant = rewards.get("goals", [])
	if fresh is Array and not (fresh as Array).is_empty():
		var claim: Dictionary = GameState.claim_goals()
		var ids: Array = claim["ids"]
		var money: String = RaceHUD.money(int(claim["cash"]))
		if ids.size() == 1:
			lines.append(I18n.t("goals.toast") % [I18n.t(GOALS.name_key(str(ids[0]))), money])
		elif ids.size() > 1:
			lines.append(I18n.t("goals.toast_many") % [ids.size(), money])
	# Career milestones this result reached (DistrictCatalog.MILESTONES) are paid here, once, and named in the same toast.
	var ms: Dictionary = GameState.claim_milestones() if rewards.has("cash") else {"ids": [], "cash": 0}  # no record (busted, How to play replay): nothing claimed
	var ms_ids: Array = ms["ids"]
	if ms_ids.size() == 1:
		lines.append(I18n.t("milestone.toast") % [I18n.t("milestone.%s" % str(ms_ids[0])), RaceHUD.money(int(ms["cash"]))])
	elif ms_ids.size() > 1:
		lines.append(I18n.t("milestone.toast_many") % [ms_ids.size(), RaceHUD.money(int(ms["cash"]))])
	if lines.is_empty():
		return
	var text: String = "\n".join(lines)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", MSTheme.card(Color(0.063, 0.071, 0.086, 0.96), MSTheme.GO))
	var px: int = TOAST_BONUS_PX if int(rewards.get("first_bonus", 0)) > 0 else TOAST_PX
	_toast_label = MSTheme.make_label(text, "bold", MSTheme.px(px), MSTheme.GO)
	panel.add_child(_toast_label)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var ins: Vector4 = MSTheme.safe_insets()
	panel.offset_left -= ins.z + EDGE_PX * 0.5
	panel.offset_right -= ins.z + EDGE_PX * 0.5
	panel.offset_top += ins.y + EDGE_Y_PX * 0.5
	panel.offset_bottom += ins.y + EDGE_Y_PX * 0.5
	_toast = panel
	_toast_tw = create_tween()
	_toast_tw.tween_interval(TOAST_S)
	_toast_tw.tween_property(panel, "modulate:a", 0.0, 0.5)


## Text of the goal toast, "" when none is showing.
func get_toast_text() -> String:
	return _toast_label.text if _toast_label != null else ""


static func _paint_of(r: Dictionary) -> Color:
	var p: Variant = r.get("paint")
	return p if p is Color else Color.from_string(str(p), MSTheme.MUTED)


## Gap to the winner in the race clock's precision (D1 2026-12-07 #13: "+3.200" read as three thousand two hundred
## in English): under a minute "+3.20 s", a minute or more "+1:02.40" like the time column.
static func fmt_gap(seconds: float) -> String:
	var cs: int = int(roundf(maxf(seconds, 0.0) * 100.0))  # rounded: 65.48 is stored as 65.4799...
	if cs < 6000:
		return "+%d.%02d s" % [cs / 100, cs % 100]
	return "+%d:%02d.%02d" % [cs / 6000, (cs / 100) % 60, cs % 100]


func _result_row(r: Dictionary, leader_time: float) -> Array[HudText]:
	var is_player: bool = bool(r.get("is_player", false))
	var pos: int = int(r.get("position", 0))
	var total: float = float(r.get("total_time", 0.0))
	var best: float = float(r.get("best_lap", 0.0))
	var ink: Color = MSTheme.RED if is_player else MSTheme.TITANIUM  # the table is the secondary read: only the player's row is bright
	var out_lap: int = int(r.get("out_lap", 0))
	var gap_text: String = I18n.t("results.leader") if pos == 1 else fmt_gap(total - leader_time)
	var time_text: String = RaceHUD.fmt_time(total) if total > 0.0 else I18n.t("hud.no_time")
	if _mode == RaceConfig.MODE_ELIMINATION and pos != 1:
		gap_text = ""  # cars still in when the race ended share the session time: a gap would read +0.000
	if out_lap > 0:  # elimination: the lap the car went out at, no gap
		time_text = I18n.t("results.out") % out_lap
		gap_text = ""
	elif is_player and _mode == RaceConfig.MODE_DRIFT:
		gap_text = I18n.t("results.pts") % RaceHUD.group_int(int(r.get("score", 0.0)))
	var cells: Array[HudText] = []
	var specs: Array = [
		["digits", str(pos), MSTheme.GOLD if pos == 1 and not is_player else ink],
		["bold", str(r.get("name", "")), ink],
		["digits", time_text, ink],
		["digits", gap_text, MSTheme.MUTED],
		["digits", RaceHUD.fmt_time(best) if best > 0.0 else I18n.t("hud.no_time"), ink]]
	for s: Array in specs:
		var t: HudText = _text(s[0], ROW_PX, s[2])
		t.set_text(s[1])
		cells.append(t)
	return cells


## Counts the rewards up from zero over COUNT_UP_S seconds, then pops the cash figure on landing.
func _count_rewards(cash: int, rep: int) -> void:
	if _count_tw != null and _count_tw.is_valid():
		_count_tw.kill()
	_cash_val.scale = 1.0
	_set_px(_cash_val, _reward_px)
	_set_px(_rep_val, _reward_px)
	_cash_val.set_text(RaceHUD.money(cash))
	_cash_final_w = _cash_val.width()
	_rep_val.set_text(RaceHUD.group_int(rep))
	_rep_final_w = _rep_val.width()
	_cash_val.set_text(RaceHUD.money(0))
	_rep_val.set_text("0")
	_count_tw = create_tween().set_parallel(true)
	_count_tw.tween_method(_set_cash, 0.0, float(cash), COUNT_UP_S)
	_count_tw.tween_method(_set_rep, 0.0, float(rep), COUNT_UP_S)
	_count_tw.chain().tween_property(_cash_val, "scale", 1.0, 0.22).from(CASH_POP)
	if cash > 0:
		UiSounds.cash()  # one tick when the payout starts counting up


## Sets a text's pixel size and reshapes its line (set_text alone keeps the old shape when the text is unchanged).
static func _set_px(t: HudText, px: int) -> void:
	if t.size_px == px:
		return
	t.size_px = px
	var s: String = t.text
	t.text = ""
	t.set_text(s)


## Entrance: the rows fill in one after another under the board's fade, like a timing board.
func _cascade_rows() -> void:
	_row_tw = create_tween().set_parallel(true)
	for ri: int in _row_texts.size():
		for t: HudText in _row_texts[ri]:
			t.modulate.a = 0.0
		_row_tw.tween_method(_set_row_alpha.bind(ri), 0.0, 1.0, 0.25).set_delay(0.12 + 0.04 * float(ri))


func _set_row_alpha(v: float, ri: int) -> void:
	if ri < 0 or ri >= _row_texts.size():
		return
	for t: HudText in _row_texts[ri]:
		t.modulate.a = v
	_board.queue_redraw()


## Earned stars pop in one after another (overshoot scale plus an expanding ring); unearned ones stay dim.
func _pop_stars() -> void:
	if _star_tw != null and _star_tw.is_valid():
		_star_tw.kill()
	_star_pop = [0.0, 0.0, 0.0]
	if not _show_stars or _stars <= 0:
		return
	_star_tw = create_tween().set_parallel(true)
	for i: int in mini(_stars, GameState.MAX_STARS):
		_star_tw.tween_method(_set_star_pop.bind(i), 0.0, 1.0, STAR_POP_S).set_delay(STAR_DELAY_S + STAR_STEP_S * float(i))


func _set_star_pop(v: float, index: int) -> void:
	_star_pop[index] = v
	_board.queue_redraw()


## Star pop scale: 0 -> about 1.1 -> 1 (back ease out), used by the painter and the tests.
static func pop_scale(t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	var u: float = t - 1.0
	return 1.0 + 2.70158 * u * u * u + 1.70158 * u * u


## Where the finish-line checker goes: CHECKER_GAP_PX after the title, centred on the title's height.
static func checker_rect(title_at: Vector2, title_w: float, title_h: float) -> Rect2:
	return Rect2(Vector2(title_at.x + title_w + CHECKER_GAP_PX, title_at.y + (title_h - CHECKER_H) * 0.5), Vector2(CHECKER_W, CHECKER_H))


## Squares of a finish-line checker inside r, cell px each, like a flag: the cells where row and column
## have the same parity. The painter draws each one pearl; the tests read the layout from here.
static func checker_rects(r: Rect2, cell: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if cell <= 0.0:
		return out
	var cols: int = int(r.size.x / cell)
	var rows: int = int(r.size.y / cell)
	for row: int in rows:
		for col: int in cols:
			if (row + col) % 2 == 0:
				out.append(Rect2(r.position + Vector2(float(col), float(row)) * cell, Vector2(cell, cell)))
	return out


func get_star_pop() -> Array[float]:
	return _star_pop.duplicate()


func _set_cash(v: float) -> void:
	_cash_val.set_text(RaceHUD.money(int(v)))
	_board.queue_redraw()


func _set_rep(v: float) -> void:
	_rep_val.set_text(RaceHUD.group_int(int(v)))
	_board.queue_redraw()


# --- painting ---------------------------------------------------------------------------------------------

## Rect of a node in the board's own space.
func _local_rect(n: Control) -> Rect2:
	var g: Rect2 = n.get_global_rect()
	return Rect2(g.position - _board.get_global_rect().position, g.size)


## Chamfered outline of r like MSTheme.box(): top-right and bottom-left corners cut, straight sides.
static func _chamfer_pts(r: Rect2) -> PackedVector2Array:
	var cut: float = minf(float(MSTheme.CHAMFER_PX), minf(r.size.x, r.size.y) * 0.5)
	return PackedVector2Array([
		r.position,
		Vector2(r.end.x - cut, r.position.y),
		Vector2(r.end.x, r.position.y + cut),
		r.end,
		Vector2(r.position.x + cut, r.end.y),
		Vector2(r.position.x, r.end.y - cut)])


static func _fill_chamfer(c: CanvasItem, r: Rect2, col: Color) -> void:
	c.draw_colored_polygon(_chamfer_pts(r), col)


static func _outline_chamfer(c: CanvasItem, r: Rect2, col: Color, width: float) -> void:
	var p: PackedVector2Array = _chamfer_pts(r.grow(-width * 0.5))
	var loop: PackedVector2Array = p.duplicate()
	loop.append(p[0])
	c.draw_polyline(loop, col, width, true)


func _paint_board(c: Control) -> void:
	var sep: float = float(MSTheme.GRID_PX * 2)
	var table: Rect2 = _local_rect(_table_slot)
	var rewards: Rect2 = _local_rect(_reward_slot)
	var title_at: Vector2 = _local_rect(_title_slot).position
	var sub_at: Vector2 = _local_rect(_sub_slot).position

	_title.pos = title_at
	_subtitle.pos = sub_at

	# Table: header row, then one row per result. Rows are inset by the panel margins, cells by the row margins.
	var inner_x: float = table.position.x + MSTheme.BUTTON_PAD_X
	var inner_w: float = table.size.x - MSTheme.BUTTON_PAD_X * 2.0
	var cells_x: float = inner_x + MSTheme.BUTTON_PAD_X
	var cells_w: float = inner_w - MSTheme.BUTTON_PAD_X * 2.0
	var name_w: float = cells_w - (COL_POS_W + COL_TIME_W + COL_GAP_W + COL_BEST_W) - sep * 4.0
	var col_x: Array[float] = [cells_x, cells_x + COL_POS_W + sep]
	col_x.append(col_x[1] + name_w + sep)
	col_x.append(col_x[2] + COL_TIME_W + sep)
	col_x.append(col_x[3] + COL_GAP_W + sep)
	var col_w: Array[float] = [COL_POS_W, name_w, COL_TIME_W, COL_GAP_W, COL_BEST_W]
	var y: float = table.position.y + MSTheme.BUTTON_PAD_Y
	var head_h: float = _head_texts[0].height() + ROW_PAD_Y * 2.0
	for i: int in _head_texts.size():
		var t: HudText = _head_texts[i]
		t.pos = Vector2(_aligned_x(col_x[i], col_w[i], t.width(), i >= 2), y + (head_h - t.height()) * 0.5)
	y += head_h
	var head_rule_y: float = y - 1.0
	var highlight: Rect2 = Rect2()
	var has_highlight: bool = false
	var chips: Array[Rect2] = []
	var bands: Array[Rect2] = []  ## zebra stripes of the odd rows: the timing-board read
	var row_slot: float = (table.end.y - MSTheme.BUTTON_PAD_Y - y) / maxf(float(_row_texts.size()), 1.0)
	for ri: int in _row_texts.size():
		var cells: Array = _row_texts[ri]
		var row_h: float = clampf(row_slot, maxf(_row_min_h(), (cells[0] as HudText).height() + ROW_PAD_Y * 2.0), ROW_MAX_H)
		for i: int in cells.size():
			var t: HudText = cells[i]
			t.pos = Vector2(_aligned_x(col_x[i], col_w[i], t.width(), i >= 2), y + (row_h - t.height()) * 0.5)
		var name_h: float = (cells[1] as HudText).height()
		chips.append(Rect2(col_x[1] - CHIP_W - 14.0, y + (row_h - name_h * 0.9) * 0.5, CHIP_W, name_h * 0.9))
		if _row_player[ri]:
			highlight = Rect2(inner_x, y, inner_w, row_h)
			has_highlight = true
		elif ri % 2 == 1:
			bands.append(Rect2(inner_x, y, inner_w, row_h))
		y += row_h

	# Hero column (UI_SYSTEM results payoff): the place at hero size with its stars beside it, then CASH and REP at
	# display size. Free height is shared between the block gaps so the column never opens a hole.
	var rx: float = rewards.position.x + MSTheme.BUTTON_PAD_X * 1.5
	var r_right: float = rewards.end.x - MSTheme.BUTTON_PAD_X
	var ry: float = rewards.position.y + MSTheme.BUTTON_PAD_Y
	_hero_pos.pos = Vector2(rx, ry)
	_hero_suffix.pos = Vector2(rx + _hero_pos.width() + float(MSTheme.GRID_PX), ry + (_hero_pos.height() - _hero_suffix.height()) * 0.28)
	var star_r: float = STAR_R * minf(MSTheme.k(), PANEL_TEXT_MAX_K)
	var star_step: float = STAR_STEP * minf(MSTheme.k(), PANEL_TEXT_MAX_K)
	var stars_w: float = star_step * float(GameState.MAX_STARS - 1) + star_r * 2.0
	var hero_w: float = _hero_pos.width() + ((float(MSTheme.GRID_PX) + _hero_suffix.width()) if _hero_suffix.text != "" else 0.0)
	# Stars ride the place's row, centred on its glyphs; on a column too narrow for both they drop under it.
	var stars_beside: bool = rx + hero_w + sep * 2.0 + stars_w <= r_right
	var star_left: float = rx + hero_w + sep * 2.0 if stars_beside else rx
	var star_y: float = ry + _hero_pos.height() * 0.46 if stars_beside else ry + _hero_pos.height() + sep + star_r + 6.0
	var star_right: float = star_left + stars_w
	# NEW BEST hangs under the stars, beside the place: part of the hero read, and the REP column stays one value wide.
	var best_h: float = (_best_tag.height() + sep * 0.5) if _best_tag.text != "" else 0.0
	_best_tag.pos = Vector2(star_left, star_y + star_r + sep * 0.5)
	var stars_h: float = (star_r * 2.0 + sep + best_h) if _show_stars and not stars_beside else 0.0
	# CASH and REP side by side on one row at display size (REP's column starts after the final cash figure, so the
	# count-up does not shift it), the XP line under them. A pair wider than the column (a five-digit payout on the
	# 16:9 phone) shrinks both figures to fit instead of running into the table. On a narrow column (seen on the
	# 2868x1320 store frame: the line ran past the panel) LEVEL UP moves to the subtitle under the title.
	var fit: float = _reward_fit(r_right - rx)
	_set_px(_cash_val, roundi(float(_reward_px) * fit))
	_set_px(_rep_val, roundi(float(_reward_px) * fit))
	if _xp_full != _xp_short and not _lvl_moved and rx + _xp_tag.width() > r_right:
		_lvl_moved = true
		_xp_tag.set_text(_xp_short)
		_subtitle.set_text("%s  ·  %s" % [_subtitle.text, I18n.t("results.level_up")])
	var xp_h: float = (_xp_tag.height() + sep * 0.5) if _xp_tag.text != "" else 0.0
	var text_h: float = _hero_pos.height() + _cash_caption.height() + _cash_val.height() + sep * 2.0 + xp_h
	var free_h: float = rewards.end.y - MSTheme.BUTTON_PAD_Y * 2.0 - ry - text_h - stars_h
	var gap: float = clampf(free_h / 2.0, 0.0, sep * 4.0)
	ry += _hero_pos.height() + sep + stars_h + gap
	var rep_x: float = rx + maxf((r_right - rx) * 0.5, maxf(_cash_final_w * fit, _cash_caption.width()) + sep * 4.0)
	rep_x = minf(rep_x, r_right - maxf(_rep_final_w * fit, _rep_caption.width()))  # the half-column start never pushes REP out
	_cash_caption.pos = Vector2(rx, ry)
	_rep_caption.pos = Vector2(rep_x, ry)
	ry += _cash_caption.height() + sep
	_cash_val.pos = Vector2(rx, ry)
	_cash_val.pivot = _cash_val.pos + Vector2(_cash_val.width(), _cash_val.height()) * 0.5
	_rep_val.pos = Vector2(rep_x, ry)
	_xp_tag.pos = Vector2(rx, ry + _cash_val.height() + sep * 0.5)

	# The player's car on a podium rule at the right end of the title row: the payoff has a car, not only numbers.
	var car_rect: Rect2 = Rect2()
	if _car_tex != null:
		var car_h: float = maxf(table.position.y - 12.0 - title_at.y - CAR_STEP_PX, 0.0)
		var img_h: float = car_h * CAR_IMG_K  # the thumbnail has clear margins: drawn larger, the car itself fills the row
		var rule_y: float = title_at.y + car_h
		car_rect = Rect2(table.end.x - img_h * 2.0 * 0.92, rule_y + img_h * 0.14 - img_h, img_h * 2.0, img_h)
		_car_name.pos = Vector2(car_rect.position.x + car_rect.size.x * 0.12 - _car_name.width() - 16.0, rule_y - _car_name.height() - 6.0)
	# Pass 1: rects.
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(MSTheme.BG.r, MSTheme.BG.g, MSTheme.BG.b, _dim_alpha))
	if _car_tex != null and car_rect.size.x > 0.0 and _car_name.pos.x > title_at.x + _title.width() + CHECKER_W + 40.0:
		c.draw_texture_rect(_car_tex, car_rect, false)
		c.draw_rect(Rect2(_car_name.pos.x, title_at.y + (table.position.y - 12.0 - title_at.y - CAR_STEP_PX), table.end.x - _car_name.pos.x, CAR_STEP_PX), MSTheme.GOLD if _hero_place == 1 else MSTheme.RED)
	else:
		_car_name.pos = Vector2(-10000.0, -10000.0)  # no room (or no thumbnail): the name goes with the car
	_fill_chamfer(c, table, MSTheme.PLATE_BG)
	for band: Rect2 in bands:
		c.draw_rect(band, MSTheme.tint(MSTheme.PEARL, 0.03))
	c.draw_rect(Rect2(inner_x, head_rule_y, inner_w, HEAD_RULE_PX), MSTheme.tint(MSTheme.RED, 0.8))
	_fill_chamfer(c, rewards, MSTheme.PLATE_BG)
	c.draw_rect(Rect2(rewards.position, Vector2(ROW_EDGE_PX, rewards.size.y)), MSTheme.GOLD if _victory else MSTheme.RED)
	c.draw_rect(Rect2(_hero_pos.pos.x, _hero_pos.pos.y + _hero_pos.height() * HERO_BASE_K, (rewards.size.x - MSTheme.BUTTON_PAD_X * 3.0) * 0.6, 3.0),
		MSTheme.GOLD if _hero_place == 1 else MSTheme.RED)  # the place's base rule, like a podium step
	if _victory:  # the win reads before the subtitle: a gold rule under the title
		c.draw_rect(Rect2(title_at + Vector2(0.0, _title.height() + 2.0), Vector2(_title.width(), 3.0)), MSTheme.GOLD)
	# Finish-line checker right after the title: the flag this race ran to, read with the title (D1 #14: at the far
	# end of the row it sat alone and read as a stray mark). Skipped if the title is long.
	var checker: Rect2 = checker_rect(title_at, _title.width(), _title.height())
	if checker.end.x < table.end.x:
		for sq: Rect2 in checker_rects(checker, CHECKER_CELL):
			c.draw_rect(sq, MSTheme.tint(MSTheme.PEARL, 0.66))
	if has_highlight:
		_fill_chamfer(c, highlight, MSTheme.tint(MSTheme.RED, 0.14))
		c.draw_rect(Rect2(highlight.position, Vector2(ROW_EDGE_PX, highlight.size.y)), MSTheme.RED)
	for ci: int in chips.size():
		c.draw_rect(chips[ci], _row_paint[ci])  # paint chip: a plain swatch
	if _show_stars:
		for i: int in GameState.MAX_STARS:
			var cx: float = star_right - star_r - float(GameState.MAX_STARS - 1 - i) * star_step
			if i < _stars:
				var sc: float = pop_scale(_star_pop[i])
				if sc > 0.05:  # a star a few px across fails to triangulate
					c.draw_colored_polygon(EventSelect.star_points(Vector2(cx, star_y), star_r * sc), MSTheme.GOLD)
			else:
				c.draw_colored_polygon(EventSelect.star_points(Vector2(cx, star_y), star_r), EventSelect.STAR_OFF)
	for b: Button in _buttons:
		if b.visible:
			_fill_chamfer(c, _local_rect(b), _button_fill(b))
	# Pass 2: lines.
	_outline_chamfer(c, table, MSTheme.BORDER, 1.0)
	_outline_chamfer(c, rewards, MSTheme.BORDER, 1.0)
	if has_highlight:
		_outline_chamfer(c, highlight, MSTheme.RED, 1.0)
	if _show_stars:
		for i: int in mini(_stars, GameState.MAX_STARS):
			var t: float = _star_pop[i]
			if t > 0.0 and t < 1.0:
				var cx2: float = star_right - star_r - float(GameState.MAX_STARS - 1 - i) * star_step
				c.draw_arc(Vector2(cx2, star_y), star_r * (1.0 + t * BURST_GROW), 0.0, TAU, 40, MSTheme.tint(MSTheme.GOLD, 1.0 - t), 3.0, true)
	for b: Button in _buttons:
		if b.visible:
			_outline_chamfer(c, _local_rect(b), _button_edge(b), 1.0)
			if b.has_focus():
				_outline_chamfer(c, _local_rect(b), MSTheme.PEARL, FOCUS_COL_PX)
	# Pass 3: text, one draw per pixel size.
	HudText.paint(c, _all_texts)


static func _aligned_x(x: float, w: float, text_w: float, right: bool) -> float:
	return x + (w - text_w if right else 0.0)


func _button_fill(b: Button) -> Color:
	if b == _primary and not b.disabled:
		var hot: bool = b.get_draw_mode() in [BaseButton.DRAW_HOVER, BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
		return Color(1.0, 0.36, 0.29, 1.0) if hot else MSTheme.PRIMARY_FILL
	match b.get_draw_mode():
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
			return MSTheme.tint(MSTheme.RED, 0.32)
		BaseButton.DRAW_HOVER:
			return MSTheme.tint(MSTheme.RED, 0.16)
		BaseButton.DRAW_DISABLED:
			return MSTheme.DISABLED_BG
	return Color(MSTheme.PANEL_BG.r, MSTheme.PANEL_BG.g, MSTheme.PANEL_BG.b, 0.0)  # ghost: a quiet secondary action, outline only


func _button_edge(b: Button) -> Color:
	match b.get_draw_mode():
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED, BaseButton.DRAW_HOVER:
			return MSTheme.RED
		BaseButton.DRAW_DISABLED:
			return MSTheme.tint(MSTheme.MUTED, 0.3)
	return MSTheme.tint(MSTheme.TITANIUM, 0.32) if b != _primary else MSTheme.BORDER  # the ghost's outline is its only edge
