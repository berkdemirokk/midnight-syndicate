class_name EventSelect
extends Control
## Career screen as a city map: four district tabs (progress, lock state), the events of the selected district as cards
## (mode, laps, time of day, 3 stars, lock reason) and a detail panel with the brief, track thumbnail, real rewards,
## targets and best time. A chapter whose boss race is won shows OWNED.
## Every EventCatalog event sits in exactly one district (district_of). START hands the event's RaceConfig to race_scene
## through Router params["config"]. No rival crews or territory exist yet: the screen shows only what EventCatalog and
## GameState hold.
## Keyboard and controller: left/right switch district (from a card or a tab), up/down move through the cards of the
## district, accept on a card jumps to START, cancel goes back. Touch: tap a tab or a card, tap START; the chevrons move
## the selection on a phone.

const RACE_SCENE: String = "res://race/race_scene.tscn"
const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const MAP_SCENE: String = "res://ui/menus/district_map.tscn"
const SELF_SCENE: String = "res://ui/menus/event_select.tscn"
const FREE_PANEL: GDScript = preload("res://ui/menus/free_race_panel.gd")  ## the FREE RACE setup, a modal over this screen
const D_ORTAKOY: int = 0  ## the Ortakoy coast: the showcase, the wharf events, their drift and elimination events
const D_MASLAK: int = 1
const D_BOGAZ: int = 2
const D_POLICE: int = 3  ## every event with "pursuit": true, career and open runs alike (the open ones show OPEN RUN)
const D_NEIGHBOURHOODS: int = 4  ## the Istanbul side districts (Galata, Yildirim, Dolapdere, Taksim, Nisantasi): they fell through to the first tab (45 rows there)
const NEIGHBOURHOOD_PLACES: PackedStringArray = ["galata", "yildirim", "dolapdere", "taksim", "nisantasi"]
const DISTRICT_COUNT: int = 5
const DISTRICT_KEYS: Array[String] = ["place.ortakoy", "place.maslak", "place.bogaz", "career.district.police", "career.district.neighbourhoods"]
const ART_ASPECT: float = 1.3  ## event card art: width over height, a cropped 16:9 track frame
const THUMB_DIR: String = "res://assets/ui/track_thumbs/"  ## track frames from the tod_tracks capture, 640x360 JPG
const HERO_H: float = 150.0  ## detail card art height before MSTheme.k(): the event name and place sit on it (R4-UI-10: 190 cut the MOD row at the fold)
const HERO_H_PHONE: float = 118.0  ## phone: 190 pushed laps and rivals below the fold; the hero meta line now carries them too
const TITLE_PX: int = 56
const SUB_PX: int = 16
const NAME_PX: int = 22
const INFO_PX: int = 16
const TAB_NAME_PX: int = 22
const DETAIL_TITLE_PX: int = 40
const CAPTION_PX: int = 17
const VAL_PX: int = 22
const RULE_PX: int = 18
const ROW_H: float = 68.0  ## desktop card height
const ROW_GAP_PX: float = 6.0
const TAB_H: float = 92.0
const LIST_W: float = 760.0
const LIST_W_PHONE: float = 790.0  ## phone list column floor (wide phones grow it to 38 % of the screen for the event art, lead 2026-12-08): the boosted type fits, and list plus detail panel stay inside a 1334x750 screen
const EDGE_Y_PHONE_PX: float = 24.0  ## phone top and bottom margin: four 44 pt cards, tabs and header must fit 1080 px with a home-bar inset
const TITLE_PHONE_PX: int = 38  ## unboosted: the 84 px title cost 43 px of height the cards need
const EDGE_PX: float = 96.0
const EDGE_Y_PX: float = 56.0
const ACCENT_PX: int = 4  ## accent left edge of the selected card, underline of the active tab
const STAR_R: float = 10.0
const STAR_STEP: float = 25.0
const DETAIL_STAR_R: float = 16.0
const REWARD_PX: int = 32  ## what a win pays: the figure the detail card is about
const STAR_OFF: Color = Color(0.541, 0.580, 0.651, 0.3)


## Five-point star pips: earned stars lit, the rest in STAR_OFF. Drawn in one pass, no children.
class Pips:
	extends Control
	var count: int = 3
	var earned: int = 0
	var radius: float = 11.0
	var gap: float = 30.0
	var lit: Color = MSTheme.GOLD

	static func make(n: int, r: float, step: float, on: Color) -> Pips:
		var p := Pips.new()
		p.count = n
		p.radius = r
		p.gap = step
		p.lit = on
		p.custom_minimum_size = Vector2(r * 2.0 + float(n - 1) * step, r * 2.0)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return p

	func _draw() -> void:
		for i: int in count:
			draw_colored_polygon(EventSelect.star_points(Vector2(radius + float(i) * gap, radius), radius), lit if i < earned else EventSelect.STAR_OFF)


## On a display only the opened district's cards are built before the first frame; the rest follow, a few a frame (73 cards
## took 115 ms in one frame). Headless tests build every card inside _ready.
static var rows_async: bool = DisplayServer.get_name() != "headless"
const ROWS_PER_FRAME: int = 8
var _rows_box: VBoxContainer = null
var _rows_pending: bool = false
var _row_btns: Array[Button] = []
var _row_name: Array[Label] = []
var _row_info: Array[Label] = []
var _row_full: PackedStringArray = []  ## each row's whole info line; _fit_info shows the parts that fit
var _row_lock: Array[Label] = []
var _row_pips: Array[Pips] = []
var _row_next: Array[Label] = []  ## NEXT tag across the foot of each card's art (the text row keeps its lap count)
var _tabs: Array[Button] = []
var _tab_name: Array[Label] = []
var _tab_count: Array[Label] = []
var _tab_lock: Array[Label] = []
var _tab_bar: Array[ProgressBar] = []
var _tab_line: Array[ColorRect] = []
var _district_ids: Array = []  ## per district: Array of event indices in catalog order
var _title: Label
var _stars_label: Label
var _list_scroll: ScrollContainer  ## the district's cards scroll (lead brief 2026-12-11: no paging four at a time)
var _hero_art: TextureRect
var _d_name: Label
var _d_meta: Label
var _d_meta_full: String = ""
var _d_body: VBoxContainer
var _start_btn: Button
var _back_btn: Button
var _map_btn: Button  ## opens the city map (DistrictMap), which returns here
var _free_btn: Button
var _free_panel: Control = null
var _district: int = 0
var _sel: int = 0  ## selected event index (catalog order)
var _next: int = -1  ## the next career event (first unlocked one without a star): its card carries NEXT


func _ready() -> void:
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new(0.0, 0.7))
	for d: int in DISTRICT_COUNT:
		_district_ids.append([])
	for i: int in EventCatalog.count():
		(_district_ids[district_of(EventCatalog.id_at(i))] as Array).append(i)

	# The opened district is known before the list is built: its cards come first.
	var want: int = EventCatalog.index_of(str(Router.take_params().get("event", "")))
	_sel = want if want >= 0 else _default_selection()
	_district = district_of(EventCatalog.id_at(_sel))

	var ins: Vector4 = MSTheme.safe_insets()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", int(ins.x + EDGE_PX))
	margin.add_theme_constant_override("margin_top", int(ins.y + _edge_y()))
	margin.add_theme_constant_override("margin_right", int(ins.z + EDGE_PX))
	margin.add_theme_constant_override("margin_bottom", int(ins.w + _edge_y()))
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	margin.add_child(col)

	col.add_child(_header())
	col.add_child(_tab_strip())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 4))
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	body.add_child(_list_column())
	body.add_child(_detail_panel())

	# The city map opens this screen on a district's next event ({"event": id}).
	_update_window()
	Settings.changed.connect(_on_settings_changed)
	_refresh_text()
	_row_btns[_sel].grab_focus()
	if _rows_pending:
		_build_rest_rows()
	if get_tree().current_scene == self:
		Router.warm([MENU_SCENE, MAP_SCENE], 0.8)  # the way back and the map open from memory


## The cards of the other districts, a few a frame.
func _build_rest_rows() -> void:
	var made: int = 0
	for i: int in _row_btns.size():
		if _row_btns[i] != null:
			continue
		if made % ROWS_PER_FRAME == 0:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if _row_btns[i] == null:
			_make_row(i)
		made += 1
	_rows_pending = false


## Builds every card still missing, now (the player went to another district before the slices got there).
func _ensure_rows() -> void:
	if not _rows_pending:
		return
	for i: int in _row_btns.size():
		if _row_btns[i] == null:
			_make_row(i)
	_rows_pending = false


func _make_row(i: int) -> void:
	_row_btns[i] = _row(_rows_box, i)
	_row_btns[i].visible = (_district_ids[_district] as Array).has(i)
	_refresh_row(i)


# --- public --------------------------------------------------------------------------------------------

func get_selected_id() -> String:
	return EventCatalog.id_at(_sel)


func get_row_count() -> int:
	return _row_btns.size()


func is_start_enabled() -> bool:
	return not _start_btn.disabled


func select(index: int) -> void:
	_ensure_rows()
	if index < 0 or index >= _row_btns.size() or index == _sel:
		return
	var d: int = district_of(EventCatalog.id_at(index))
	if d != _district:
		_district = d
	_sel = index
	_update_window()
	_refresh_text()


func get_district() -> int:
	return _district


func open_map() -> void:
	Router.goto(MAP_SCENE, {"back": SELF_SCENE})


## What opens a locked event, as GameState.is_event_unlocked asks for it: [event id, stars there].
static func lock_need(id: String) -> Array:
	var gate: String = EventCatalog.unlock_gate(id)
	if not gate.is_empty():
		return [gate, 1]
	var prev: String = EventCatalog.previous_id(id)
	if bool(GameState.profile.get("legacy_unlocks", false)):
		return [prev, 1]
	return [prev, 3 if EventCatalog.is_boss(prev) else 2]  # a boss has to be beaten


## Why a locked event is locked: a district boss short of reputation names the missing REP and the leader, one short of
## podiums its qualification races, every other event names the event that opens it and the stars it takes.
static func lock_reason(id: String) -> String:
	var missing: int = GameState.boss_rep_missing(id)
	if missing > 0:
		return I18n.t("career.boss_rep") % [RaceHUD.group_int(missing), I18n.t(DistrictCatalog.leader_key(DistrictCatalog.of_boss(id)))]
	if DistrictCatalog.qualifiers_missing(id) > 0:
		return I18n.t("district.note.contested")
	var need: Array = lock_need(id)
	return I18n.t("career.locked_by") % [I18n.t(EventCatalog.name_key(need[0])), need[1]]


## The locked card's own line: a few words at the card's normal size, the sentence stays in the detail panel (UX-07).
static func lock_short(id: String) -> String:
	var missing: int = GameState.boss_rep_missing(id)
	if missing > 0:
		return I18n.t("career.lock.rep") % RaceHUD.group_int(missing)
	if DistrictCatalog.qualifiers_missing(id) > 0:
		return I18n.t("career.lock.podium")
	return I18n.t("career.lock.star") % lock_need(id)[1]


## The card's second line for a locked event: how many stars, then the event that has to give them. "" when the lock is
## a REP or qualification gate (those lines name themselves).
static func lock_gate_line(id: String) -> String:
	if GameState.boss_rep_missing(id) > 0 or DistrictCatalog.qualifiers_missing(id) > 0:
		return ""
	var need: Array = lock_need(id)
	return "%s · %s" % [lock_short(id), (I18n.t("career.lock.after") % I18n.t(EventCatalog.name_key(need[0]))).to_upper()]


## Switches to district d and selects its first unfinished unlocked event (else its first event).
func select_district(d: int) -> void:
	if d == _district or d < 0 or d >= DISTRICT_COUNT:
		return
	_set_district(d)


func get_district_event_count() -> int:
	return (_district_ids[_district] as Array).size()


func get_district_stars(d: int) -> int:
	var n: int = 0
	for i: Variant in _district_ids[d]:
		n += GameState.event_stars(EventCatalog.id_at(int(i)))
	return n


func get_district_max_stars(d: int) -> int:
	return (_district_ids[d] as Array).size() * GameState.MAX_STARS


## False when no event of district d is unlocked (the tab shows LOCKED).
func is_district_open(d: int) -> bool:
	for i: Variant in _district_ids[d]:
		if GameState.is_event_unlocked(EventCatalog.id_at(int(i))):
			return true
	return false


func get_visible_row_count() -> int:
	var count: int = 0
	for b: Button in _row_btns:
		if b != null and b.visible:
			count += 1
	return count


## True when the selected card is shown and lies inside the list's scrolled view (a frame after a selection).
func is_selected_row_visible() -> bool:
	var b: Button = _row_btns[_sel]
	return b.is_visible_in_tree() and _list_scroll.get_global_rect().grow(1.0).encloses(b.get_global_rect())


## Router params for the selected event: {"config": RaceConfig}. Empty when the event is locked.
func build_start_params() -> Dictionary:
	var id: String = get_selected_id()
	if not GameState.is_event_unlocked(id):
		return {}
	return {RaceScene.CONFIG_PARAM: EventCatalog.config_for(id)}


## Opens the FREE RACE setup over the career screen (track, time of day, direction, rivals). Returns the panel.
func open_free_race() -> Control:
	if _free_panel != null:
		return _free_panel
	_free_panel = FREE_PANEL.new() as Control
	_free_panel.tree_exited.connect(_on_free_closed)
	add_child(_free_panel)
	return _free_panel


func _on_free_closed() -> void:
	_free_panel = null
	if is_inside_tree() and _free_btn != null:
		_free_btn.grab_focus()


func start_race() -> void:
	var params: Dictionary = build_start_params()
	if params.is_empty():
		return
	UiSounds.click()
	Router.goto(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, params))


## District of an event: the Pursuit district for every pursuit event, else by "place" (no place = Ortakoy).
## True where the ladder enters a new chapter (the first row and each row whose chapter differs from the row before;
## the modes and pursuit tail, chapter 0, counts as its own). The district tabs replaced the flat list's chapter
## headers; the detail panel names the chapter. Kept for the career tests and any chapter-aware caller.
static func is_chapter_start(index: int) -> bool:
	return index == 0 or EventCatalog.chapter_of(EventCatalog.id_at(index)) != EventCatalog.chapter_of(EventCatalog.id_at(index - 1))


## "ortakoy" (and any event without a place) is the first tab: Bogaz is locked at the start, so the showcase would hide behind a locked tab.
static func district_of(id: String) -> int:
	var ev: Dictionary = EventCatalog.find(id)
	if bool(ev.get("pursuit", false)):
		return D_POLICE
	match str(ev.get("place", "ortakoy")):
		"maslak":
			return D_MASLAK
		"bogaz":
			return D_BOGAZ
	if NEIGHBOURHOOD_PLACES.has(str(ev.get("place", ""))):
		return D_NEIGHBOURHOODS
	return D_ORTAKOY


## True once the boss race closing chapter ch is won (1st place on record). Old saves get it with no migration.
static func chapter_owned(ch: int) -> bool:
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if EventCatalog.is_boss(id) and EventCatalog.chapter_of(id) == ch:
			return int(GameState.career_record(id).get("best_position", 0)) == 1
	return false


## Track thumbnail of an event: its track and time of day, falling back to the night frame of that track, then the wharf.
static func thumb_path(id: String) -> String:
	var ev: Dictionary = EventCatalog.find(id)
	var scene: String = str(ev.get("track", ""))
	# City-pack events (Barcelona) carry their manifest track id: bcn_eixample_day.jpg and so on.
	var track: String = str(ev["track_id"]) if ev.has("track_id") else "maslak" if scene.contains("maslak") else ("bogaz" if scene.contains("bogaz") else ("galata" if scene.contains("galata") else ("yildirim" if scene.contains("yildirim") else ("dolapdere" if scene.contains("dolapdere") else ("taksim" if scene.contains("taksim") else ("nisantasi" if scene.contains("nisantasi") else "city"))))))
	for p: String in ["%s%s_%s.jpg" % [THUMB_DIR, track, str(ev.get("tod", "night"))], "%s%s_night.jpg" % [THUMB_DIR, track], THUMB_DIR + "city_night.jpg"]:
		if ResourceLoader.exists(p):
			return p
	return ""


## Mode label key of an event: pursuit, drift, elimination, time trial (no rivals), duel (one rival), else race.
static func mode_key(id: String) -> String:
	var ev: Dictionary = EventCatalog.find(id)
	if bool(ev.get("pursuit", false)):
		return "career.mode.pursuit"
	var mode: String = EventCatalog.mode_of(id)
	if mode == RaceConfig.MODE_DRIFT:
		return "mode.drift"
	if mode == RaceConfig.MODE_ELIMINATION:
		return "mode.elimination"
	var rivals: int = (ev["skills"] as Array).size()
	if rivals == 0:
		return "career.mode.time_trial"
	return "career.mode.duel" if rivals == 1 else "mode.race"


## Five-point star polygon centred at c.
static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in 10:
		var a: float = -PI * 0.5 + float(i) * PI / 5.0
		var rr: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


# --- build ---------------------------------------------------------------------------------------------

func _label(text: String, kind: String, px: float, col: Color) -> Label:
	return MSTheme.make_label(text, kind, MSTheme.px(px), col)


func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_L))
	_back_btn = MSTheme.back_button(_on_back)  # UI_SYSTEM: BACK top-left on every screen
	_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_back_btn)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", int(MSTheme.GRID_PX))
	_title = MSTheme.make_label("", "display", MSTheme.font_px(TITLE_PHONE_PX) if MSTheme.phone else TITLE_PX, MSTheme.TEXT)
	box.add_child(_title)
	var sub := HBoxContainer.new()
	sub.add_theme_constant_override("separation", int(MSTheme.GRID_PX))
	var glyph: Pips = Pips.make(1, MSTheme.px(9.0), 0.0, MSTheme.GOLD)
	glyph.earned = 1
	sub.add_child(glyph)
	_stars_label = _label("", "tracked", SUB_PX, MSTheme.MUTED)
	sub.add_child(_stars_label)
	box.add_child(sub)
	row.add_child(box)
	_map_btn = _button(row, open_map, false)
	_map_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return row


func _tab_strip() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(MSTheme.GRID_PX))
	for d: int in DISTRICT_COUNT:
		var b := Button.new()
		b.text = ""
		b.clip_contents = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, TAB_H * MSTheme.k())
		var none := StyleBoxEmpty.new()
		b.add_theme_stylebox_override("normal", none)
		b.add_theme_stylebox_override("pressed", none)
		b.add_theme_stylebox_override("hover", MSTheme.box(MSTheme.tint(MSTheme.PEARL, 0.05), Color(0, 0, 0, 0), 0))
		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", int(MSTheme.px(4.0)))
		m.add_theme_constant_override("margin_right", int(MSTheme.px(4.0)))
		m.add_theme_constant_override("margin_top", int(MSTheme.px(8.0)))
		m.add_theme_constant_override("margin_bottom", int(MSTheme.px(10.0)))
		b.add_child(m)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", int(MSTheme.px(4.0)))
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_child(v)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(top)
		var name_l: Label = _label("", "bold", TAB_NAME_PX, MSTheme.TEXT)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_l)
		var lock_l: Label = _label("", "tracked", INFO_PX, MSTheme.DANGER)
		top.add_child(lock_l)
		var count_l: Label = _label("", "tracked", INFO_PX, MSTheme.MUTED)
		v.add_child(count_l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(bar)
		var line := ColorRect.new()
		line.color = MSTheme.SELECTED
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		line.offset_top = -float(ACCENT_PX)
		line.offset_bottom = 0.0
		line.visible = false
		b.add_child(line)
		b.pressed.connect(_set_district.bind(d))
		b.focus_entered.connect(_set_district.bind(d))
		h.add_child(b)
		_tabs.append(b)
		_tab_name.append(name_l)
		_tab_count.append(count_l)
		_tab_lock.append(lock_l)
		_tab_bar.append(bar)
		_tab_line.append(line)
	return h


func _list_column() -> Control:
	_list_scroll = ScrollContainer.new()
	_list_scroll.name = "EventList"
	_list_scroll.custom_minimum_size.x = clampf(get_viewport_rect().size.x * 0.38, LIST_W_PHONE, 900.0) if MSTheme.phone else LIST_W
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.scroll_deadzone = 20  # a finger drag that starts on a card scrolls the list (UX-02)
	_list_scroll.follow_focus = false  # a press focuses a card and would cancel the drag; select() scrolls the picked card into view
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", int(ROW_GAP_PX * MSTheme.k()))
	_list_scroll.add_child(rows)
	var n: int = EventCatalog.count()
	for arr: Array in [_row_btns, _row_name, _row_info, _row_lock, _row_pips, _row_next]:
		arr.resize(n)
	_row_full.resize(n)
	_rows_box = rows
	_rows_pending = rows_async
	for i: int in n:
		if not rows_async or (_district_ids[_district] as Array).has(i):
			_row_btns[i] = _row(rows, i)
	return _list_scroll


## One event card: number-less name, info line, lock or stars. Built once; refreshed in _refresh_row.
func _row(parent: Container, index: int) -> Button:
	var b := Button.new()
	b.text = ""
	b.clip_contents = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # the press also reaches the ScrollContainer, so a drag scrolls
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, _row_h())
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", int(MSTheme.px(6.0)))
	m.add_theme_constant_override("margin_right", int(MSTheme.px(20.0)))
	m.add_theme_constant_override("margin_top", int(MSTheme.px(6.0)))
	m.add_theme_constant_override("margin_bottom", int(MSTheme.px(6.0)))
	b.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(h)
	# Event art on the left of the card (lead brief 2026-12-08: cards with art, not text rows): its track and time of day.
	var art := TextureRect.new()
	art.name = "Art"
	var art_file: String = thumb_path(EventCatalog.id_at(index))
	if not art_file.is_empty():
		art.texture = Router.hold(art_file) as Texture2D  # kept for the next visit
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	art.custom_minimum_size = Vector2((_row_h() - MSTheme.px(12.0)) * ART_ASPECT, 0.0)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(art)
	var tag: Label = _label("", "tracked", INFO_PX - 2.0, MSTheme.ACCENT_INK)
	tag.name = "NextTag"
	var tag_sb: StyleBoxFlat = MSTheme.card(MSTheme.ACCENT, Color(0, 0, 0, 0), 0)
	tag_sb.content_margin_top = MSTheme.px(1.0)
	tag_sb.content_margin_bottom = MSTheme.px(1.0)
	tag.add_theme_stylebox_override("normal", tag_sb)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.clip_text = true
	tag.anchor_left = 0.0
	tag.anchor_right = 1.0
	tag.anchor_top = 1.0
	tag.anchor_bottom = 1.0
	tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.visible = false
	tag.resized.connect(func() -> void: GarageHud._shrink_to_fit(tag, MSTheme.px(INFO_PX - 2.0), tag.size.x - MSTheme.px(4.0)))
	art.add_child(tag)
	_row_next[index] = tag
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 0)
	h.add_child(text)
	var name_l: Label = MSTheme.make_label("", "bold", MSTheme.px(NAME_PX), MSTheme.TEXT, false, true)
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # a cut name ends in an ellipsis, not mid-letter
	name_l.custom_minimum_size.x = 0.0
	text.add_child(name_l)
	var info_l: Label = _label("", "tracked", INFO_PX, MSTheme.MUTED)
	info_l.clip_text = true
	info_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info_l.custom_minimum_size.x = 0.0
	text.add_child(info_l)
	var lock_l: Label = _label("", "tracked", INFO_PX, MSTheme.LOCKED)
	lock_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(lock_l)
	var pips := Pips.make(GameState.MAX_STARS, MSTheme.px(STAR_R), MSTheme.px(STAR_STEP), MSTheme.GOLD)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pips)
	b.focus_entered.connect(_on_row_focus.bind(index))
	b.pressed.connect(_on_row_pressed.bind(index))
	parent.add_child(b)
	var before: int = 0  # cards of lower index already built: this one takes its place among them
	for j: int in index:
		if _row_btns[j] != null:
			before += 1
	parent.move_child(b, before)
	_row_name[index] = name_l
	_row_info[index] = info_l
	_row_full[index] = ""
	info_l.resized.connect(_fit_info.bind(index))
	name_l.resized.connect(_fit_name.bind(index))
	_row_lock[index] = lock_l
	_row_pips[index] = pips
	return b


func _detail_panel() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MSTheme.box(MSTheme.PLATE_BG, MSTheme.BORDER))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	panel.add_child(v)
	v.add_child(_hero())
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
	_d_body.add_theme_constant_override("separation", int(MSTheme.GRID_PX))
	inner.add_child(_d_body)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	v.add_child(foot)
	_free_btn = _button(foot, open_free_race, false)
	_start_btn = _button(foot, start_race, true)
	_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # the wide red bar is the screen's one call to action
	return panel


## Event art across the detail card with the name and place set on a dark fade at its foot.
func _hero() -> Control:
	var hero := Control.new()
	hero.name = "Hero"
	hero.clip_contents = true
	hero.custom_minimum_size = Vector2(0.0, (HERO_H_PHONE if MSTheme.phone else HERO_H) * MSTheme.k())
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_art = TextureRect.new()
	_hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hero_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(_hero_art)
	var g := Gradient.new()
	g.set_color(0, Color(MSTheme.PLATE_BG, 0.0))
	g.set_color(1, Color(MSTheme.PLATE_BG, 0.92))
	var fade_tex := GradientTexture2D.new()
	fade_tex.gradient = g
	fade_tex.fill_from = Vector2(0.5, 0.0)
	fade_tex.fill_to = Vector2(0.5, 1.0)
	var fade := TextureRect.new()
	fade.texture = fade_tex
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.anchor_top = 0.35
	fade.anchor_right = 1.0
	fade.anchor_bottom = 1.0
	hero.add_child(fade)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right", "margin_bottom"]:
		m.add_theme_constant_override(side, int(MSTheme.GRID_PX * 2))
	hero.add_child(m)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_END
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 0)
	m.add_child(text)
	_d_name = _label("", "display", DETAIL_TITLE_PX, MSTheme.TEXT)
	_d_name.clip_text = true
	_d_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(_d_name)
	_d_meta = _label("", "tracked", CAPTION_PX, MSTheme.PEARL)
	_d_meta.clip_text = true
	_d_meta.custom_minimum_size.x = 0.0
	_d_meta.resized.connect(_fit_meta)
	text.add_child(_d_meta)
	return hero


func _button(parent: Container, handler: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(MSTheme.BUTTON_MIN_W * (0.75 if primary else 0.5), MSTheme.button_h())
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	b.theme_type_variation = &"PrimaryButton" if primary else &"GhostButton"
	parent.add_child(b)
	return b


func _edge_y() -> float:
	return EDGE_Y_PHONE_PX if MSTheme.phone else EDGE_Y_PX


func _row_h() -> float:
	return MSTheme.button_h() if MSTheme.phone else ROW_H


# --- list and selection ---------------------------------------------------------------------------------

## Shows every card of the selected district in the scrolling list and scrolls the selected one into view.
func _update_window() -> void:
	var ids: Array = _district_ids[_district]
	for i: int in _row_btns.size():
		if _row_btns[i] != null:
			_row_btns[i].visible = ids.has(i)
	# Next frame: the list must lay out the cards just shown first (a deferred call ran before that layout).
	if is_inside_tree() and not get_tree().process_frame.is_connected(_scroll_to_selected):
		get_tree().process_frame.connect(_scroll_to_selected, CONNECT_ONE_SHOT)


func _scroll_to_selected() -> void:
	_list_scroll.ensure_control_visible(_row_btns[_sel])


## First unlocked event of district d without a star, else its first event.
func _default_in(d: int) -> int:
	var ids: Array = _district_ids[d]
	for i: Variant in ids:
		var id: String = EventCatalog.id_at(int(i))
		if GameState.is_event_unlocked(id) and GameState.event_stars(id) == 0:
			return int(i)
	return int(ids[0]) if not ids.is_empty() else _sel


func _set_district(d: int) -> void:
	if d == _district or d < 0 or d >= DISTRICT_COUNT:
		return
	_ensure_rows()
	_district = d
	_sel = _default_in(d)
	_update_window()
	_refresh_text()


## The career step the player should race next: the first unlocked ladder event (not a showcase open run) without a
## star, or a non-boss one still short of the podium (2 stars) the following event needs. -1 when there is none.
static func next_career_index() -> int:
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if EventCatalog.is_open(id) or not GameState.is_event_unlocked(id):
			continue
		var s: int = GameState.event_stars(id)
		if s == 0 or (s < 2 and not EventCatalog.is_boss(id)):
			return i
	return -1


## The event that carries the NEXT badge, else the first unlocked event without a star, else the last one (the whole ladder is done).
func _default_selection() -> int:
	if next_career_index() >= 0:
		return next_career_index()
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if GameState.is_event_unlocked(id) and GameState.event_stars(id) == 0:
			return i
	return EventCatalog.count() - 1


# --- text and state -------------------------------------------------------------------------------------

func _refresh_text() -> void:
	_title.text = I18n.t("event.title")
	_stars_label.text = I18n.t("career.stars") % [GameState.total_stars(), EventCatalog.count() * GameState.MAX_STARS]
	_back_btn.text = I18n.t("common.back")
	_map_btn.text = I18n.t("menu.empire")
	_free_btn.text = I18n.t("free.entry")
	_start_btn.text = I18n.t("event.start") + "  »"
	_next = next_career_index()
	_start_btn.disabled = not GameState.is_event_unlocked(get_selected_id())
	for d: int in DISTRICT_COUNT:
		_refresh_tab(d)
	for i: int in _row_btns.size():
		if _row_btns[i] != null:
			_refresh_row(i)
	_refresh_detail()


func _refresh_tab(d: int) -> void:
	var ids: Array = _district_ids[d]
	var any_open: bool = false
	for i: Variant in ids:
		if GameState.is_event_unlocked(EventCatalog.id_at(int(i))):
			any_open = true
	var active: bool = d == _district
	_tab_name[d].text = I18n.t(DISTRICT_KEYS[d])
	_tab_name[d].add_theme_color_override("font_color", MSTheme.TEXT if active else MSTheme.TITANIUM)
	# The lock tag takes the count line of its own tab, so it never sits next to the neighbouring tab's name.
	_tab_count[d].text = I18n.t("event.locked") if not any_open else I18n.t("career.stars") % [get_district_stars(d), get_district_max_stars(d)]
	_tab_count[d].add_theme_color_override("font_color", MSTheme.LOCKED if not any_open else MSTheme.MUTED)
	_tab_bar[d].max_value = maxf(float(get_district_max_stars(d)), 1.0)
	_tab_bar[d].value = float(get_district_stars(d))
	_tab_lock[d].visible = false
	_tab_line[d].visible = active


func _refresh_row(i: int) -> void:
	var id: String = EventCatalog.id_at(i)
	var open: bool = GameState.is_event_unlocked(id)
	_row_name[i].text = I18n.t(EventCatalog.name_key(id))
	_fit_name(i)
	_row_name[i].add_theme_color_override("font_color", MSTheme.TEXT if open else MSTheme.MUTED)
	_row_full[i] = _info_line(id, open)
	_row_info[i].add_theme_font_override("font", MSTheme.font("tracked"))  # a locked card's line is a few capitals too (UX-07)
	_fit_info(i)
	_row_lock[i].visible = false  # the card's second line says what is missing, in red: the name keeps the width the LOCKED word took
	# Red only for the event the player is missing now (its gate is open); the locked ones further on sit back in muted.
	var next_missing: bool = not open and GameState.is_event_unlocked(str(lock_need(id)[0]))
	_row_info[i].add_theme_color_override("font_color", MSTheme.DANGER if next_missing else MSTheme.MUTED)
	_row_next[i].text = I18n.t("career.next")
	_row_next[i].visible = i == _next
	GarageHud._shrink_to_fit(_row_next[i], MSTheme.px(INFO_PX - 2.0), _row_next[i].size.x - MSTheme.px(4.0))  # the language may have changed
	_row_pips[i].earned = GameState.event_stars(id)
	_row_pips[i].visible = open
	_row_pips[i].queue_redraw()
	(_row_btns[i].find_child("Art", true, false) as CanvasItem).modulate = Color.WHITE if open else Color(0.35, 0.35, 0.38)  # a locked event's art sits back
	var sb: StyleBox
	if i == _sel:
		sb = MSTheme.edged(MSTheme.GRAPHITE_3 if open else MSTheme.DISABLED_BG, MSTheme.SELECTED, int(MSTheme.px(ACCENT_PX)))
	elif open:
		sb = MSTheme.card(MSTheme.PANEL_BG, MSTheme.BORDER)
	else:
		sb = MSTheme.card(MSTheme.DISABLED_BG, MSTheme.tint(MSTheme.STEEL, 0.18))
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		_row_btns[i].add_theme_stylebox_override(state, sb)


## A long card name sets smaller, down to the 11 pt phone floor (85 % on a desktop), before it ends in an ellipsis (UX-07).
func _fit_name(i: int) -> void:
	var l: Label = _row_name[i]
	var font: Font = l.get_theme_font("font")
	var base: int = MSTheme.font_px(MSTheme.px(NAME_PX))
	var lowest: int = MSTheme.FONT_FLOOR_PX if MSTheme.phone else int(base * 0.85)
	var px: int = base
	while l.size.x > 0.0 and px > lowest and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > l.size.x:
		px -= 1
	if l.get_theme_font_size("font_size") != px:  # set only on a change: a new size resizes the label, which calls this again
		l.add_theme_font_size_override("font_size", px)


## Shows as many whole " · " parts of row i's info line as fit its width (D1 #15: lines ended in "…" on both phone
## sizes). The detail card carries every part; a single part that is still too long keeps the ellipsis.
func _fit_info(i: int) -> void:
	var l: Label = _row_info[i]
	var font: Font = l.get_theme_font("font")
	var base: int = MSTheme.font_px(MSTheme.px(INFO_PX))  # the 11 pt phone floor: the line was set at 24 px (8.7 pt) here
	var text: String = fit_parts(_row_full[i], font, base, l.size.x)
	var px: int = base
	if not text.contains(" · "):
		# one part and still too wide: it sets smaller (down to 60 %) instead of ending in "…"
		while l.size.x > 0.0 and px > int(base * 0.6) and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > l.size.x:
			px -= 1
	l.text = text
	if l.get_theme_font_size("font_size") != px:  # set only on a change: a new size resizes the label, which calls this again
		l.add_theme_font_size_override("font_size", px)


static func fit_parts(line: String, font: Font, px: int, width: float) -> String:
	var parts: PackedStringArray = line.split(" · ")
	while parts.size() > 1 and width > 0.0 and font.get_string_size(" · ".join(parts), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		parts.remove_at(parts.size() - 1)
	return " · ".join(parts)


func _info_line(id: String, open: bool) -> String:
	if not open:
		var gate_line: String = lock_gate_line(id)
		return gate_line if gate_line != "" else lock_short(id)
	var ev: Dictionary = EventCatalog.find(id)
	var parts: PackedStringArray = [I18n.t(mode_key(id)), I18n.t("tod.%s" % str(ev.get("tod", "night")))]
	if EventCatalog.mode_of(id) == RaceConfig.MODE_DRIFT:
		parts.append(I18n.t("event.time_limit_value") % int(ev["time_limit"]))
	else:
		var laps: int = int(ev["laps"])
		parts.append("%d %s" % [laps, I18n.t("event.lap" if laps == 1 else "event.laps")])
	var rivals: int = (ev["skills"] as Array).size()
	if rivals > 0:
		parts.append("%d %s" % [rivals, I18n.t("event.rival" if rivals == 1 else "event.rivals")])
	if EventCatalog.is_open(id):
		parts.append(I18n.t("career.free"))
	if EventCatalog.is_boss(id) and chapter_owned(EventCatalog.chapter_of(id)):
		parts.append(I18n.t("garage.chip_owned"))
	return " · ".join(parts)


func _refresh_detail() -> void:
	var id: String = get_selected_id()
	var ev: Dictionary = EventCatalog.find(id)
	var open: bool = GameState.is_event_unlocked(id)
	var free: bool = EventCatalog.is_open(id)
	_d_name.text = I18n.t(EventCatalog.name_key(id))
	# Place, then the card's facts (mode, time, laps, rivals): above the fold on the phone. Whole parts drop off the end.
	var meta: PackedStringArray = [I18n.t(DISTRICT_KEYS[district_of(id)])]
	if EventCatalog.is_boss(id):
		meta.append(I18n.t("career.boss"))
	meta.append(_info_line(id, true))  # an open run's line already ends in OPEN RUN
	if not free:
		meta.append(I18n.t("career.tag"))
	_d_meta_full = " · ".join(meta)
	_fit_meta()
	for c: Node in _d_body.get_children():
		_d_body.remove_child(c)
		c.queue_free()
	var thumb_file: String = thumb_path(id)
	_hero_art.texture = null if thumb_file.is_empty() else load(thumb_file) as Texture2D
	_hero_art.modulate = Color.WHITE if open else Color(0.45, 0.45, 0.48)  # a locked event's art sits back, as on its card
	# First what the player decides on: the brief, what a win pays, the stars and the best time. The table that the line
	# under the name already sums up (mode, laps, rivals) follows below the fold.
	if not open:
		_d_body.add_child(_note(lock_reason(id), MSTheme.WARNING))
	if I18n.has_key("event.%s.brief" % id):
		_d_body.add_child(_note(I18n.t("event.%s.brief" % id), MSTheme.TITANIUM))
	_d_body.add_child(_rule())
	if bool(ev.get("pursuit", false)):
		var goal: String = I18n.t("pursuit.goal.escape")
		if ev.has("survive_s"):
			var secs: int = int(ev["survive_s"])
			goal = I18n.t("pursuit.goal.survive") % [secs / 60, secs % 60]
		_stat_row(_d_body, I18n.t("career.goal_label"), _value(goal))
	var reward: Dictionary = EventCatalog.win_rewards(id)
	reward["cash"] = GameState.win_cash(id)  # the pacing rule: slower than the multiplier, 40 percent on a 3-star replay
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 3))
	for part: Array in [[RaceHUD.money(int(reward["cash"])), MSTheme.GOLD], ["%s %s" % [RaceHUD.group_int(int(reward["rep"])), I18n.t("results.reward_rep")], MSTheme.TEXT]]:
		var fig: Label = _value(part[0], part[1])
		fig.add_theme_font_size_override("font_size", MSTheme.px(REWARD_PX if part[1] == MSTheme.GOLD else VAL_PX))
		pair.add_child(fig)
	_stat_row(_d_body, I18n.t("event.win_reward"), pair)
	if GameState.event_stars(id) >= GameState.MAX_STARS:
		_d_body.add_child(_note(I18n.t("event.replay_pay"), MSTheme.MUTED))  # "REPLAY PAYS 40%": the cash above is already the replay rate
	var pips := Pips.make(GameState.MAX_STARS, MSTheme.px(DETAIL_STAR_R), MSTheme.px(DETAIL_STAR_R * 2.4), MSTheme.GOLD)
	pips.earned = GameState.event_stars(id)
	_stat_row(_d_body, I18n.t("event.stars"), pips)
	if not EventCatalog.is_time_event(id) and not EventCatalog.is_score_event(id) and not bool(ev.get("pursuit", false)) and EventCatalog.mode_of(id) != RaceConfig.MODE_ELIMINATION:
		_d_body.add_child(_note(I18n.t("career.star_rule"), MSTheme.MUTED))  # the 3-star rule in one line
	var best: float = GameState.best_time(id)
	if best > 0.0:
		_stat_row(_d_body, I18n.t("event.best"), _value(RaceHUD.fmt_time(best)))
	_d_body.add_child(_rule())
	var ch: int = EventCatalog.chapter_of(id)
	if ch > 0 and EventCatalog.chapter_of(EventCatalog.previous_id(id)) != ch:  # first race of its chapter
		_d_body.add_child(_note(I18n.t("chapter.%d.intro" % ch), MSTheme.MUTED))
	if ch > 0:
		_stat_row(_d_body, I18n.t("career.chapter_label"), _value(I18n.t(EventCatalog.chapter_name_key(ch))))
		if chapter_owned(ch):
			_d_body.add_child(_note(I18n.t("garage.chip_owned"), MSTheme.GOLD))
	var district: int = DistrictCatalog.of_boss(id)
	if district > 0:  # the boss race of a district: who holds it and what a win takes
		_stat_row(_d_body, I18n.t("career.crew_label"), _value(I18n.t(DistrictCatalog.crew_key(district))))
		var setup: Dictionary = DistrictCatalog.boss_setup(id)
		var leader: String = I18n.t(DistrictCatalog.leader_key(district))
		_stat_row(_d_body, I18n.t("career.leader_label"), _value(leader if setup.is_empty() else "%s · %s" % [leader, RecordsScreen.car_name(str(setup["car"]))]))
		_stat_row(_d_body, I18n.t("career.prize_label"), _value(DistrictMap.reward_text(district), MSTheme.GOLD))
	_stat_row(_d_body, I18n.t("career.mode_label"), _value(I18n.t(mode_key(id))))
	if EventCatalog.mode_of(id) == RaceConfig.MODE_DRIFT:
		_stat_row(_d_body, I18n.t("event.time_limit"), _value(I18n.t("event.time_limit_value") % int(ev["time_limit"])))
	else:
		_stat_row(_d_body, I18n.t("event.laps"), _value(str(ev["laps"])))
	var rivals: int = (ev["skills"] as Array).size()
	if rivals > 0:
		_stat_row(_d_body, I18n.t("event.rivals"), _value(str(rivals)))
		_stat_row(_d_body, I18n.t("event.ai"), _value(I18n.t("event.level_%d" % int(ev["level"]))))
	_stat_row(_d_body, I18n.t("career.tod_label"), _value(I18n.t("tod.%s" % str(ev.get("tod", "night")))))
	_d_body.add_child(_rule())
	_d_body.add_child(_label(I18n.t("career.rules_label"), "tracked", CAPTION_PX, MSTheme.MUTED))
	for line: String in _rule_lines(id):
		_d_body.add_child(_note(line, MSTheme.TITANIUM))
	if free:
		_d_body.add_child(_rule())
		_d_body.add_child(_note(I18n.t("career.free_note"), MSTheme.MUTED))


func _fit_meta() -> void:
	_d_meta.text = fit_parts(_d_meta_full, _d_meta.get_theme_font("font"), _d_meta.get_theme_font_size("font_size"), _d_meta.size.x)


func _rule_lines(id: String) -> Array[String]:
	var ev: Dictionary = EventCatalog.find(id)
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
	elif EventCatalog.mode_of(id) == RaceConfig.MODE_ELIMINATION:
		rules = [I18n.t("event.rule_win"), I18n.t("event.rule_podium"), I18n.t("event.rule_elim")]
	else:
		rules = [I18n.t("event.rule_win"), I18n.t("event.rule_podium"), I18n.t("event.rule_finish")]
	return rules


func _value(text: String, col: Color = MSTheme.TEXT) -> Label:
	var l: Label = MSTheme.make_label(text, "digits", MSTheme.px(VAL_PX), col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


func _stat_row(parent: Container, caption: String, value: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(MSTheme.GRID_PX * 2))
	var cap: Label = _label(caption, "tracked", CAPTION_PX, MSTheme.MUTED)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(cap)
	h.add_child(value)
	parent.add_child(h)


func _note(text: String, col: Color) -> Label:
	var l: Label = MSTheme.make_label(text, "bold", MSTheme.px(RULE_PX), col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = MSTheme.BORDER
	r.custom_minimum_size = Vector2(0.0, 1.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		_refresh_text()


## Keyboard and pad focus picks the card. A finger or mouse press gives it a hidden focus only and picks on release, so
## a drag that starts on a card scrolls the list instead of selecting (UX-02).
func _on_row_focus(index: int) -> void:
	if _row_btns[index].has_focus(true):
		select(index)


func _on_row_pressed(index: int) -> void:
	select(index)
	UiSounds.click()
	if not _start_btn.disabled:
		_start_btn.grab_focus()


func _on_back() -> void:
	Router.goto(MENU_SCENE)


## Up/down move through the cards of the district, left/right switch district while a card has focus.
func _input(event: InputEvent) -> void:
	if _free_panel != null:
		return
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus == null:
		return
	var i: int = _row_btns.find(focus)
	if i < 0:
		return
	var ids: Array = _district_ids[_district]
	if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		var p: int = ids.find(i) + (1 if event.is_action_pressed("ui_down") else -1)
		if p < 0 or p >= ids.size():
			return
		select(int(ids[p]))
		_row_btns[_sel].grab_focus()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step: int = 1 if event.is_action_pressed("ui_right") else -1
		_set_district(posmod(_district + step, DISTRICT_COUNT))
		_row_btns[_sel].grab_focus()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _free_panel != null:
		return  # the panel handles cancel itself
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()

