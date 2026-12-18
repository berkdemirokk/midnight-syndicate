extends "res://tests/test_case.gd"
## City map screen and the places that show domination data: district selection and state, RACES opens the career
## screen on the right event, both languages, phone touch targets, the results line for XP and a conquest, and the
## boss card of the career screen.

const PROFILE: String = "user://test_ui_district_map_profile.json"
const MAP: String = "res://ui/menus/district_map.tscn"
const SELECT: String = "res://ui/menus/event_select.tscn"
const RESULTS: String = "res://ui/menus/results_screen.tscn"

var _saved_path: String = ""
var _saved_language: String = "en"
var _saved_autosave: bool = true
var _went: Array = []


func _begin() -> void:
	_saved_path = GameState.save_path
	_saved_language = Settings.language
	_saved_autosave = Settings.autosave
	Settings.autosave = false
	Settings.set_language("en")
	_wipe()
	GameState.open_profile(PROFILE)
	GameState.reset_profile()
	_went.clear()


func _end() -> void:
	_wipe()
	GameState.open_profile(_saved_path)
	Settings.set_language(_saved_language)
	Settings.autosave = _saved_autosave
	MSTheme.set_phone(false)


func _wipe() -> void:
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _map() -> DistrictMap:
	var screen: DistrictMap = (load(MAP) as PackedScene).instantiate() as DistrictMap
	screen.nav = func(path: String, params: Dictionary = {}) -> void: _went.append([path, params])
	return add(screen) as DistrictMap


func _conquer_first() -> void:
	for id: String in DistrictCatalog.qualifiers(1):
		GameState.record_result(id, 70.0, 1)
	GameState.record_result(DistrictCatalog.boss_id(1), 120.0, 1)


func test_map_shows_real_district_state() -> void:
	_begin()
	var screen: DistrictMap = _map()
	await frames(3)
	check(screen.get_selected() == 1, "a new career opens on district 1")
	check(screen.get_status_text() == I18n.t("district.status.contested"), "district 1 is contested: " + screen.get_status_text())
	check(screen.is_go_enabled(), "a contested district can be raced")
	var texts: PackedStringArray = screen.get_detail_texts()
	check(texts.has(I18n.t("district.crew_led") % [I18n.t(DistrictCatalog.crew_key(1)), I18n.t(DistrictCatalog.leader_key(1))]), "crew and leader are named on one line: %s" % str(texts))
	check(texts.has("0 / %d" % DistrictCatalog.qualifiers(1).size()), "qualification progress starts at zero: %s" % str(texts))
	screen.select(2)
	check(screen.get_status_text() == I18n.t("district.status.locked") and not screen.is_go_enabled(), "district 2 is locked and cannot be raced")
	screen.go_to_races()
	check(_went.is_empty(), "RACES does nothing for a locked district")
	_conquer_first()  # profile_changed refreshes the open screen
	check(screen.is_go_enabled(), "the conquest of district 1 opens district 2 on the open screen")
	screen.go_to_races()
	check(_went.size() == 1 and _went[0][0] == DistrictMap.EVENT_SELECT_SCENE and _went[0][1].get("event") == DistrictCatalog.qualifiers(2)[0], "RACES opens the career screen on district 2's first race: %s" % str(_went))
	screen.select(1)
	check(screen.get_status_text() == I18n.t("district.status.owned"), "district 1 reads as owned")
	await cleanup([screen])
	var fresh: DistrictMap = _map()
	await frames(2)
	check(fresh.get_selected() == 2, "the map opens on the first district not owned yet")
	await cleanup([fresh])
	_end()


func test_both_languages_and_phone_targets() -> void:
	_begin()
	_conquer_first()
	for lang: String in ["tr", "en"]:
		Settings.set_language(lang)
		for phone: bool in [false, true]:
			MSTheme.set_phone(phone)
			var screen: DistrictMap = _map()
			await frames(3)
			for l: Node in screen.find_children("*", "Label", true, false):
				var text: String = (l as Label).text
				check(not text.is_empty(), "%s %s: no empty label" % [lang, "phone" if phone else "desktop"])
				check(not text.begins_with("district.") and not text.begins_with("milestone."), "%s: raw key on screen: %s" % [lang, text])
			var map_rect: Rect2 = (screen.find_child("District1", true, false).get_parent() as Control).get_global_rect()
			for d: int in range(1, DistrictCatalog.count() + 1):
				var b: Button = screen.find_child("District%d" % d, true, false) as Button
				check(map_rect.encloses(b.get_global_rect()), "%s: district %d node sits inside the map" % ["phone" if phone else "desktop", d])
				if phone:
					check(b.size.x >= MSTheme.PHONE_BUTTON_H and b.size.y >= MSTheme.PHONE_BUTTON_H, "district %d node is a 44 pt touch target (%s at %s, map %s)" % [d, b.size, b.position, map_rect.size])
			await cleanup([screen])
	_end()


func test_results_show_xp_and_conquest() -> void:
	_begin()
	var screen: ResultsScreen = (load(RESULTS) as PackedScene).instantiate() as ResultsScreen
	add(screen)
	await frames(2)
	var rows: Array[Dictionary] = [{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0, "is_player": true}]
	screen.show_results(rows, {"cash": 10, "rep": 1, "stars": 3, "xp": 120, "level": 2, "level_up": true})
	check(screen.get_xp_text().contains("120") and screen.get_xp_text().contains(I18n.t("results.level_up")), "XP and the level-up show: " + screen.get_xp_text())
	screen.show_results(rows, {"cash": 10, "rep": 1, "stars": 3})
	check(screen.get_xp_text().is_empty(), "no XP line without XP")
	screen.set_event_id(DistrictCatalog.boss_id(1))
	GameState.add_rep(DistrictCatalog.rep_needed(1))
	var won: Dictionary = GameState.record_result(DistrictCatalog.boss_id(1), 120.0, 1)
	screen.show_results(rows, won)
	var sub: String = screen.get_subtitle_text()
	check(sub.contains(I18n.t(DistrictCatalog.name_key(1))), "the conquest names the district: " + sub)
	check(sub.contains(RecordsScreen.car_name(str(DistrictCatalog.find(1)["car"]))), "the conquest names the trophy car: " + sub)
	await cleanup([screen])
	_end()


func test_career_screen_boss_card_and_lock_reason() -> void:
	_begin()
	var boss: String = DistrictCatalog.boss_id(1)
	var screen: EventSelect = add((load(SELECT) as PackedScene).instantiate()) as EventSelect
	await frames(2)
	screen.select(EventCatalog.index_of(boss))
	await frames(1)
	var texts := PackedStringArray()
	for l: Node in screen.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	check(texts.has(I18n.t(DistrictCatalog.crew_key(1))), "the boss card names the crew")
	check(texts.has(DistrictMap.reward_text(1)), "the boss card shows the district prize")
	var reason: String = EventSelect.lock_reason(boss)
	check(reason.contains(I18n.t(DistrictCatalog.leader_key(1))), "a boss short of reputation names its leader: " + reason)
	check(EventSelect.lock_reason("wharf_sprint").contains(I18n.t(EventCatalog.name_key("ortakoy_night"))), "an ordinary lock names the event before it")
	check(screen.find_children("*", "Button", true, false).any(func(b: Node) -> bool: return (b as Button).text == I18n.t("menu.empire")), "the career screen has the CITY MAP button")
	await cleanup([screen])
	_end()


## Rings, names and the 44 pt node buttons never overlap one another and stay inside the map, on phone and desktop, TR
## and EN, on the three layout sizes (D1 2026-12-07: markers 7, 8, 2 and 9 hid GALATA, TAKSIM and NISANTASI).
func test_markers_and_names_do_not_overlap() -> void:
	const Fit = preload("res://tests/helpers/ui_fit.gd")
	_begin()
	for phone: bool in [true, false]:
		MSTheme.set_phone(phone)
		for lang: String in ["tr", "en"]:
			Settings.set_language(lang)
			for size: Vector2i in Fit.SIZES:
				var m: DistrictMap = (load(MAP) as PackedScene).instantiate() as DistrictMap
				m.nav = func(_p: String, _q: Dictionary = {}) -> void: pass
				var sv: SubViewport = Fit.host(tree, m, size)
				await frames(3)
				var panel: Control = m.get("_map")
				var ms: Vector2 = panel.size
				var tag: String = "%s %s %s map %s" % ["phone" if phone else "desktop", lang, size, ms]
				var boxes: Array[Rect2] = []
				var names: Array[String] = []
				var nodes: Array = m.get("_nodes")
				for d: int in range(1, DistrictCatalog.count() + 1):
					var lab: Rect2 = DistrictMap.label_rect(d, ms)
					check(Rect2(Vector2.ZERO, ms).encloses(lab), "%s: name %d %s leaves the map" % [tag, d, lab])
					boxes.append(DistrictMap.ring_rect(d, ms))
					names.append("ring %d" % d)
					boxes.append(lab)
					names.append("name %d" % d)
				for i: int in boxes.size():
					for j: int in range(i + 1, boxes.size()):
						if i / 2 != j / 2:  # a ring and its own name may touch
							check(not boxes[i].intersects(boxes[j]), "%s: %s %s overlaps %s %s" % [tag, names[i], boxes[i], names[j], boxes[j]])
				for i: int in nodes.size():
					for j: int in range(i + 1, nodes.size()):
						var a: Rect2 = (nodes[i] as Control).get_rect()
						var b: Rect2 = (nodes[j] as Control).get_rect()
						check(not a.grow(-2.0).intersects(b.grow(-2.0)), "%s: touch targets of %d and %d overlap" % [tag, i + 1, j + 1])
				sv.queue_free()
				await frames(1)
	MSTheme.set_phone(false)
	_end()


## A map panel with width but no height yet drew the street grid with step 0: an endless loop that filled memory
## (every CI logic runner died inside this file on 2026-12-09). The draw must return.
func test_backdrop_with_zero_height_returns() -> void:
	var c := Control.new()
	c.draw.connect(func() -> void: CityBackdrop.paint(c, Vector2(800.0, 0.0), MSTheme.font("regular")))
	add(c)
	c.queue_redraw()
	await frames(2)
	check(is_instance_valid(c), "zero-height backdrop draw did not return")
	await cleanup([c])
