class_name ResultsScreen
extends Control
## Race results as a podium moment, not a table: the player's car large on a light pool, the finish place at hero
## size, stars, then CASH / REP / XP as plain big numbers between hairlines. The standings are a quiet list on the
## right (the player's row has a red edge and brighter type). One dominant NEXT / RETRY button bottom-right, the
## other actions as quiet icon + text buttons bottom-left. Emits retry_pressed, garage_pressed, menu_pressed,
## replay_pressed or next_pressed.
## Draw cost: containers only place empty slots and the buttons. Everything else (scrims, car, hairlines, rows, texts)
## is painted by one canvas item (_paint_board) in passes (rects, lines, text by size), a handful of draws.
## The buttons draw only their label and icon; the background of the primary one is painted under it by the board.

signal retry_pressed
signal garage_pressed
signal menu_pressed
signal replay_pressed
signal next_pressed

const RACE_SCENE: String = "res://race/race_scene.tscn"
const GOALS: GDScript = preload("res://core/goals.gd")
const ICON: GDScript = preload("res://ui/theme/ui_icon.gd")
const NEXT_INFO_PX: int = 17  ## the next-event line beside the lead button
const GAP_HINT_S: float = 0.5  ## second place within this of the winner shows the gap next to the place
const TOAST_S: float = 3.5  ## goal-complete toast: visible time before it fades
const TOAST_PX: int = 22
const STAR_R: float = 32.0
const STAR_STEP: float = 80.0
const COUNT_UP_S: float = 1.1
const CASH_POP: float = 1.12  ## the cash figure lands this much larger and settles
const HERO_PX: int = roundi(MSTheme.TYPE_HERO * 1.75)  ## the finish place is the one number this screen is about
const HERO_SUFFIX_PX: int = 44
const HERO_BADGE_K: float = 0.9  ## the stars (and NEW BEST) ride this far down the place's line box: under the digits, not under the descent
const STAR_POP_S: float = 0.55
const STAR_DELAY_S: float = 0.45  ## first star pops this long after the count-up starts, then one per step
const STAR_STEP_S: float = 0.38
const BURST_GROW: float = 1.9
const ROW_MAX_H: float = 84.0  ## rows share the slot height up to this
const PANEL_TEXT_MAX_K: float = 1.25  ## the hero column is narrow on a phone, so its type grows less than the rest
const TITLE_PX: int = 48
const SUB_PX: int = 22
const ROW_PX: int = 22
const REWARD_PX: int = MSTheme.TYPE_DISPLAY + 20  ## cash and REP: the count-up reads as the reward, not a table cell
const REWARD_LABEL_PX: int = 18
const COL_POS_W: float = 56.0
const COL_TIME_W: float = 176.0
const COL_GAP_W: float = 176.0  ## widest a gap may get: "+1:05.48" at the phone font size
const ROW_MIN_H: float = 60.0
const ROW_MIN_H_RACE: float = 40.0  ## over the race world the rows are tighter so the block ends high and the car shows below
const HERO_RACE_K: float = 0.4  ## over the race world the place and the cash figures are smaller for the same reason
const REWARD_RACE_K: float = 0.65
const EDGE_Y_RACE_PX: float = 32.0  ## top edge over the race world: the title sits higher so the block ends higher
const TABLE_W: float = 560.0  ## minimum; the standings take their share of the row after the hero column
const REWARD_W: float = 480.0
const REWARD_W_PHONE: float = 560.0
const HERO_STRETCH: float = 1.45  ## the hero column gets this share of the row against 1.0 for the standings
const PRIMARY_W_K: float = 2.0  ## the one primary button is this much wider than its base, the quiet ones sit at SECONDARY_W_K
const SECONDARY_W_K: float = 0.7
const PRIMARY_H_K: float = 1.25  ## the primary is taller than the 88 px row, the quiet ones are not
const SECONDARY_H_K: float = 1.0
const EDGE_PX: float = 96.0
const EDGE_Y_PX: float = 56.0
const BUTTON_GAP_PX: float = 8.0
const ROW_PAD_Y: float = MSTheme.BUTTON_PAD_Y * 0.5
const FOCUS_COL_PX: float = 2.0
const RACE_PLATE_A: float = 0.82  ## the plates behind the type when the results sit over the race world
const CHIP_W: float = 8.0  ## car paint chip beside each driver name
const BUTTON_MIN_H_PX: float = 88.0  ## footer buttons, desktop and phone (the phone height is larger)
const REVIEW_DELAY_S: float = 1.5  ## the rating sheet waits for the board's entrance
const CHECKER_CELL: float = 6.0  ## finish-line checker beside the title
const CHECKER_W: float = 120.0
const CHECKER_H: float = 12.0
const CHECKER_GAP_PX: float = 28.0  ## air between the title and its checker
const HAIR_PX: float = 1.5
const DIM_A: float = 0.84  ## full-screen dim of the board outside a race
const SHADE_A: float = 0.56  ## darkness behind the type over the race world (_race_shade)
const ROW_EDGE_PX: float = 4.0  ## red edge on the player's row
const ROW_INSET_PX: float = 20.0  ## standings text sits this far in from the row edge
const CAR_FLOOR_UV: float = 0.817  ## the car thumbnails put the tyres' contact line this far down the image
const CAR_BODY_L: float = 0.133  ## and the car body spans these shares of the image width
const CAR_BODY_R: float = 0.77
const CAR_BODY_TOP: float = 0.258
const REFLECT_K: float = 0.3  ## reflection depth in image heights
const SLIDE_PX: float = MSTheme.MOTION_SLIDE_PX * 2.0  ## the columns slide in from the sides when the board is revealed
const ENTER_S: float = MSTheme.MOTION_ENTER_S + 0.1


## The single canvas item the screen paints into.
class Board:
	extends Control
	var painter: Callable

	func _draw() -> void:
		painter.call(self)


var _board: Board
var _title_slot: Control
var _sub_slot: Control
var _table_slot: Control  ## the standings column
var _reward_slot: Control  ## the hero column: car, place, stars, rewards
var _title: HudText
var _subtitle: HudText
var _sub_base_px: int = 0
var _head_texts: Array[HudText] = []  ## POS, DRIVER, TIME, GAP, BEST LAP (the last one captions the best-lap line)
var _row_texts: Array = []  ## per result row: Array[HudText] (pos, name, time, gap, best; the best cell is not painted)
var _row_player: Array[bool] = []
var _row_names: Array[String] = []
var _cash_caption: HudText
var _rep_caption: HudText
var _hero_pos: HudText
var _hero_suffix: HudText
var _hero_place: int = 0
var _online := false
var _hero_fit_key: Vector3 = Vector3.ZERO  ## column size and text the hero size was fitted for
var _primary: Button = null
var _star_pop: Array[float] = [0.0, 0.0, 0.0]  ## 0..1 pop progress per star
var _star_tw: Tween = null
var _cash_val: HudText
var _rep_val: HudText
var _best_tag: HudText  ## Personal race time compared to the previous record
var _best_val: HudText  ## the player's best lap, under the standings
var _xp_tag: HudText  ## XP earned and the player level, under the REP value
var _income_tag: HudText  ## territory income (owned districts) or the replay rate, under the XP line
var _wallet_tag: HudText  ## the wallet after the whole payout (race cash, first-race bonus, goals), under the XP line
var _next_info: HudText  ## the next event beside the NEXT EVENT button: line 1 (its name, or the whole line when it fits)
var _next_info2: HudText  ## line 2 (place, time of day and win cash when the name has its own line)
var _next_variants: Array = []  ## candidate layouts, each an Array of 1 or 2 strings, the fullest first
var _next_key: String = ""  ## room and variants the layout was chosen for
var _next_pick: Array = []  ## the layout chosen for the room
var _lvl_moved: bool = false  ## the XP line was wider than the column (phone layout): LEVEL UP went to the subtitle
var _xp_full: String = ""  ## the whole XP line (xp_text)
var _xp_short: String = ""  ## the XP line without the LEVEL UP prefix
var _row_paint: Array[Color] = []  ## per result row: the car's paint colour for its chip
var _all_texts: Array[HudText] = []  ## sorted by pixel size, the order HudText.paint needs
var _next_btn: Button
var _retry_btn: Button
var _show_stars: bool = false  ## the finished event is on the career ladder: paint its stars under the place
var _stars: int = 0
var _next_id: String = ""  ## the unlocked event the NEXT EVENT button starts, "" = button hidden
var _event_id_override: String = ""
var _toast: Control = null  ## bottom-left box under the CASH / REP block: the goal toast and the next-goal line (never over the table)
var _toast_label: Label = null
var _toast_tw: Tween = null
var _goal_text: String = ""
var _toast_panel: Control = null  ## the fading toast inside _toast
const GARAGE_SCENE: String = "res://ui/garage/garage.tscn"
const GOAL_BOX_W: float = 0.5  ## the goal box takes the left half: the standings table sits on the right
var _mode: String = RaceConfig.MODE_RACE  ## race mode of the finished run: title and the drift score / elimination cells
var _garage_btn: Button
var _menu_btn: Button
var _replay_btn: Button
var _buttons: Array[Button] = []
var _footer: HBoxContainer
var _footer_gap: Control  ## pushes the primary button to the right edge, the quiet ones sit left
var _car_tex: Texture2D = null  ## the player's car thumbnail: the podium moment
var _car_name: HudText
var _glow_tex: GradientTexture2D  ## the light pool under the car
var _streak_tex: GradientTexture2D  ## the light streak along the floor
var _count_tw: Tween = null
var _fade_tw: Tween = null  ## entrance fade of the board, killed before a new one starts
var _row_tw: Tween = null  ## entrance cascade of the result rows
var _enter_tw: Tween = null
var _enter: float = 1.0  ## 0..1 slide-in of the columns, started when the board is revealed
var _text_nodes: Array = []  ## [node, i18n key]
var _over_race: bool = false  ## shown over the race world: no backdrop, the finish orbit shows through
var _margin: MarginContainer  ## title, columns and the footer buttons (hidden under the reward sequence)
var intro: ResultsIntro = null  ## the full-screen reward sequence over the board, null once it ends (or reduced motion)
var _victory: bool = false  ## the player finished first: gold accents mark the win
var _cash_final_w: float = 0.0  ## width of the final cash figure: the REP column starts after it
var _rep_final_w: float = 0.0  ## width of the final REP figure at the full reward size
var _compact_results: bool = false
var _reward_px: int = 0  ## cash and REP size before the fit to a narrow column
var _hero_base_px: int = 0
var _player_best: String = ""  ## the player's best lap as text, "" = none to show


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over_race = _in_race_world()
	if not _over_race:
		add_child(MenuBackdrop.new(0.0, 0.5))
	_make_light_textures()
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

	_title = _text("display", TITLE_PX, MSTheme.TEXT)
	_subtitle = _text("tracked", SUB_PX, MSTheme.TITANIUM)
	_sub_base_px = _subtitle.size_px
	_title_slot = _slot(col, Vector2(0.0, _title.height()))
	_sub_slot = _slot(col, Vector2(0.0, _subtitle.height()))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 4))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	# The payoff leads (UI_AUDIT 2026-12-08 #2): the hero column with the car, place, stars, cash and REP on the left,
	# the standings secondary on the right.
	_reward_slot = _slot(body, Vector2(REWARD_W_PHONE if MSTheme.phone else REWARD_W, 0.0))
	_reward_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reward_slot.size_flags_stretch_ratio = HERO_STRETCH
	_table_slot = _slot(body, Vector2(TABLE_W, 0.0))
	_table_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _over_race:
		# The block hugs its content and the footer keeps the bottom edge, so the car stays visible in the open
		# lower part of the frame instead of sitting behind a column that runs down to the buttons.
		body.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var open_h := Control.new()
		open_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		open_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(open_h)
		_reward_slot.resized.connect(_fit_body)

	var hero_k: float = HERO_RACE_K if _over_race else 1.0
	var reward_k: float = REWARD_RACE_K if _over_race else 1.0
	_hero_base_px = roundi(HERO_PX * hero_k)
	_hero_pos = _ptext("slant", _hero_base_px, MSTheme.TEXT)
	_hero_suffix = _ptext("slant", roundi(HERO_SUFFIX_PX * maxf(hero_k, 0.7)), MSTheme.TITANIUM)
	_cash_caption = _ptext("tracked", REWARD_LABEL_PX, MSTheme.MUTED)
	_cash_val = _ptext("digits", roundi(REWARD_PX * reward_k), MSTheme.GOLD)
	_rep_caption = _ptext("tracked", REWARD_LABEL_PX, MSTheme.MUTED)
	_rep_val = _ptext("digits", roundi(REWARD_PX * reward_k), MSTheme.TEXT)  # cash and REP both count up at display size, cash in gold
	_reward_px = _cash_val.size_px
	_best_tag = _ptext("tracked", REWARD_LABEL_PX, MSTheme.GO)
	_best_tag.set_text("")
	_xp_tag = _ptext("tracked", REWARD_LABEL_PX, MSTheme.TITANIUM)
	_xp_tag.set_text("")
	_income_tag = _ptext("tracked", REWARD_LABEL_PX, MSTheme.GOLD)
	_income_tag.set_text("")
	_wallet_tag = _ptext("tracked", REWARD_LABEL_PX, MSTheme.PEARL)
	_wallet_tag.set_text("")
	_next_info = _text("tracked", NEXT_INFO_PX, MSTheme.TITANIUM)
	_next_info.set_text("")
	_next_info2 = _text("tracked", NEXT_INFO_PX, MSTheme.TITANIUM)
	_next_info2.set_text("")
	_best_val = _text("digits", ROW_PX, MSTheme.TEXT)
	_cash_val.set_text(RaceHUD.money(0))
	_rep_val.set_text("0")
	for i: int in 5:
		_head_texts.append(_text("tracked", 16, MSTheme.MUTED))

	_footer = HBoxContainer.new()
	_footer.alignment = BoxContainer.ALIGNMENT_END
	_footer.add_theme_constant_override("separation", int(BUTTON_GAP_PX))
	col.add_child(_footer)
	_next_btn = _button(_footer, "results.next", _on_next, "next")
	_next_btn.custom_minimum_size.x = MSTheme.BUTTON_MIN_W * 0.75  # the label is wider than the other footer buttons
	_next_btn.visible = false
	_retry_btn = _button(_footer, "results.retry", func() -> void: retry_pressed.emit(), "quick")
	_replay_btn = _button(_footer, "results.replay", func() -> void: replay_pressed.emit(), "play")
	_garage_btn = _button(_footer, "results.garage", func() -> void: garage_pressed.emit(), "garage")
	_menu_btn = _button(_footer, "results.menu", func() -> void: menu_pressed.emit(), "back")
	_footer_gap = Control.new()
	_footer_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer.add_child(_footer_gap)
	_car_name = _text("tracked", 20, MSTheme.TITANIUM)

	Settings.changed.connect(_on_settings_changed)
	_refresh_text()
	_sort_texts()
	_retry_btn.grab_focus()


## Two small gradient textures the painter tints: a radial light pool and a horizontal streak that fades at both ends.
func _make_light_textures() -> void:
	var pool := Gradient.new()
	pool.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	pool.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	_glow_tex = GradientTexture2D.new()
	_glow_tex.gradient = pool
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	_glow_tex.width = 256
	_glow_tex.height = 128
	var line := Gradient.new()
	line.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	line.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_streak_tex = GradientTexture2D.new()
	_streak_tex.gradient = line
	_streak_tex.width = 256
	_streak_tex.height = 4


## Shrink factor of the CASH and REP figures for a hero column col_w wide. One copy, so _fit_body measures the same
## figures _paint_board draws.
func _reward_fit(col_w: float) -> float:
	var sep: float = float(MSTheme.GRID_PX * 2)
	var pair_w: float = maxf(_cash_final_w, _cash_caption.width()) + maxf(_rep_final_w, _rep_caption.width())
	return clampf((col_w - sep * 4.0) / maxf(pair_w, 1.0), 0.6, 1.0)


## Sizes of the hero column for a column col_w wide: how the stars sit (beside the place only over the race world,
## otherwise under it), the height of the place and its badges, of the reward block, and the total the column needs.
## One copy for the painter and _fit_body, so the over-race body is exactly as tall as its content.
func _stack(col_w: float) -> Dictionary:
	var sep: float = float(MSTheme.GRID_PX * 2)
	var kk: float = minf(MSTheme.k(), PANEL_TEXT_MAX_K)
	var star_r: float = STAR_R * kk
	var star_step: float = STAR_STEP * kk
	var stars_w: float = star_step * float(GameState.MAX_STARS - 1) + star_r * 2.0
	var hero_w: float = _hero_pos.width() + ((float(MSTheme.GRID_PX) + _hero_suffix.width()) if _hero_suffix.text != "" else 0.0)
	var beside: bool = (_over_race or _compact_results) and (col_w <= 0.0 or hero_w + sep * 2.0 + stars_w <= col_w)
	var fit: float = _reward_fit(col_w)
	if _compact_results:
		fit = minf(fit, REWARD_RACE_K)
	_set_px(_cash_val, roundi(float(_reward_px) * fit))
	_set_px(_rep_val, roundi(float(_reward_px) * fit))
	var has_tag: bool = _best_tag.text != ""
	var xp_h: float = (_xp_tag.height() + sep * 0.5) if _xp_tag.text != "" else 0.0
	if _income_tag.text != "":
		xp_h += _income_tag.height() + sep * (0.25 if _xp_tag.text != "" else 0.5)
	if _wallet_tag.text != "":
		xp_h += _wallet_tag.height() + sep * (0.25 if _xp_tag.text != "" else 0.5)
	var rewards_h: float = _cash_caption.height() + sep * 0.5 + _cash_val.height() + xp_h
	var hero_h: float = _hero_pos.height()
	var badge_h: float = maxf(star_r * 2.0 if _show_stars else 0.0, _best_tag.height() if has_tag else 0.0)
	var top_h: float = hero_h
	if beside:
		if has_tag:
			top_h = maxf(hero_h, hero_h * 0.46 + star_r + sep * 0.5 + _best_tag.height())
	elif badge_h > 0.0:
		top_h = hero_h * HERO_BADGE_K + badge_h
	return {"sep": sep, "star_r": star_r, "star_step": star_step, "stars_w": stars_w, "hero_w": hero_w, "beside": beside,
		"fit": fit, "rewards_h": rewards_h, "top_h": top_h, "badge_h": badge_h, "needed": top_h + sep * 1.5 + rewards_h}


## Height of the standings: header, rows at the compact height, and the best-lap line.
func _table_needed() -> float:
	var head_h: float = _head_texts[0].height() + ROW_PAD_Y * 2.0
	var best_h: float = (_best_val.height() + float(MSTheme.GRID_PX) * 3.0) if _player_best != "" else 0.0
	return head_h + float(_row_texts.size()) * _row_min_h() + best_h


## Over the race world: sets the body height to the taller of the hero column and the standings, so both end level
## and no lower than their content needs. Mirrors the maths of _paint_board through _stack.
func _fit_body() -> void:
	if not _over_race or _head_texts.is_empty():
		return
	var st: Dictionary = _stack(_reward_slot.size.x)
	var h: float = maxf(float(st["needed"]), _table_needed())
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


## Text for the hero column (grows less than the standings text on a phone).
func _ptext(kind: String, px: int, col: Color) -> HudText:
	var t := HudText.new(kind, MSTheme.font_px(roundi(px * minf(MSTheme.k(), PANEL_TEXT_MAX_K))), col, false)
	_all_texts.append(t)
	return t


func _button(parent: Container, key: String, handler: Callable, icon_kind: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W * 0.5 * (1.0 + (MSTheme.k() - 1.0) * 0.8), maxf(MSTheme.button_h(), BUTTON_MIN_H_PX))
	b.set_meta("base_w", b.custom_minimum_size.x)  # the label may widen it (Turkish), never shrink it
	b.set_meta("base_w0", b.custom_minimum_size.x)
	b.set_meta("icon_kind", icon_kind)
	b.pressed.connect(handler)
	b.add_theme_constant_override("h_separation", MSTheme.px(12.0))
	# The board paints the background; the button keeps only its label and icon (same font, colours and size from the theme).
	var none := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, none)
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited, b.button_down, b.button_up, b.visibility_changed, b.item_rect_changed]:
		sig.connect(_board.queue_redraw)
	parent.add_child(b)
	_text_nodes.append([b, key])
	_buttons.append(b)
	return b


## Icon width a button adds to its label (the icon plus the gap).
func _icon_extra(b: Button) -> float:
	return float(b.icon.get_width() + b.get_theme_constant("h_separation")) if b.icon != null else 0.0


func _refresh_text() -> void:
	for pair: Array in _text_nodes:
		var btn: Button = pair[0]
		btn.text = I18n.t(pair[1])
		var text_w: float = btn.get_theme_font("font").get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, btn.get_theme_font_size("font_size")).x
		var pad: float = 96.0 if btn == _primary else 48.0
		btn.custom_minimum_size.x = maxf(float(btn.get_meta("base_w", 0.0)), text_w + _icon_extra(btn) + pad)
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
## A solo lap has no prize, standings, career actions or review prompt.
func show_drive(car_name: String, seconds: float) -> void:
	_board.painter = _paint_drive
	_title.set_text(I18n.t("store.drive"))
	_subtitle.set_text(I18n.t("store.drive_done"))
	_car_name.set_text(car_name.to_upper())
	_cash_val.set_text("")
	_rep_val.set_text("")
	_set_px(_best_val, _cash_val.size_px)
	_best_val.color = MSTheme.GOLD
	_best_val.set_text(RaceHUD.fmt_time(seconds))
	_garage_btn.visible = false
	_next_btn.visible = false
	_primary = _menu_btn
	for pair: Array in _text_nodes:
		if pair[0] == _menu_btn:
			pair[1] = "store.drive_return"
	for b: Button in _buttons:
		_style_button(b, b == _primary)
	_footer.move_child(_primary, -1)
	_refresh_text()
	_primary.grab_focus.call_deferred()


func get_row_count() -> int:
	return _row_texts.size()


## XP line of the reward block: "+120 XP  ·  LEVEL 4", "LEVEL UP" in front when the result raised the level.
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
	_online = bool(rewards.get("online", false))
	var player_dnf := false
	for r: Dictionary in results:
		if bool(r.get("dnf", false)):
			if bool(r.get("is_player", false)):
				player_dnf = true
		elif int(r.get("position", 0)) == 1:
			leader_time = float(r.get("total_time", 0.0))
			player_won = bool(r.get("is_player", false))
	_mode = str(rewards.get("mode", RaceConfig.MODE_RACE))
	_victory = player_won
	_title.set_text(I18n.t("results.title") if _mode == RaceConfig.MODE_RACE else "%s · %s" % [I18n.t("results.title"), I18n.t("mode.%s" % _mode)])
	_subtitle.set_text(I18n.t("results.won") if player_won else I18n.t("results.done"))
	if player_dnf:
		_subtitle.set_text(I18n.t("net.unranked"))
	if int(rewards.get("evade_bonus", 0)) > 0:
		_subtitle.set_text("%s  ·  %s" % [_subtitle.text, I18n.t("pursuit.evade") % int(rewards["evade_bonus"])])
	if _row_tw != null and _row_tw.is_valid():
		_row_tw.kill()
	for row: Array in _row_texts:
		for t: HudText in row:
			_all_texts.erase(t)
	_row_texts.clear()
	_row_player.clear()
	_row_names.clear()
	_row_paint.clear()
	_player_best = ""
	for r: Dictionary in results:
		_row_texts.append(_result_row(r, leader_time))
		_row_player.append(bool(r.get("is_player", false)))
		_row_names.append(shown_name(r))
		_row_paint.append(_paint_of(r))
		if bool(r.get("is_player", false)) and float(r.get("best_lap", 0.0)) > 0.0:
			_player_best = RaceHUD.fmt_time(float(r["best_lap"]))
	_best_val.set_text(_player_best)
	_sort_texts()
	_cascade_rows()
	# The whole payout counts up: race cash, the one-time first-race bonus and the goals and milestones this result completed
	# (normally paid with the result), then the wallet is named in one line.
	var total_cash := 0
	for item: HudText in [_cash_caption, _cash_val, _rep_caption, _rep_val]:
		item.visible = not _online
	if not _online:
		total_cash = int(rewards.get("cash", 0)) + int(rewards.get("first_bonus", 0)) + int(rewards.get("district_income", 0)) + _show_goal_toast(rewards)
		_show_goal_line(rewards, total_cash)
		_count_rewards(total_cash, int(rewards.get("rep", 0)))
	_income_tag.set_text(income_text(rewards))
	_wallet_tag.set_text(I18n.t("results.wallet") % RaceHUD.money(GameState.get_cash()) if rewards.has("cash") else "")
	_best_tag.color = MSTheme.GO if bool(rewards.get("new_best", false)) else MSTheme.PEARL
	_best_tag.set_text(_record_text(rewards))
	_xp_full = xp_text(rewards)
	_xp_short = xp_text(rewards.merged({"level_up": false}, true))
	_xp_tag.set_text(_xp_full)
	_lvl_moved = false
	_xp_tag.color = MSTheme.GOLD if bool(rewards.get("level_up", false)) else MSTheme.TITANIUM
	_set_px(_subtitle, _sub_base_px)
	if int(rewards.get("conquered", 0)) > 0:
		_subtitle.set_text(conquest_text(rewards))
	elif int(rewards.get("defended", 0)) > 0:  # the defence race of an owned district (DistrictCatalog.DEFENCE_AFTER_RACES)
		_subtitle.set_text(I18n.t("results.defended") % I18n.t(DistrictCatalog.name_key(int(rewards["defended"]))))
	elif int(rewards.get("lost", 0)) > 0:
		_subtitle.set_text(I18n.t("results.lost") % I18n.t(DistrictCatalog.name_key(int(rewards["lost"]))))
	var gap_hint: String = ""
	if _third_star_missing(_current_event_id(), rewards, results):
		if not (int(rewards.get("conquered", 0)) > 0 or int(rewards.get("defended", 0)) > 0 or int(rewards.get("lost", 0)) > 0):
			_subtitle.set_text(I18n.t("results.third_star"))
		gap_hint = _gap_hint(results, leader_time)
	_fit_body()
	_board.modulate.a = 0.0  # entrance: the board fades in (one alpha tween, no per-frame cost)
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	_fade_tw = create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_fade_tw.tween_property(_board, "modulate:a", 1.0, 0.3)
	var event_id: String = _current_event_id()
	_show_stars = not _online and EventCatalog.index_of(event_id) >= 0
	_stars = int(rewards.get("stars", 0))
	var next: String = EventCatalog.next_id(event_id)
	_next_id = next if not _online and not next.is_empty() and GameState.is_event_unlocked(next) else ""
	_next_btn.visible = not _next_id.is_empty()
	_next_variants = next_event_variants(_next_id) if not _next_id.is_empty() else []
	_next_key = ""
	_primary = _next_btn if _next_btn.visible else _retry_btn
	var guided: bool = GarageHud.guided_part() != ""  # the first upgrade waits: GARAGE leads, as UPGRADE (ROADMAP step 7)
	for pair: Array in _text_nodes:
		if pair[0] == _garage_btn:
			pair[1] = "results.upgrade" if guided else "results.garage"
	_garage_btn.set_meta("icon_kind", "upgrade" if guided else "garage")
	if guided and not _next_btn.visible:  # the career leads (owner 2026-12-11): UPGRADE is primary only when no next race is open
		_primary = _garage_btn
	_retry_btn.visible = not _online
	if _online:
		_garage_btn.hide()
		_replay_btn.hide()
		_primary = _menu_btn
	for b: Button in _buttons:
		_style_button(b, b == _primary)
	_refresh_text()
	# UI_SYSTEM thumb zone: the one primary action sits bottom-right, the quiet ones in a row bottom-left.
	var order: Array[Button] = [_menu_btn, _retry_btn, _replay_btn, _garage_btn, _next_btn]
	for i: int in order.size():
		_footer.move_child(order[i], i)
	_footer.move_child(_footer_gap, _footer.get_child_count() - 1)
	_footer.move_child(_primary, -1)
	var car_id: String = GameState.get_selected_car()
	var thumb: String = GarageHud.THUMB_DIR + car_id + ".png"
	_car_tex = load(thumb) as Texture2D if ResourceLoader.exists(thumb) and not _over_race else null  # over the race the real car is the hero
	_car_name.set_text(CarBrands.display_name(car_id).to_upper() if _car_tex != null else "")
	_primary.grab_focus()
	var player_pos: int = 0
	for r: Dictionary in results:
		if bool(r.get("is_player", false)) and not player_dnf:
			player_pos = int(r.get("position", 0))
	var tr_dot: bool = Settings.language == "tr" and player_pos > 0  # the Turkish ordinal is a lone dot: set it in the hero face
	_hero_fit_key = Vector3.ZERO
	_set_px(_hero_pos, _hero_base_px)
	_hero_pos.set_text((str(player_pos) + ("." if tr_dot else "")) if player_pos > 0 else "-")
	_hero_pos.color = MSTheme.GOLD if player_pos == 1 else MSTheme.TEXT
	_hero_suffix.set_text(((I18n.ordinal(player_pos) if player_pos > 0 and not tr_dot else "") + ("  " + gap_hint if gap_hint != "" else "")).strip_edges())
	_hero_suffix.color = MSTheme.GOLD if player_pos == 1 else MSTheme.TITANIUM
	_hero_place = player_pos
	_subtitle.color = MSTheme.GOLD if _victory else MSTheme.TITANIUM
	_pop_stars()
	_enter = 0.0 if not MSTheme._still() else 1.0
	_play_intro(0 if _online else player_pos, rewards, total_cash)
	if intro == null:
		_start_enter()
	if player_won and not _online and ReviewPrompt.available():  # the system rating sheet, after the board has settled (ROADMAP step 8)
		var wins: int = int((GameState.profile.get("stats", {}) as Dictionary).get("wins", 0))
		get_tree().create_timer(REVIEW_DELAY_S).timeout.connect(func() -> void: ReviewPrompt.after_race(true, wins))
	_board.queue_redraw()


## The ladder race gave fewer than 3 stars for its place (not a time or score event, not a pursuit): 3 stars need the win.
func _third_star_missing(event_id: String, rewards: Dictionary, results: Array[Dictionary]) -> bool:
	if EventCatalog.index_of(event_id) < 0 or not rewards.has("cash") or int(rewards.get("stars", 0)) >= GameState.MAX_STARS:
		return false
	var ev: Dictionary = EventCatalog.find(event_id)
	if ev.has("star_times") or ev.has("star_scores") or int(rewards.get("evade_bonus", 0)) > 0 or _mode != RaceConfig.MODE_RACE:
		return false
	for r: Dictionary in results:
		if bool(r.get("is_player", false)):
			return int(r.get("position", 0)) > 1
	return false


## "+0,02 s" when the player is second within GAP_HINT_S of the winner, else "".
static func _gap_hint(results: Array[Dictionary], leader_time: float) -> String:
	for r: Dictionary in results:
		if bool(r.get("is_player", false)) and int(r.get("position", 0)) == 2:
			var gap: float = float(r.get("total_time", 0.0)) - leader_time
			if leader_time > 0.0 and gap >= 0.0 and gap <= GAP_HINT_S:
				return fmt_gap(gap)
	return ""


## Layouts of the next event beside the NEXT EVENT button, fullest first (same fields as the main menu's featured card):
## NAME · PLACE · TIME OF DAY · +CASH on one line, the name over the rest, the name over the cash, the name alone.
static func next_event_variants(id: String) -> Array:
	var ev: Dictionary = EventCatalog.find(id)
	var name: String = I18n.t(EventCatalog.name_key(id))
	var cash: String = "+" + RaceHUD.money(GameState.win_cash(id))
	var detail: String = "%s  ·  %s  ·  %s" % [I18n.t("place." + str(ev.get("place", "ortakoy"))), I18n.t("tod." + str(ev.get("tod", "night"))), cash]
	return [[name + "  ·  " + detail], [name, detail], [name, cash], [name]]


## The territory income line ("TERRITORY INCOME +1.056 (3 DISTRICTS)"), else the replay rate, else nothing.
static func income_text(rewards: Dictionary) -> String:
	if int(rewards.get("district_income", 0)) > 0:
		return I18n.t("results.district_income") % [RaceHUD.money(int(rewards["district_income"])), int(rewards.get("districts_held", 0))]
	return I18n.t("results.replay_rate") if bool(rewards.get("replay", false)) else ""


func get_income_text() -> String:
	return _income_tag.text


func get_wallet_text() -> String:
	return _wallet_tag.text


func get_next_info_text() -> String:
	return _next_info.text if _next_info2.text == "" else _next_info.text + "\n" + _next_info2.text


## Look of one footer button: the lead is the big red call to action (icon after the label), the rest are quiet
## icon + text buttons in titanium. Sizes: the lead is wider and taller, every one is at least 88 px (44 pt on a phone).
func _style_button(b: Button, lead: bool) -> void:
	b.theme_type_variation = &"PrimaryButton" if lead else &""
	b.set_meta("base_w", float(b.get_meta("base_w0", 0.0)) * (PRIMARY_W_K if lead else SECONDARY_W_K))
	b.custom_minimum_size.y = maxf(MSTheme.button_h(), BUTTON_MIN_H_PX) * (PRIMARY_H_K if lead else SECONDARY_H_K)
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	var label_px: int = MSTheme.font_px(MSTheme.px(float(MSTheme.TYPE_HEADING - 2 if lead else MSTheme.TYPE_LABEL + 2)))
	b.add_theme_font_size_override("font_size", label_px)
	var kind: String = "next" if lead else str(b.get_meta("icon_kind", "next"))
	b.icon = ICON.texture(kind, roundi(float(label_px) * (1.0 if lead else 0.95)), Color.WHITE)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT if lead else HORIZONTAL_ALIGNMENT_LEFT
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if lead else HORIZONTAL_ALIGNMENT_LEFT  # the icon and its label stay together at the left edge (R3-UI-03)
	b.expand_icon = false
	var idle: Color = MSTheme.ACCENT_INK if lead else MSTheme.TITANIUM
	for state: String in ["normal", "disabled"]:
		b.add_theme_color_override("icon_%s_color" % state, idle)
	for state: String in ["hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_color_override("icon_%s_color" % state, MSTheme.ACCENT_INK if lead else MSTheme.PEARL)
	if lead:
		var room := StyleBoxEmpty.new()  # the board paints the plate; this only keeps the chevron off the slanted right edge
		room.content_margin_right = float(MSTheme.px(MSTheme.SP_XL))
		for state: String in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, room)
		for fs: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(fs, MSTheme.ACCENT_INK)  # dark label on the filled accent plate
	else:
		b.add_theme_color_override("font_color", MSTheme.TITANIUM)  # the quiet ones: titanium, so the one red action is the only thing that calls


## Full-screen reward sequence first (place, stars, cash with a burst, REP/XP); the board under it is the second view.
## The board's own entrance runs underneath, so it is settled when the sequence fades. Reduced motion "off" skips it.
func _play_intro(player_pos: int, rewards: Dictionary, total_cash: int) -> void:
	if intro != null and is_instance_valid(intro):
		intro.queue_free()
	intro = null
	_board.show()
	_margin.modulate.a = 1.0
	if MSTheme._still() or player_pos <= 0:  # no place, no reward sequence: a bust showed RACE COMPLETE and three empty stars
		return
	var tr_dot: bool = Settings.language == "tr" and player_pos > 0
	intro = ResultsIntro.new()
	intro.setup(player_pos, I18n.ordinal(player_pos) if player_pos > 0 and not tr_dot else "",
		_subtitle.text, _stars if _show_stars else -1, total_cash, int(rewards.get("rep", 0)), _xp_full, _over_race)
	if tr_dot:
		intro.place_label.text += "."
	add_child(intro)
	# Postpone painting the standings until the reveal. Alpha alone still builds all the glyph atlases.
	if _over_race:
		_board.hide()
	if _fade_tw != null and _fade_tw.is_valid():
		_fade_tw.kill()
	_board.modulate.a = 0.0
	_margin.modulate.a = 0.0
	if _toast != null:
		_toast.hide()
		if _toast_tw != null and _toast_tw.is_valid():
			_toast_tw.pause()
	intro.finished.connect(func() -> void:
		intro = null
		_board.show()
		if _toast != null:
			_toast.show()
			if _toast_tw != null and _toast_tw.is_valid():
				_toast_tw.play()
		var tw: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(_board, "modulate:a", 1.0, 0.35)
		tw.tween_property(_margin, "modulate:a", 1.0, 0.35)
		_cascade_rows()
		_start_enter()
		_primary.grab_focus())


## The columns slide in from their sides (expo ease-out); reduced motion "off" skips the slide.
func _start_enter() -> void:
	if _enter_tw != null and _enter_tw.is_valid():
		_enter_tw.kill()
	if MSTheme._still():
		_enter = 1.0
		return
	_enter = 0.0
	_enter_tw = create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_enter_tw.tween_method(_set_enter, 0.0, 1.0, ENTER_S)


func _set_enter(v: float) -> void:
	_enter = v
	_board.queue_redraw()


## The box that holds the toast and the goal line: bottom-left, above the footer bar, under the CASH / REP block.
func _goal_box() -> VBoxContainer:
	if _toast == null:
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", int(MSTheme.GRID_PX))
		add_child(box)
		var ins: Vector4 = MSTheme.safe_insets()
		var footer_h: float = maxf(_footer.get_combined_minimum_size().y, MSTheme.button_h())
		box.anchor_left = 0.0
		box.anchor_right = GOAL_BOX_W
		box.anchor_top = 1.0
		box.anchor_bottom = 1.0
		box.grow_vertical = Control.GROW_DIRECTION_BEGIN
		box.sort_children.connect(_board.queue_redraw)
		box.offset_left = ins.x + EDGE_PX
		box.offset_right = 0.0
		box.offset_bottom = -(ins.w + EDGE_Y_PX + footer_h + float(MSTheme.GRID_PX * 2))
		_toast = box
	return _toast as VBoxContainer


## rewards["goals"] (set by GameState.record_result) lists the goals this result completed. Their cash is claimed here
## (GameState.claim_goals also pays goals completed earlier by a purchase) and one toast names the goal or the count.
func _show_goal_toast(rewards: Dictionary) -> int:
	_goal_text = ""
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	if _toast != null:
		_toast.queue_free()
		_toast = null
		_toast_label = null
		_toast_panel = null
	var lines := PackedStringArray()
	if int(rewards.get("first_bonus", 0)) > 0:  # the guided first race: a one-time bonus (the car line stays in the garage)
		lines.append(I18n.t("onboard.bonus") % RaceHUD.money(int(rewards["first_bonus"])))
	var paid: int = 0
	var bonuses := PackedStringArray()
	for key: String in ["daily_bonus", "weekly_bonus"]:
		var amount := int(rewards.get(key, 0))
		if amount > 0:
			paid += amount  # Already credited by record_result, include in the displayed total.
			bonuses.append(I18n.t("results.daily_cash" if key == "daily_bonus" else "results.week_cash") % RaceHUD.money(amount))
	if not bonuses.is_empty():
		lines.append("   ·   ".join(bonuses))
	var fresh: Variant = rewards.get("goals", [])
	if fresh is Array and not (fresh as Array).is_empty():
		var claim: Dictionary = rewards["goal_claim"] if rewards.has("goal_claim") else GameState.claim_goals()
		paid += int(claim["cash"])
		var ids: Array = claim["ids"]
		var money: String = RaceHUD.money(int(claim["cash"]))
		if ids.size() == 1:
			lines.append(I18n.t("goals.toast") % [I18n.t(GOALS.name_key(str(ids[0]))), money])
		elif ids.size() > 1:
			lines.append(I18n.t("goals.toast_many") % [ids.size(), money])
	var ms: Dictionary = rewards.get("milestone_claim", {"ids": [], "cash": 0})
	if rewards.has("cash") and not rewards.has("milestone_claim"):
		ms = GameState.claim_milestones()
	paid += int(ms["cash"])
	var ms_ids: Array = ms["ids"]
	if ms_ids.size() == 1:
		lines.append(I18n.t("milestone.toast") % [I18n.t("milestone.%s" % str(ms_ids[0])), RaceHUD.money(int(ms["cash"]))])
	elif ms_ids.size() > 1:
		lines.append(I18n.t("milestone.toast_many") % [ms_ids.size(), RaceHUD.money(int(ms["cash"]))])
	if lines.is_empty():
		return paid
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", MSTheme.edged(Color(MSTheme.GRAPHITE_2.r, MSTheme.GRAPHITE_2.g, MSTheme.GRAPHITE_2.b, 0.96), MSTheme.GO))
	_toast_label = MSTheme.make_label("\n".join(lines), "bold", MSTheme.px(TOAST_PX), MSTheme.GO)
	_toast_label.max_lines_visible = 2
	panel.add_child(_toast_label)
	_goal_box().add_child(panel)
	_toast_panel = panel
	_toast_tw = create_tween()
	# Share the slot with the next goal so a stack of bonuses never hides the payout.
	for first: int in range(0, lines.size(), 2):
		_toast_tw.tween_callback(_toast_label.set_lines_skipped.bind(first))
		_toast_tw.tween_interval(TOAST_S if lines.size() <= 2 else 2.5)
	_toast_tw.tween_property(panel, "modulate:a", 0.0, 0.5)
	_toast_tw.tween_callback(panel.hide)
	return paid


## What the money is for, in one line under the payout: a car this result just made purchasable, else the
## nearest goal. rep_*/cash_* are the player's totals before and after the result. {} when no car is left to name.
## kind "new": the car is open now (the button opens the garage on it); "next": still short, rep or cash.
static func next_goal(rep_before: int, cash_before: int, rep_after: int, cash_after: int) -> Dictionary:
	var fresh: String = ""
	var near: String = ""
	for id: String in CarCatalog.garage_ids():
		if not CarCatalog.is_available(id) or GameState.has_car(id):
			continue
		var need: int = CarCatalog.rep_needed(id)
		var cost: int = CarCatalog.price(id)
		if rep_after >= need and cash_after >= cost and (rep_before < need or cash_before < cost):
			fresh = id
		# The garage sorts heritage cars separately. Prefer a reachable cash goal across both sections.
		if rep_after >= need and cash_after < cost:
			if near == "" or CarCatalog.rep_needed(near) > rep_after or cost < CarCatalog.price(near):
				near = id
		elif near == "" and rep_after < need:
			near = id
	if fresh != "":
		return {"kind": "new", "car": fresh, "text": I18n.t("results.goal_new") % [CarBrands.model_name(fresh), RaceHUD.money(CarCatalog.price(fresh))]}
	if near == "":
		return {}
	var need_n: int = CarCatalog.rep_needed(near)
	var cost_n: int = CarCatalog.price(near)
	var name_n: String = CarBrands.model_name(near)
	if rep_after < need_n:
		return {"kind": "next", "car": near, "text": I18n.t("results.goal_next_rep") % [name_n, RaceHUD.money(cost_n), need_n, need_n - rep_after]}
	return {"kind": "next", "car": near, "text": I18n.t("results.goal_next_cash") % [name_n, RaceHUD.money(cost_n), RaceHUD.money(cost_n - cash_after)]}


## Builds the goal line under the toast, with a GARAGE button that opens the garage on that car.
func _show_goal_line(rewards: Dictionary, total_cash: int) -> void:
	if not rewards.has("cash"):
		return
	var rep_after: int = GameState.get_rep()
	var cash_after: int = GameState.get_cash()
	var goal: Dictionary = next_goal(rep_after - int(rewards.get("rep", 0)), cash_after - total_cash - int(rewards.get("conquest_cash", 0)), rep_after, cash_after)
	if goal.is_empty():
		return
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", MSTheme.edged(Color(MSTheme.GRAPHITE_2.r, MSTheme.GRAPHITE_2.g, MSTheme.GRAPHITE_2.b, 0.96), MSTheme.GOLD if goal["kind"] == "new" else MSTheme.STEEL))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	panel.add_child(row)
	var label: Label = MSTheme.make_label(str(goal["text"]), "bold", MSTheme.px(TOAST_PX), MSTheme.GOLD if goal["kind"] == "new" else MSTheme.PEARL)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size.x = 0.0
	row.add_child(label)
	var car_id: String = str(goal["car"])
	var b := Button.new()
	b.text = "[%s]" % I18n.t("results.garage")
	b.theme_type_variation = &"GhostButton"
	b.custom_minimum_size.y = MSTheme.button_h()
	b.pressed.connect(func() -> void:
		UiSounds.click()
		Router.goto(GARAGE_SCENE, {"car": car_id}))
	row.add_child(b)
	_goal_box().add_child(panel)
	if _toast_panel != null:
		panel.hide()
		_toast_tw.tween_callback(panel.show)
	_goal_text = str(goal["text"])


## Text of the next-goal line, "" when none is showing.
func get_goal_text() -> String:
	return _goal_text


## Text of the goal toast, "" when none is showing.
func get_toast_text() -> String:
	return _toast_label.text if _toast_label != null else ""


static func _paint_of(r: Dictionary) -> Color:
	var p: Variant = r.get("paint")
	return p if p is Color else Color.from_string(str(p), MSTheme.MUTED)


func _record_text(rewards: Dictionary) -> String:
	if _mode != RaceConfig.MODE_RACE or bool(rewards.get("free", false)):
		return ""
	if not rewards.has("best_delta"):
		return I18n.t("results.new_best") if bool(rewards.get("new_best", false)) else ""
	var delta: float = float(rewards["best_delta"])
	if delta == 0.0:
		return I18n.t("results.record_tie")
	var margin: String = fmt_gap(absf(delta)).substr(1)
	if absf(delta) < 0.005:
		margin = "<" + I18n.decimal(0.01, 2) + " s"
	return (I18n.t("results.new_best") + "  -" if delta < 0.0 else I18n.t("results.record_gap") + "  +") + margin


## Gap to the winner in the race clock's precision (D1 2026-12-07 #13: "+3.200" read as three thousand two hundred
## in English): under a minute "+3.20 s", a minute or more "+1:02.40" like the time column.
static func fmt_gap(seconds: float, lang: String = "") -> String:
	var cs: int = int(roundf(maxf(seconds, 0.0) * 100.0))  # rounded: 65.48 is stored as 65.4799...
	if cs < 6000:
		return "+%s s" % I18n.decimal(float(cs) / 100.0, 2, lang)  # R4-UI-02: Turkish, Spanish and Catalan read the comma
	return "+%d:%02d%s" % [cs / 6000, (cs / 100) % 60, I18n.decimal(float(cs % 100) / 100.0, 2, lang).substr(1)]


## The player reads "You" here as on the race HUD, until the profile carries a name of its own: a newcomer who had been
## "You" for the whole race looked for a stranger called Nova Rike on the board.
static func shown_name(r: Dictionary) -> String:
	var n: String = str(r.get("name", ""))
	return I18n.t("hud.you") if bool(r.get("is_player", false)) and n == GameState.DEFAULT_DRIVER_NAME else n


func _result_row(r: Dictionary, leader_time: float) -> Array[HudText]:
	var is_player: bool = bool(r.get("is_player", false))
	var pos: int = int(r.get("position", 0))
	var total: float = float(r.get("total_time", 0.0))
	var best: float = float(r.get("best_lap", 0.0))
	var ink: Color = MSTheme.PEARL if is_player else MSTheme.tint(MSTheme.TITANIUM, 0.8)  # the standings are the secondary read: only the player's row is bright
	var out_lap: int = int(r.get("out_lap", 0))
	var gap_text: String = I18n.t("results.leader") if pos == 1 else fmt_gap(total - leader_time)
	var time_text: String = RaceHUD.fmt_time(total) if total > 0.0 else I18n.t("hud.no_time")
	if _mode == RaceConfig.MODE_ELIMINATION and pos != 1:
		gap_text = ""  # cars still in when the race ended share the session time: a gap would read +0.000
	if bool(r.get("dnf", false)):
		time_text = I18n.t("net.dnf")
		gap_text = ""
		pos = 0
	elif out_lap > 0:  # elimination: the lap the car went out at, no gap
		time_text = I18n.t("results.out") % out_lap
		gap_text = ""
	elif is_player and _mode == RaceConfig.MODE_DRIFT:
		gap_text = I18n.t("results.pts") % RaceHUD.group_int(int(r.get("score", 0.0)))
	var cells: Array[HudText] = []
	var specs: Array = [
		["digits", str(pos) if pos > 0 else "–", MSTheme.GOLD if pos == 1 and not is_player else ink],
		["bold", shown_name(r), ink],
		["digits", time_text, ink],
		["digits", gap_text, MSTheme.TITANIUM if is_player else MSTheme.MUTED],
		["digits", RaceHUD.fmt_time(best) if best > 0.0 else I18n.t("hud.no_time"), ink]]
	for s: Array in specs:
		var t: HudText = _text(s[0], ROW_PX, s[2])
		t.set_text(s[1])
		cells.append(t)
	(cells[4] as HudText).visible = false  # the best lap is one line under the standings, the player's own
	return cells


## Counts the rewards up from zero over COUNT_UP_S seconds (expo ease-out), then pops the cash figure on landing.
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
	_count_tw.tween_method(_set_cash, 0.0, float(cash), COUNT_UP_S).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_count_tw.tween_method(_set_rep, 0.0, float(rep), COUNT_UP_S).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if not MSTheme._still():
		_count_tw.chain().tween_property(_cash_val, "scale", 1.0, 0.22).from(CASH_POP).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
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


## Entrance: the rows fill in one after another, expo ease-out, like a timing board.
func _cascade_rows() -> void:
	if _row_tw != null and _row_tw.is_valid():
		_row_tw.kill()
	if _row_texts.is_empty():
		return  # a busted run has no rows: a tween with no tweeners is an engine error
	_row_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for ri: int in _row_texts.size():
		for t: HudText in _row_texts[ri]:
			t.modulate.a = 0.0
		_row_tw.tween_method(_set_row_alpha.bind(ri), 0.0, 1.0, 0.25).set_delay(0.12 + MSTheme.MOTION_STAGGER_S * float(ri))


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


## The primary button's plate: the same slanted bar as every PrimaryButton (MSTheme skew 0.16), not a notched rectangle.
static func _slant_pts(r: Rect2) -> PackedVector2Array:
	var s: float = r.size.y * 0.16
	return PackedVector2Array([Vector2(r.position.x + s, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x - s, r.end.y), Vector2(r.position.x, r.end.y)])


static func _outline_chamfer(c: CanvasItem, r: Rect2, col: Color, width: float) -> void:
	var p: PackedVector2Array = _chamfer_pts(r.grow(-width * 0.5))
	var loop: PackedVector2Array = p.duplicate()
	loop.append(p[0])
	c.draw_polyline(loop, col, width, true)


## Dark behind the type over the race world: held from the top down to the end of the figures, gone a little below them, and
## a second one rising from the bottom edge under the buttons. The middle of the frame, where the winner's car stands, stays
## lit (an even dim plus full-height side scrims buried it).
static func _race_shade(c: CanvasItem, size: Vector2, text_end: float) -> void:
	var dark: Color = MSTheme.tint(MSTheme.BG, SHADE_A)
	var clear: Color = MSTheme.tint(MSTheme.BG, 0.0)
	var held: float = clampf(text_end, 0.0, size.y * 0.62)
	var gone: float = held + size.y * 0.1
	var low: float = size.y * 0.78
	c.draw_rect(Rect2(0.0, 0.0, size.x, held), dark)
	c.draw_polygon(PackedVector2Array([Vector2(0.0, held), Vector2(size.x, held), Vector2(size.x, gone), Vector2(0.0, gone)]), PackedColorArray([dark, dark, clear, clear]))
	c.draw_polygon(PackedVector2Array([Vector2(0.0, low), Vector2(size.x, low), size, Vector2(0.0, size.y)]), PackedColorArray([clear, clear, dark, dark]))


## Shrinks a one-line text so it is at most max_w wide (never below the phone font floor).
static func _fit_width(t: HudText, base_px: int, max_w: float) -> void:
	var at_base: float = t.width() * float(base_px) / float(maxi(t.size_px, 1))
	var target: int = base_px
	if at_base > max_w and max_w > 0.0:
		target = maxi(MSTheme.font_px(12), roundi(float(base_px) * max_w / at_base))
	_set_px(t, target)


func _paint_buttons(c: Control) -> void:
	if _primary != null and _primary.visible:
		var pr: Rect2 = _local_rect(_primary)
		c.draw_colored_polygon(_slant_pts(pr.grow(6.0)), MSTheme.tint(MSTheme.ACCENT, 0.16))  # a soft halo: the one button that calls
	for b: Button in _buttons:
		if b.visible:
			var fill: Color = _button_fill(b)
			if fill.a > 0.0:
				if b == _primary:
					c.draw_colored_polygon(_slant_pts(_local_rect(b)), fill)
				else:
					_fill_chamfer(c, _local_rect(b), fill)
	for b: Button in _buttons:
		if b.visible and b.has_focus():
			if b != _primary:  # the lead plate is lime and always focused: a ring on it read as a doubled, notched outline (R4-UI-07)
				_outline_chamfer(c, _local_rect(b), MSTheme.ACCENT, FOCUS_COL_PX)


func _paint_drive(c: Control) -> void:
	var sep: float = float(MSTheme.GRID_PX * 2)
	_title.pos = _local_rect(_title_slot).position
	_subtitle.pos = _local_rect(_sub_slot).position
	_car_name.pos = _local_rect(_reward_slot).position
	_best_val.pos = _car_name.pos + Vector2(0.0, _car_name.height() + sep * 0.5)
	var end_y: float = _best_val.pos.y + _best_val.height() + sep
	var w: float = maxf(maxf(_title.width(), _subtitle.width()), maxf(_car_name.width(), _best_val.width()))
	_race_shade(c, c.size, end_y)
	c.draw_rect(Rect2(0.0, 0.0, _title.pos.x + w + sep * 2.0, end_y), MSTheme.tint(MSTheme.BG, RACE_PLATE_A))
	var foot: Rect2 = _local_rect(_retry_btn)
	if _replay_btn.visible:
		foot = foot.merge(_local_rect(_replay_btn))
	c.draw_rect(foot.grow(sep), MSTheme.tint(MSTheme.BG, RACE_PLATE_A))
	_paint_buttons(c)
	HudText.paint(c, [_title, _subtitle, _car_name, _best_val])


func _paint_board(c: Control) -> void:
	var sep: float = float(MSTheme.GRID_PX * 2)
	var table: Rect2 = _local_rect(_table_slot)
	var hero: Rect2 = _local_rect(_reward_slot)
	if _toast != null and _toast.get_child_count() > 0 and not _over_race:
		# Standalone results fill the body. Reserve the card before sizing the place and payout.
		var card: Control = _toast.get_child(-1) as Control
		var available: float = _local_rect(card).position.y - hero.position.y - sep
		if available > 0.0:
			hero.size.y = minf(hero.size.y, available)
	hero.position.x -= (1.0 - _enter) * SLIDE_PX
	table.position.x += (1.0 - _enter) * SLIDE_PX
	var title_at: Vector2 = _local_rect(_title_slot).position
	var sub_at: Vector2 = _local_rect(_sub_slot).position

	_title.pos = title_at
	_subtitle.pos = sub_at
	_fit_width(_subtitle, _sub_base_px, table.end.x - sub_at.x)

	# --- Standings: header, one row per result, the player's best lap under them. No plate: hairlines and one red edge.
	var cells_x: float = table.position.x + ROW_INSET_PX
	var cells_r: float = table.end.x - ROW_INSET_PX * 0.5
	var pos_w: float = maxf(COL_POS_W, _head_texts[0].width())
	var time_w: float = _head_texts[2].width()
	var gap_w: float = _head_texts[3].width()
	for cells: Array in _row_texts:
		time_w = maxf(time_w, (cells[2] as HudText).width())
		gap_w = maxf(gap_w, (cells[3] as HudText).width())
	var gap_x: float = cells_r - gap_w
	var time_x: float = gap_x - sep - time_w
	var chip_room: float = CHIP_W + 14.0
	var name_x: float = cells_x + pos_w + sep + chip_room
	var name_w: float = time_x - sep - name_x
	var y: float = table.position.y
	var head_h: float = _head_texts[0].height() + ROW_PAD_Y * 2.0
	var head_cols: Array[float] = [cells_x, name_x, time_x, gap_x]
	var head_ws: Array[float] = [pos_w, name_w, time_w, gap_w]
	for i: int in 4:
		var t: HudText = _head_texts[i]
		t.pos = Vector2(_aligned_x(head_cols[i], head_ws[i], t.width(), i >= 2), y + (head_h - t.height()) * 0.5)
	y += head_h
	var rules: Array[Rect2] = [Rect2(table.position.x, y - HAIR_PX, table.size.x, HAIR_PX)]
	var chips: Array[Rect2] = []
	var highlight: Rect2 = Rect2()
	var has_highlight: bool = false
	var best_h: float = (_best_val.height() + sep * 1.5) if _player_best != "" else 0.0
	var row_slot: float = (table.end.y - best_h - y) / maxf(float(_row_texts.size()), 1.0)
	for ri: int in _row_texts.size():
		var cells: Array = _row_texts[ri]
		var row_h: float = clampf(row_slot, maxf(_row_min_h(), (cells[0] as HudText).height() + ROW_PAD_Y * 2.0), ROW_MAX_H)
		var name_t: HudText = cells[1]
		_fit_name(name_t, _row_names[ri], name_w)
		var xs: Array[float] = [cells_x, name_x, time_x, gap_x]
		var ws: Array[float] = [pos_w, name_w, time_w, gap_w]
		for i: int in 4:
			var t: HudText = cells[i]
			t.pos = Vector2(_aligned_x(xs[i], ws[i], t.width(), i >= 2), y + (row_h - t.height()) * 0.5)
		chips.append(Rect2(name_x - chip_room, y + row_h * 0.22, CHIP_W, row_h * 0.56))
		if _row_player[ri]:
			highlight = Rect2(table.position.x, y, table.size.x, row_h)
			has_highlight = true
		else:
			rules.append(Rect2(table.position.x, y + row_h - HAIR_PX, table.size.x, HAIR_PX))
		y += row_h
	var rows_end: float = y + best_h
	_head_texts[4].visible = _player_best != ""
	_best_val.visible = _player_best != ""
	if _player_best != "":
		var by: float = y + sep * 0.75
		_head_texts[4].pos = Vector2(cells_x, by + (_best_val.height() - _head_texts[4].height()) * 0.5)
		_best_val.pos = Vector2(cells_r - _best_val.width(), by)

	# --- Hero column: place, stars, then CASH / REP / XP bottom-anchored between hairlines. Over the race world the stars
	# ride beside the place and everything is smaller (the block ends high, the 3D car shows below).
	var rx: float = hero.position.x
	var r_right: float = hero.end.x
	var col_w: float = hero.size.x
	var ry: float = hero.position.y
	if not _over_race:
		var key := Vector3(col_w, hero.size.y, float(_hero_pos.text.length()) + float(_best_tag.text.length()) * 0.01 + float(_xp_tag.text.length()) * 0.0001 + float(_wallet_tag.text.length()) * 0.00001 + float(_income_tag.text.length()) * 0.000001)
		if key != _hero_fit_key:
			_hero_fit_key = key
			_set_px(_hero_pos, _hero_base_px)
			_set_px(_hero_suffix, roundi(float(HERO_SUFFIX_PX) * minf(MSTheme.k(), PANEL_TEXT_MAX_K)))
			_compact_results = false
			var need: Dictionary = _stack(col_w)
			if float(need["needed"]) - hero.size.y > _hero_pos.height() * 0.38:
				_compact_results = true
				_set_px(_hero_pos, roundi(float(_hero_base_px) * HERO_RACE_K))
				_set_px(_hero_suffix, roundi(float(_hero_suffix.size_px) * 0.7))
				need = _stack(col_w)
			if not _compact_results and float(need["needed"]) > hero.size.y and hero.size.y > 0.0:
				var hh: float = _hero_pos.height()
				var k: float = clampf((hh - (float(need["needed"]) - hero.size.y)) / hh, 0.55, 1.0)
				_set_px(_hero_pos, roundi(float(_hero_base_px) * k))
				_set_px(_hero_suffix, roundi(float(_hero_suffix.size_px) * k))
	var st: Dictionary = _stack(col_w)
	var star_r: float = st["star_r"]
	var star_step: float = st["star_step"]
	var stars_w: float = st["stars_w"]
	var hero_w: float = st["hero_w"]
	var beside: bool = st["beside"]
	_hero_pos.pos = Vector2(rx, ry)
	_hero_suffix.pos = Vector2(rx + _hero_pos.width() + float(MSTheme.GRID_PX), ry + (_hero_pos.height() - _hero_suffix.height()) * 0.28)
	var star_left: float = rx
	var star_y: float = 0.0
	if beside:  # stars ride the place's row, centred on its glyphs; NEW BEST hangs under them
		star_left = rx + hero_w + sep * 2.0
		star_y = ry + _hero_pos.height() * 0.46
		_best_tag.pos = Vector2(star_left, star_y + star_r + sep * 0.5)
	else:  # under the place, in its descent space; NEW BEST follows the stars on the same row, clear of the digits
		var row_h: float = st["badge_h"]
		star_y = ry + _hero_pos.height() * HERO_BADGE_K + row_h * 0.5
		var tag_x: float = rx + hero_w + sep
		if _show_stars:
			tag_x = maxf(tag_x, rx + stars_w + sep)
		_best_tag.pos = Vector2(tag_x, star_y - _best_tag.height() * 0.5)
	_fit_width(_best_tag, MSTheme.font_px(roundi(REWARD_LABEL_PX * minf(MSTheme.k(), PANEL_TEXT_MAX_K))), r_right - _best_tag.pos.x)
	# CASH and REP side by side at display size (REP's column starts after the final cash figure, so the count-up does
	# not shift it), the XP line under them. A pair wider than the column shrinks both figures to fit. On a narrow
	# column (seen on the 2868x1320 store frame) LEVEL UP moves to the subtitle under the title.
	var fit: float = st["fit"]
	if _xp_full != _xp_short and not _lvl_moved and rx + _xp_tag.width() > r_right:
		_lvl_moved = true
		_xp_tag.set_text(_xp_short)
		_subtitle.set_text("%s  ·  %s" % [_subtitle.text, I18n.t("results.level_up")])
		st = _stack(col_w)
	var rewards_top: float = hero.end.y - float(st["rewards_h"])
	var rep_x: float = rx + maxf((r_right - rx) * 0.5, maxf(_cash_final_w * fit, _cash_caption.width()) + sep * 4.0)
	rep_x = minf(rep_x, r_right - maxf(_rep_final_w * fit, _rep_caption.width()))  # the half-column start never pushes REP out
	_cash_caption.pos = Vector2(rx, rewards_top)
	_rep_caption.pos = Vector2(rep_x, rewards_top)
	var val_y: float = rewards_top + _cash_caption.height() + sep * 0.5
	_cash_val.pos = Vector2(rx, val_y)
	_cash_val.pivot = _cash_val.pos + Vector2(_cash_val.width(), _cash_val.height()) * 0.5
	_rep_val.pos = Vector2(rep_x, val_y)
	_xp_tag.pos = Vector2(rx, val_y + _cash_val.height() + sep * 0.5)
	_income_tag.pos = Vector2(rx, _xp_tag.pos.y + ((_xp_tag.height() + sep * 0.25) if _xp_tag.text != "" else 0.0))
	_wallet_tag.pos = Vector2(rx, _income_tag.pos.y + ((_income_tag.height() + sep * 0.25) if _income_tag.text != "" else 0.0))
	var tags_end: float = (_wallet_tag.pos.y + _wallet_tag.height()) if _wallet_tag.text != "" else (_xp_tag.pos.y + _xp_tag.height())
	if not _online:
		rules.append(Rect2(rx, rewards_top - sep, col_w, HAIR_PX))
	var rep_rule := Rect2(rep_x - sep * 2.0, rewards_top, HAIR_PX, _cash_caption.height() + sep * 0.5 + _cash_val.height())

	# --- The player's car on a light pool at the floor, between the place and the standings (non-race only).
	var accent: Color = MSTheme.GOLD if _hero_place == 1 else MSTheme.ACCENT
	var car_rect: Rect2 = Rect2()
	var floor_y: float = 0.0
	if _car_tex != null and not _compact_results:
		var name_h: float = _car_name.height()
		floor_y = rewards_top - sep - name_h - sep * 1.5
		var left_free: float = (rx + maxf(hero_w, stars_w if _show_stars else 0.0) + sep * 2.0)
		if not _best_tag.text.is_empty():
			left_free = maxf(left_free, _best_tag.pos.x + _best_tag.width() + sep)
		var w_cap: float = (r_right - left_free) / (CAR_BODY_R - 0.02 - CAR_BODY_L)  # the body's left edge stays right of the place and stars
		var img_h: float = minf((floor_y - ry) / (CAR_FLOOR_UV - CAR_BODY_TOP), w_cap * 0.5)
		img_h = minf(img_h, col_w * 0.9 * 0.5)
		if img_h > 120.0:
			var img_w: float = img_h * 2.0
			var car_dx: float = -(1.0 - _enter) * SLIDE_PX * 1.6
			# the body's right edge sits a little inside the column's right edge, the image bleeds past it (transparent margin)
			var img_x: float = r_right - img_w * (CAR_BODY_R - 0.02) + car_dx
			car_rect = Rect2(img_x, floor_y - img_h * CAR_FLOOR_UV, img_w, img_h)
			_car_name.pos = Vector2(img_x + img_w * CAR_BODY_L, floor_y + sep)
	if car_rect.size.x <= 0.0:
		_car_name.pos = Vector2(-10000.0, -10000.0)  # no room (or no thumbnail): the name goes with the car

	# The next event sits left of the lead button, between it and the quiet buttons, centred on the lead's height: the fullest
	# layout that fits the room (one line, name over detail, name over cash, name), nothing when even the name does not fit.
	var next_plate := Rect2()
	var next_shown: bool = false
	if not _next_variants.is_empty() and _primary == _next_btn and _next_btn.visible:
		var pr: Rect2 = _local_rect(_next_btn)
		var quiet_end: float = 0.0
		for qb: Button in _buttons:
			if qb.visible and qb != _primary:
				quiet_end = maxf(quiet_end, _local_rect(qb).end.x)
		var room: float = pr.position.x - sep * 1.5 - quiet_end - sep * 2.0
		var key: String = "%d|%s|%d" % [roundi(room), Settings.language, _next_variants.size()]
		if key != _next_key:
			_next_key = key
			_next_pick = []
			for v: Array in _next_variants:
				_next_info.set_text(str(v[0]))
				_next_info2.set_text(str(v[1]) if v.size() > 1 else "")
				if maxf(_next_info.width(), _next_info2.width()) <= room:
					_next_pick = v
					break
			_next_info.set_text(str(_next_pick[0]) if not _next_pick.is_empty() else "")
			_next_info2.set_text(str(_next_pick[1]) if _next_pick.size() > 1 else "")
		if not _next_pick.is_empty():
			var two: bool = _next_info2.text != ""
			var box_w: float = maxf(_next_info.width(), _next_info2.width())
			var box_h: float = _next_info.height() + ((_next_info2.height() + sep * 0.25) if two else 0.0)
			var bx: float = pr.position.x - sep * 1.5 - box_w
			var by: float = pr.position.y + (pr.size.y - box_h) * 0.5
			_next_info.pos = Vector2(bx + box_w - _next_info.width(), by)  # right-aligned, against the lead button
			_next_info2.pos = Vector2(bx + box_w - _next_info2.width(), by + _next_info.height() + sep * 0.25)
			next_plate = Rect2(Vector2(bx, by), Vector2(box_w, box_h)).grow(sep * 0.5)
			next_shown = true
	if not next_shown:
		_next_info.pos = Vector2(-10000.0, -10000.0)
		_next_info2.pos = Vector2(-10000.0, -10000.0)
	# Pass 1: rects, textures.
	if _over_race:
		_race_shade(c, c.size, maxf(rows_end, tags_end))
		# a white ferry sailing behind the standings wiped the header row out (film of 2026-12-14)
		# V4-UI-02: solid dark plates under the type (title and rewards, the standings, the footer buttons), so nothing reads against the street
		var plate: Color = MSTheme.tint(MSTheme.BG, RACE_PLATE_A)
		c.draw_rect(Rect2(table.position, Vector2(table.size.x, rows_end - table.position.y)).grow(MSTheme.GRID_PX), plate)
		c.draw_rect(Rect2(0.0, 0.0, hero.end.x + sep * 2.0, maxf(rows_end, tags_end) + sep), plate)
		var foot_box := Rect2()
		for fb: Button in _buttons:
			if fb.visible and fb != _primary:
				foot_box = _local_rect(fb) if foot_box.size == Vector2.ZERO else foot_box.merge(_local_rect(fb))
		if foot_box.size != Vector2.ZERO:
			c.draw_rect(Rect2(0.0, foot_box.position.y - sep, foot_box.end.x + sep * 2.0, foot_box.size.y + sep * 2.0), plate)
		if next_plate.size != Vector2.ZERO:
			c.draw_rect(next_plate, plate)
	else:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), MSTheme.tint(MSTheme.BG, DIM_A))
	if car_rect.size.x > 0.0:
		var body_l: float = car_rect.position.x + car_rect.size.x * CAR_BODY_L
		var body_w: float = car_rect.size.x * (CAR_BODY_R - CAR_BODY_L)
		var pool := Rect2(body_l - body_w * 0.25, floor_y - car_rect.size.y * 0.16, body_w * 1.5, car_rect.size.y * 0.34)
		c.draw_texture_rect(_glow_tex, pool, false, MSTheme.tint(accent, 0.34))
		c.draw_texture_rect(_streak_tex, Rect2(body_l - body_w * 0.35, floor_y - 1.0, body_w * 1.7, 4.0), false, MSTheme.tint(accent, 0.9))
		c.draw_texture_rect(_car_tex, car_rect, false)
		var refl_h: float = car_rect.size.y * REFLECT_K
		var x0: float = car_rect.position.x
		var x1: float = car_rect.end.x
		c.draw_polygon(
			PackedVector2Array([Vector2(x0, floor_y), Vector2(x1, floor_y), Vector2(x1, floor_y + refl_h), Vector2(x0, floor_y + refl_h)]),
			PackedColorArray([Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]),
			PackedVector2Array([Vector2(0.0, CAR_FLOOR_UV), Vector2(1.0, CAR_FLOOR_UV), Vector2(1.0, CAR_FLOOR_UV - REFLECT_K), Vector2(0.0, CAR_FLOOR_UV - REFLECT_K)]),
			_car_tex)
	for rule: Rect2 in rules:
		c.draw_rect(rule, MSTheme.tint(MSTheme.TITANIUM, 0.16))
	if not _online:
		c.draw_rect(rep_rule, MSTheme.tint(MSTheme.TITANIUM, 0.16))
	if has_highlight:
		c.draw_rect(highlight, MSTheme.tint(MSTheme.PEARL, 0.06))
		c.draw_rect(Rect2(highlight.position, Vector2(ROW_EDGE_PX, highlight.size.y)), MSTheme.ACCENT)
	for ci: int in chips.size():
		c.draw_rect(chips[ci], _row_paint[ci])  # paint chip: a plain swatch
	if _victory:  # the win reads before the subtitle: a gold rule under the title
		c.draw_rect(Rect2(title_at + Vector2(0.0, _title.height() + 2.0), Vector2(_title.width(), 3.0)), MSTheme.GOLD)
	# Finish-line checker right after the title: the flag this race ran to, read with the title. Skipped if the title is long.
	var checker: Rect2 = checker_rect(title_at, _title.width(), _title.height())
	if checker.end.x < table.end.x:
		for sq: Rect2 in checker_rects(checker, CHECKER_CELL):
			c.draw_rect(sq, MSTheme.tint(MSTheme.PEARL, 0.66))
	if _show_stars:
		for i: int in GameState.MAX_STARS:
			var cx: float = star_left + star_r + float(i) * star_step
			if i < _stars:
				var sc: float = pop_scale(_star_pop[i])
				if sc > 0.05:  # a star a few px across fails to triangulate
					c.draw_colored_polygon(EventSelect.star_points(Vector2(cx, star_y), star_r * sc), MSTheme.GOLD)
			else:
				c.draw_colored_polygon(EventSelect.star_points(Vector2(cx, star_y), star_r), EventSelect.STAR_OFF)
	_paint_buttons(c)
	# Pass 2: lines.
	if _show_stars:
		for i: int in mini(_stars, GameState.MAX_STARS):
			var t: float = _star_pop[i]
			if t > 0.0 and t < 1.0:
				var cx2: float = star_left + star_r + float(i) * star_step
				c.draw_arc(Vector2(cx2, star_y), star_r * (1.0 + t * BURST_GROW), 0.0, TAU, 40, MSTheme.tint(MSTheme.GOLD, 1.0 - t), 3.0, true)
	# Pass 3: text, one draw per pixel size.
	HudText.paint(c, _all_texts)


## A driver name that is wider than its column is cut with an ellipsis (the full name stays in _row_names).
static func _fit_name(t: HudText, full: String, max_w: float) -> void:
	t.set_text(full)
	if t.width() <= max_w or max_w <= 0.0:
		return
	var s: String = full
	while s.length() > 2 and t.width() > max_w:
		s = s.substr(0, s.length() - 1)
		t.set_text(s.strip_edges() + "…")


static func _aligned_x(x: float, w: float, text_w: float, right: bool) -> float:
	return x + (w - text_w if right else 0.0)


func _button_fill(b: Button) -> Color:
	if b == _primary and not b.disabled:
		var hot: bool = b.get_draw_mode() in [BaseButton.DRAW_HOVER, BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]
		return MSTheme.ACCENT_HOVER if hot else MSTheme.ACCENT
	match b.get_draw_mode():
		BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED:
			return MSTheme.tint(MSTheme.PEARL, 0.14)
		BaseButton.DRAW_HOVER:
			return MSTheme.tint(MSTheme.PEARL, 0.07)
		BaseButton.DRAW_DISABLED:
			return MSTheme.DISABLED_BG
	return MSTheme.tint(MSTheme.PEARL, 0.0)  # quiet: no plate until hovered
