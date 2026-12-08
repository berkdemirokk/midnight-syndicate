class_name DistrictMap
extends Control
## City map: the career's districts as territories (DistrictCatalog). Left: the map with one node per district,
## coloured by its real state (owned, boss open, contested, locked), and the career milestones under it. Right: the
## selected district: crew, leader and the leader's car, reputation needed, qualification races passed, the boss race
## and the conquest reward. RACES opens the career screen on the district's next event. Top right: player level and XP.
## Every number comes from GameState; nothing here is decorative data.
## Keyboard and controller: left/right pick a district, accept on a node jumps to RACES, cancel goes back.
## Router params: {"back": scene path} = where BACK returns to (default: the main menu).

const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const EVENT_SELECT_SCENE: String = "res://ui/menus/event_select.tscn"
const SCENE: String = "res://ui/menus/district_map.tscn"
const EDGE_PX: float = 96.0
const EDGE_Y_PX: float = 56.0
const TITLE_PX: int = 56
const SUB_PX: int = 16
const LEVEL_PX: int = 40
const DETAIL_TITLE_PX: int = 40
const CAPTION_PX: int = 16
const VAL_PX: int = 22
const NOTE_PX: int = 16
const MILESTONE_PX: int = 15
const MILESTONE_VAL_PX: int = 20
const DETAIL_W: float = 600.0
const LEVEL_W: float = 340.0
const NODE_R: float = 34.0
const MILESTONE_COLS: int = 4
## Node centres as fractions of the map panel: the bay in the south-west, up the strait to the towers, then the crown.
const NODE_AT: Array[Vector2] = [Vector2(0.16, 0.78), Vector2(0.42, 0.46), Vector2(0.66, 0.24), Vector2(0.84, 0.64), Vector2(0.22, 0.15), Vector2(0.09, 0.15), Vector2(0.14, 0.46), Vector2(0.30, 0.46), Vector2(0.36, 0.15)]  ## a schematic in three rows on the west shore (D1 2026-12-07: the true-to-place layout stacked 7, 8, 2 and 9 under each other on a phone): north row Yildirim (6), Galata (5), Nisantasi (9); middle row Dolapdere (7), Taksim (8), the Bosphorus shore (2); City 01 (1) south; Maslak (3) and the crown (4) across the water
## The strait, as fractions of the map panel: a band from the top edge to the bottom right corner.
const WATER: Array[Vector2] = [Vector2(0.36, 0.0), Vector2(0.52, 0.0), Vector2(0.58, 0.34), Vector2(0.80, 0.50), Vector2(1.0, 0.58), Vector2(1.0, 0.92), Vector2(0.72, 0.74), Vector2(0.46, 0.60)]
const LABEL_ABOVE: int = 3  ## Maslak: the route to node 4 leaves below it, so its name sits above the ring
const LABEL_RIGHT: int = 2  ## district whose name sits right of its ring (the route from City 01 ran through it below)
const WATER_COL: Color = Color(0.106, 0.165, 0.243, 0.9)
const STATUS_COL: Dictionary = {
	DistrictCatalog.STATUS_OWNED: MSTheme.GOLD,
	DistrictCatalog.STATUS_DEFEND: MSTheme.RED,  ## owned (gold fill) with the red ring of an open fight
	DistrictCatalog.STATUS_CHALLENGE: MSTheme.RED,
	DistrictCatalog.STATUS_CONTESTED: MSTheme.PEARL,
	DistrictCatalog.STATUS_LOCKED: MSTheme.STEEL,
}


## The drawn map: water, the route between the districts, one ring per district. The node buttons sit on top.
class MapPanel:
	extends Control
	var screen: DistrictMap

	func _init() -> void:
		clip_contents = true  # the backdrop's streets run past the panel edge

	func _draw() -> void:
		CityBackdrop.paint(self, size, MSTheme.font("regular"))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 4.0)), MSTheme.tint(MSTheme.RED, 0.85))
		var n: int = DistrictCatalog.count()
		var r: float = MSTheme.px(DistrictMap.NODE_R)
		for d: int in range(2, n + 1):  # the route into each district: gold where the player holds the district it leaves
			var held: bool = GameState.owns_district(DistrictCatalog.route_from(d))
			draw_line(DistrictMap.NODE_AT[DistrictCatalog.route_from(d) - 1] * size, DistrictMap.NODE_AT[d - 1] * size, MSTheme.GOLD if held else MSTheme.BORDER, 3.0 if held else 2.0, true)
		var num_font: Font = MSTheme.font("display")
		var name_font: Font = MSTheme.font("bold")
		for d: int in range(1, n + 1):
			var c: Vector2 = DistrictMap.NODE_AT[d - 1] * size
			var st: String = DistrictCatalog.status(d)
			var col: Color = DistrictMap.STATUS_COL[st]
			draw_circle(c, r + float(MSTheme.px(20)), MSTheme.tint(col, 0.09))
			draw_circle(c, r, MSTheme.GRAPHITE)
			var mine: bool = GameState.owns_district(d)
			if mine:
				draw_circle(c, r - 5.0, MSTheme.tint(MSTheme.GOLD, 0.9))
			draw_arc(c, r, 0.0, TAU, 48, col, 3.0, true)
			if d == screen.get_selected():
				draw_arc(c, r + 8.0, 0.0, TAU, 48, MSTheme.RED, 3.0, true)
			var num_px: int = MSTheme.px(30)
			var num_w: float = num_font.get_string_size(str(d), HORIZONTAL_ALIGNMENT_LEFT, -1, num_px).x
			draw_string(num_font, c + Vector2(-num_w * 0.5, float(num_px) * 0.36), str(d), HORIZONTAL_ALIGNMENT_LEFT, -1, num_px, MSTheme.GRAPHITE if mine else col)
			var box: Rect2 = DistrictMap.label_rect(d, size)
			var at: Vector2 = Vector2(box.position.x, box.end.y - box.size.y * 0.22)  # baseline near the box bottom
			draw_string(name_font, at, I18n.t(DistrictCatalog.name_key(d)), HORIZONTAL_ALIGNMENT_LEFT, -1, DistrictMap.name_px(), MSTheme.PEARL if st != DistrictCatalog.STATUS_LOCKED else MSTheme.STEEL)
		draw_rect(Rect2(Vector2.ZERO, size), MSTheme.BORDER, false, 1.0)


var nav: Callable = Router.goto  ## scene change; tests swap in a recorder so the runner scene stays

var _sel: int = 1
var _back_scene: String = MENU_SCENE
var _title: Label
var _sub: Label
var _level: Label
var _xp_bar: ProgressBar
var _xp_text: Label
var _map: MapPanel
var _nodes: Array[Button] = []
var _milestones: GridContainer
var _d_name: Label
var _d_status: Label
var _d_body: VBoxContainer
var _go_btn: Button
var _back_btn: Button


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new(0.0, 0.7))
	_back_scene = str(Router.take_params().get("back", MENU_SCENE))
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
	col.add_child(_header())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 4))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	body.add_child(_map_column())
	body.add_child(_detail_panel())
	_sel = default_district()
	GameState.claim_milestones()  # milestones reached outside a race (a fifth car bought) are paid when the map opens
	Settings.changed.connect(_on_settings_changed)
	GameState.profile_changed.connect(refresh)
	refresh()
	_nodes[_sel - 1].grab_focus()


# --- public --------------------------------------------------------------------------------------------

func get_selected() -> int:
	return _sel


func select(district: int) -> void:
	if district < 1 or district > DistrictCatalog.count() or district == _sel:
		return
	_sel = district
	refresh()


## The district the player is working on: one under attack first, then the first one not owned yet, the last one
## when the city is theirs.
static func default_district() -> int:
	for d: int in range(1, DistrictCatalog.count() + 1):
		if DistrictCatalog.under_attack(d):
			return d
	for d: int in range(1, DistrictCatalog.count() + 1):
		if not GameState.owns_district(d):
			return d
	return DistrictCatalog.count()


func get_status_text() -> String:
	return _d_status.text


func is_go_enabled() -> bool:
	return not _go_btn.disabled


func get_detail_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for l: Node in _d_body.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return out


## Opens the career screen on the selected district's next event. Nothing happens for a locked district.
func go_to_races() -> void:
	if _go_btn.disabled:
		return
	nav.call(EVENT_SELECT_SCENE, {"event": DistrictCatalog.next_event(_sel)})


# --- build ---------------------------------------------------------------------------------------------

func _label(text: String, kind: String, px: float, col: Color) -> Label:
	return MSTheme.make_label(text, kind, MSTheme.font_px(MSTheme.px(px)), col)


func _header() -> Control:
	var row := HBoxContainer.new()
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", int(MSTheme.GRID_PX))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = _label("", "display", TITLE_PX, MSTheme.TEXT)
	left.add_child(_title)
	_sub = _label("", "tracked", SUB_PX, MSTheme.MUTED)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long line wraps instead of widening the screen past the viewport
	_sub.custom_minimum_size.x = 0.0
	left.add_child(_sub)
	row.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lv.custom_minimum_size = Vector2(LEVEL_W, 0.0)  # not phone-boosted: the level block must not take a third of a 1334x750 screen
	lv.size_flags_vertical = Control.SIZE_SHRINK_END
	_level = _label("", "display", LEVEL_PX, MSTheme.PEARL)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lv.add_child(_level)
	_xp_bar = _bar()
	lv.add_child(_xp_bar)
	_xp_text = _label("", "digits", 15, MSTheme.TITANIUM)
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lv.add_child(_xp_text)
	row.add_child(lv)
	return row


func _bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, 6.0)
	bar.max_value = 1.0
	bar.step = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


func _map_column() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map = MapPanel.new()
	_map.screen = self
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.clip_contents = true
	_map.resized.connect(_place_nodes)
	v.add_child(_map)
	var none := StyleBoxEmpty.new()
	for d: int in range(1, DistrictCatalog.count() + 1):
		var b := Button.new()
		b.name = "District%d" % d
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(state, none)
		b.pressed.connect(_on_node_pressed.bind(d))
		b.focus_entered.connect(select.bind(d))
		_map.add_child(b)
		_nodes.append(b)
	_milestones = GridContainer.new()
	_milestones.columns = MILESTONE_COLS - (1 if MSTheme.phone else 0)  # phone: the weighted Inter rows ran 35 px past a 1920 screen
	_milestones.add_theme_constant_override("h_separation", int(MSTheme.GRID_PX * 3))
	_milestones.add_theme_constant_override("v_separation", int(MSTheme.GRID_PX))
	v.add_child(_milestones)
	return v


static func name_px() -> int:
	return MSTheme.font_px(MSTheme.px(19))


## Ring of district d (1-based) on a map of the given size: centre and radius as a square rect.
static func ring_rect(d: int, map_size: Vector2) -> Rect2:
	var r: float = MSTheme.px(NODE_R)
	return Rect2(NODE_AT[d - 1] * map_size - Vector2(r, r), Vector2(r, r) * 2.0)


## Box of district d's name: under its ring, right of it (LABEL_RIGHT) or above it (LABEL_ABOVE). The map draws the name
## here and the layout test checks no box or ring overlaps another (D1 2026-12-07: GALATA, TAKSIM, NISANTASI were hidden).
static func label_rect(d: int, map_size: Vector2) -> Rect2:
	var px: int = name_px()
	var font: Font = MSTheme.font("bold")
	var w: float = font.get_string_size(I18n.t(DistrictCatalog.name_key(d)), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var h: float = float(px) * 1.2
	var c: Vector2 = NODE_AT[d - 1] * map_size
	var r: float = MSTheme.px(NODE_R)
	if d == LABEL_RIGHT:
		return Rect2(c + Vector2(r + 16.0, -h * 0.5), Vector2(w, h))
	if d == LABEL_ABOVE:
		return Rect2(c + Vector2(-w * 0.5, -(r + 8.0 + h)), Vector2(w, h))
	return Rect2(c + Vector2(-w * 0.5, r + 8.0), Vector2(w, h))


## Node buttons cover their ring: at least a 44 pt touch target on a phone.
func _place_nodes() -> void:
	var side: float = ceilf(maxf(MSTheme.px(NODE_R) * 2.0 + 16.0, MSTheme.button_h()))  # whole px: a fractional 123.99 failed the 44 pt floor
	for i: int in _nodes.size():
		_nodes[i].size = Vector2(side, side)
		_nodes[i].position = (NODE_AT[i] * _map.size - Vector2(side, side) * 0.5).round()  # whole px: pixel snapping shaved a fractional edge under 44 pt


func _detail_panel() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MSTheme.box(MSTheme.PLATE_BG, MSTheme.BORDER))
	panel.custom_minimum_size = Vector2(DETAIL_W, 0.0)  # not phone-boosted: the map column keeps the rest of a 1334x750 screen
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	panel.add_child(v)
	_d_name = _label("", "display", DETAIL_TITLE_PX * (0.8 if MSTheme.phone else 1.0), MSTheme.TEXT)
	v.add_child(_d_name)
	_d_status = _label("", "tracked", CAPTION_PX, MSTheme.MUTED)
	v.add_child(_d_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	ScrollFade.attach(scroll, MSTheme.PLATE_BG)  # a row cut by the bottom edge reads as "more below"
	var inner := MarginContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("margin_right", int(MSTheme.GRID_PX * 4))  # keeps values clear of the scroll bar
	scroll.add_child(inner)
	_d_body = VBoxContainer.new()
	_d_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_body.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 0.5) if MSTheme.phone else int(MSTheme.GRID_PX * 3.5))  # desktop: rows share the panel height
	inner.add_child(_d_body)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	v.add_child(foot)
	_back_btn = _button(foot, _on_back, false)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(spacer)
	_go_btn = _button(foot, go_to_races, true)
	return panel


func _button(parent: Container, handler: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W * (0.75 if primary else 0.5), MSTheme.button_h())
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
	parent.add_child(b)
	return b


func _row(caption_key: String, value: String, col: Color = MSTheme.TEXT) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	var tight: float = 0.7 if MSTheme.phone else 1.0  # phone: smaller rows so the detail rows fit the panel (a long boss name or car name still wraps to two lines)
	var cap: Label = _label(I18n.t(caption_key), "tracked", CAPTION_PX * tight, MSTheme.MUTED)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(cap)
	var val: Label = _label(value, "digits", VAL_PX * tight, col)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long reward line wraps instead of widening the panel past the viewport
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.size_flags_stretch_ratio = 3.0 if MSTheme.phone else 2.0  # phone: the value column wins width, so the boss name wraps later
	h.add_child(val)
	_d_body.add_child(h)


func _progress(value: float) -> void:
	var bar: ProgressBar = _bar()
	bar.value = clampf(value, 0.0, 1.0)
	_d_body.add_child(bar)


func _note(text: String, col: Color) -> void:
	var l: Label = _label(text, "bold", NOTE_PX, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_d_body.add_child(l)


# --- text and state -------------------------------------------------------------------------------------

## Reward of a conquest as one line: cash, the trophy car, and the district it opens (the city after the last one).
static func reward_text(district: int) -> String:
	var info: Dictionary = DistrictCatalog.find(district)
	var parts: PackedStringArray = [RaceHUD.money(int(info.get("cash", 0)))]
	if info.has("car"):
		parts.append(RecordsScreen.car_name(str(info["car"])))
	if DistrictCatalog.opens(district) > 0:
		parts.append(I18n.t(DistrictCatalog.name_key(DistrictCatalog.opens(district))))
	elif district == DistrictCatalog.MAIN_DISTRICTS:
		parts.append(I18n.t("district.reward_city"))
	return " · ".join(parts)


func refresh() -> void:
	var owned: int = GameState.owned_districts().size()
	_title.text = I18n.t("district.title")
	_sub.text = "%s  ·  %s  ·  %s" % [
		I18n.t("district.owned_count") % [owned, DistrictCatalog.count()],
		I18n.t("district.completion") % DistrictCatalog.completion_pct(),
		I18n.t("district.milestones") % [DistrictCatalog.milestones_done(), DistrictCatalog.MILESTONES.size()]]
	var level: int = GameState.get_level()
	var xp: int = GameState.get_xp()
	_level.text = I18n.t("district.level") % level
	if level >= GameState.MAX_LEVEL:
		_xp_bar.value = 1.0
		_xp_text.text = "%s XP  ·  %s %s" % [RaceHUD.group_int(xp), RaceHUD.group_int(GameState.get_rep()), I18n.t("results.reward_rep")]
	else:
		var lo: int = GameState.xp_for_level(level)
		var hi: int = GameState.xp_for_level(level + 1)
		_xp_bar.value = float(xp - lo) / float(hi - lo)
		_xp_text.text = "%s / %s XP  ·  %s %s" % [RaceHUD.group_int(xp), RaceHUD.group_int(hi), RaceHUD.group_int(GameState.get_rep()), I18n.t("results.reward_rep")]
	_back_btn.text = I18n.t("common.back")
	_go_btn.text = I18n.t("district.go")
	_refresh_milestones()
	_refresh_detail()
	_map.queue_redraw()


func _refresh_milestones() -> void:
	for c: Node in _milestones.get_children():
		_milestones.remove_child(c)
		c.queue_free()
	for m: Dictionary in DistrictCatalog.MILESTONES:
		var p: Array[int] = DistrictCatalog.milestone_progress(m)
		var done: bool = p[0] >= p[1]
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap: Label = _label(I18n.t("milestone.%s" % str(m["id"])), "tracked", MILESTONE_PX, MSTheme.GOLD if done else MSTheme.STEEL)
		cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long caption wraps instead of widening the map past a phone screen
		cap.custom_minimum_size.x = 0.0
		cell.add_child(cap)
		# progress and the cash it pays once (GameState.claim_milestones; paid when this screen opens or on the results)
		cell.add_child(_label("%d / %d  ·  +%s" % [p[0], p[1], RaceHUD.money(int(m["cash"]))], "digits", MILESTONE_VAL_PX, MSTheme.GOLD if done else MSTheme.PEARL))
		_milestones.add_child(cell)


func _refresh_detail() -> void:
	var d: int = _sel
	var st: String = DistrictCatalog.status(d)
	var boss: String = DistrictCatalog.boss_id(d)
	_d_name.text = I18n.t(DistrictCatalog.name_key(d))
	_d_status.text = I18n.t("district.status.%s" % st)
	_d_status.add_theme_color_override("font_color", STATUS_COL[st])
	for c: Node in _d_body.get_children():
		_d_body.remove_child(c)
		c.queue_free()
	_row("district.crew", I18n.t(DistrictCatalog.crew_key(d)))
	_row("district.leader", I18n.t(DistrictCatalog.leader_key(d)))
	var setup: Dictionary = DistrictCatalog.boss_setup(boss)
	if not setup.is_empty():
		_row("district.leader_car", RecordsScreen.car_name(str(setup["car"])))
	var need: int = DistrictCatalog.rep_needed(d)
	var rep: int = GameState.get_rep()
	_row("district.rep", "%s / %s" % [RaceHUD.group_int(mini(rep, need)), RaceHUD.group_int(need)], MSTheme.GO if rep >= need else MSTheme.TEXT)
	_progress(float(rep) / float(maxi(need, 1)))
	var q: Array[String] = DistrictCatalog.qualifiers(d)
	var passed: int = DistrictCatalog.qualifiers_passed(d)
	_row("district.qualifiers", "%d / %d" % [passed, q.size()], MSTheme.GO if passed >= q.size() else MSTheme.TEXT)
	_progress(float(passed) / float(maxi(q.size(), 1)))
	_row("district.boss", I18n.t(EventCatalog.name_key(boss)))
	_row("district.reward", reward_text(d), MSTheme.GOLD)
	if GameState.owns_district(d):  # the crew challenges an owned district back after DEFENCE_AFTER_RACES career races
		var left: int = DistrictCatalog.DEFENCE_AFTER_RACES - DistrictCatalog.races_held(d)
		_row("district.defence", I18n.t("district.defence_now") if left <= 0 else I18n.t("district.defence_in") % left, MSTheme.RED if left <= 0 else MSTheme.TEXT)
	match st:
		DistrictCatalog.STATUS_OWNED:
			_note(I18n.t("district.note.owned"), MSTheme.GOLD)
		DistrictCatalog.STATUS_DEFEND:
			_note(I18n.t("district.note.defend") % I18n.t(DistrictCatalog.leader_key(d)), MSTheme.RED)
		DistrictCatalog.STATUS_CHALLENGE:
			_note(I18n.t("district.note.challenge") % I18n.t(DistrictCatalog.leader_key(d)), MSTheme.RED)
		DistrictCatalog.STATUS_CONTESTED:
			var missing: int = GameState.boss_rep_missing(boss)
			_note(I18n.t("district.note.rep") % RaceHUD.group_int(missing) if missing > 0 and passed >= q.size() else I18n.t("district.note.contested"), MSTheme.TITANIUM)
		_:
			_note(I18n.t("district.note.locked") % I18n.t(DistrictCatalog.name_key(d - 1)), MSTheme.STEEL)
	_go_btn.disabled = st == DistrictCatalog.STATUS_LOCKED


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		refresh()


func _on_node_pressed(district: int) -> void:
	select(district)
	UiSounds.click()
	if not _go_btn.disabled:
		_go_btn.grab_focus()


func _on_back() -> void:
	nav.call(_back_scene, {})


## Left/right move between the district nodes while one has focus.
func _input(event: InputEvent) -> void:
	var i: int = _nodes.find(get_viewport().gui_get_focus_owner())
	if i < 0:
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var next: int = posmod(i + (1 if event.is_action_pressed("ui_right") else -1), _nodes.size())
		_nodes[next].grab_focus()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()
