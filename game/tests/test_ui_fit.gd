extends "res://tests/test_case.gd"
## Career screen and city map must fit the viewport on every phone size and on desktop (the audit found the phone
## layout wider than a 1334x750 screen: the top-right button and the card buttons were cut off).

const Fit = preload("res://tests/helpers/ui_fit.gd")
const SCREENS: Dictionary = {
	"event_select": "res://ui/menus/event_select.tscn",
	"district_map": "res://ui/menus/district_map.tscn",
	"main_menu": "res://ui/menus/main_menu.tscn",
	"settings": "res://ui/menus/settings_menu.tscn",
	"pause": "res://ui/menus/pause_menu.tscn",
	"results": "res://ui/menus/results_screen.tscn",
}
const PROFILE: String = "user://test_ui_fit_profile.json"

var _saved_path: String = ""
var _saved_lang: String = "en"
var _saved_autosave: bool = true


func _begin() -> void:
	_saved_path = GameState.save_path
	_saved_lang = Settings.language
	_saved_autosave = Settings.autosave
	Settings.autosave = false
	GameState.open_profile(PROFILE)
	GameState.reset_profile()


func _end() -> void:
	for p: String in [PROFILE, PROFILE + ".bak", PROFILE + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.open_profile(_saved_path)
	Settings.set_language(_saved_lang)
	Settings.autosave = _saved_autosave
	MSTheme.set_phone(false)


func _fit(screen: String, phone: bool, lang: String, size: Vector2i) -> Array[String]:
	Settings.set_language(lang)
	MSTheme.set_phone(phone)
	var node: Control = (load(SCREENS[screen]) as PackedScene).instantiate() as Control
	if node is DistrictMap:
		(node as DistrictMap).nav = func(_p: String, _q: Dictionary = {}) -> void: pass
	var sv: SubViewport = Fit.host(tree, node, size)
	await frames(4)
	if node is PauseMenu:
		node.visible = true  # not pause(): that would freeze the test tree
	elif node is ResultsScreen:
		var res: ResultsScreen = node as ResultsScreen
		res.set_event_id("ortakoy_night")
		res.show_results([{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0, "is_player": true}], {"cash": 13200, "rep": 150, "stars": 3, "xp": 150, "level": 2, "level_up": true})
		res.visible = true
		await frames(4)
	var out: Array[String] = Fit.problems(node, size, phone)
	sv.queue_free()
	await frames(1)
	return out


func test_screens_fit_every_viewport() -> void:
	_begin()
	for screen: String in SCREENS:
		for phone: bool in [true, false]:
			for lang: String in ["en", "tr"]:
				for size: Vector2i in Fit.SIZES:
					var bad: Array[String] = await _fit(screen, phone, lang, size)
					var tag: String = "%s %s %s %s" % [screen, "phone" if phone else "desktop", lang, size]
					check(bad.is_empty(), "%s: %s" % [tag, "; ".join(bad.slice(0, 4))])
	_end()


## Phone garage: every page keeps its controls on screen and every visible button at the 44 pt floor (back, swatches,
## tabs, RACE). The garage root is a Node3D, so it is hosted by hand and its HUD layer is probed.
func test_phone_garage_pages_fit() -> void:
	_begin()
	for size: Vector2i in Fit.SIZES:
		for lang: String in ["en", "tr"]:
			Settings.set_language(lang)
			MSTheme.set_phone(true)
			var sv := SubViewport.new()
			sv.size = size
			tree.root.add_child(sv)
			var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
			sv.add_child(g)
			await frames(4)
			for page: String in ["paint", "rims", "upgrades"]:
				g.get_hud().set_active_page(page)
				await frames(3)
				var bad: Array[String] = Fit.problems(g.get_hud(), size, true)
				check(bad.is_empty(), "garage %s phone %s %s: %s" % [page, lang, size, "; ".join(bad.slice(0, 4))])
				var views: Control = g.get_hud().find_child("Views", true, false)
				var panel: Control = g.get_hud().find_child("Panel", true, false)
				var bar: Control = g.get_hud().find_child("TopBar", true, false)
				var wallet: Control = g.get_hud().find_child("WalletPlate", true, false)
				var gear: Control = g.get_hud().find_child("SettingsPlate", true, false)
				check(views.get_global_rect().end.x <= wallet.get_global_rect().position.x, "garage %s phone %s %s: view labels run under the wallet (%.0f > %.0f)" % [page, lang, size, views.get_global_rect().end.x, wallet.get_global_rect().position.x])
				check(gear != null and gear.get_global_rect().end.x <= float(size.x), "garage %s phone %s %s: the settings gear is off screen" % [page, lang, size])
				check(panel.get_global_rect().position.y >= bar.get_global_rect().end.y - 1.0, "garage %s phone %s %s: the sub-screen list runs under the top bar" % [page, lang, size])
			for view: String in ["front", "side", "rear34", "overview"]:  # the camera tabs are 88 px touch targets, not bare text
				var vb: Button = g.get_hud().get_view_button(view)
				check(vb.size.x >= float(MSTheme.px(88)) - 1.0 and vb.size.y >= float(MSTheme.px(88)) - 1.0, "garage phone %s %s: camera tab %s is %s, under the 88 px target" % [lang, size, view, vb.size])
			var scroll: ScrollContainer = g.get_hud().find_child("Cards", true, false).get_parent() as ScrollContainer
			var edge: float = scroll.get_global_rect().end.x
			for id: String in g.get_hud().get_strip_ids():  # whole cards only: no visible card is cut by the arrow button
				var r: Rect2 = g.get_hud().get_strip_button(id).get_global_rect()
				check(r.end.x <= edge + 4.0 or r.position.x >= edge - 1.0, "garage phone %s %s: card %s is cut at the strip edge (%.0f-%.0f, edge %.0f)" % [lang, size, id, r.position.x, r.end.x, edge])
			sv.queue_free()
			await frames(1)
	_end()


## Directive #016 audit: every critical screen at the four shipped sizes in all four languages has no clipped Label or
## Button text, no enabled button outside the safe rect, and no touch target under 44 pt (124 px at the 1080 px base on a phone or tablet, 44 px on desktop; the iPad is a mobile build).
## [viewport in the 1080 px base canvas the stretch gives a device (canvas_items, expand), phone profile, touch floor, notch]:
## 1334x750 -> 1920x1080, 2556x1179 -> 2341x1080 with the notch and home bar, 1920x1080 desktop, 2048x1536 iPad -> 1920x1440.
const AUDIT_SIZES: Array = [[Vector2i(1920, 1080), true, 124.0, false], [Vector2i(2341, 1080), true, 124.0, true], [Vector2i(1920, 1080), false, 44.0, false], [Vector2i(1920, 1440), true, 124.0, false]]
const NOTCH: Vector4 = Vector4(162.0, 0.0, 162.0, 58.0)  ## 177/177/63 window px of the 2556x1179 notch, at the 1080/1179 canvas scale
const GARAGE_SCREENS: Array[String] = ["garage", "collection", "modify", "upgrades", "paint", "rims", "purchase"]
var _audit_log: Array[String] = []


func _audit_node(node: Node, tag: String, size: Vector2i, touch: float) -> void:
	var ins: Vector4 = MSTheme.safe_insets()
	var safe := Rect2(Vector2(ins.x, ins.y), Vector2(size) - Vector2(ins.x + ins.z, ins.y + ins.w))
	var res: Dictionary = Fit.audit(node, safe, touch)
	for k: String in ["text", "safe", "touch"]:
		for line: String in (res[k] as Array).slice(0, 5):
			_audit_log.append("%s [%s] %s" % [tag, k, line])


func test_audit_every_critical_screen() -> void:
	_begin()
	_audit_log.clear()
	for spec: Array in AUDIT_SIZES:
		var size: Vector2i = spec[0]
		MSTheme.set_phone(spec[1])
		MSTheme.safe_override = NOTCH if spec[3] else Vector4.ZERO
		for lang: String in ["tr", "en", "es", "ca"]:
			Settings.set_language(lang)
			for screen: String in ["main_menu", "pause", "results"]:
				var node: Control = (load(SCREENS[screen]) as PackedScene).instantiate() as Control
				var sv: SubViewport = Fit.host(tree, node, size)
				await frames(4)
				if node is PauseMenu:
					node.visible = true
				elif node is ResultsScreen:
					var res: ResultsScreen = node as ResultsScreen
					res.set_event_id("ortakoy_night")
					res.show_results([{"name": "A", "position": 1, "total_time": 70.0, "best_lap": 20.0, "is_player": true}], {"cash": 13200, "rep": 150, "stars": 3, "xp": 150, "level": 2, "level_up": true})
					res.visible = true
					await frames(4)
				_audit_node(node, "%s %s %s%s" % [screen, lang, size, " phone" if spec[1] else " desktop"], size, float(spec[2]))
				sv.queue_free()
				await frames(1)
			var sv_h := SubViewport.new()  # the race HUD over a mock race
			sv_h.size = size
			sv_h.disable_3d = true
			tree.root.add_child(sv_h)
			var race = load("res://devtools/scenarios/ui_mock_race.gd").new()
			var car := ArcadeCar.new()
			race.rivals.append(car)
			race.fake_progress[car.get_instance_id()] = 0.4
			race.fake_cars = 6
			race.fake_position = 12
			race.fake_lap = 2
			race.total_laps = 3
			race.fake_best = 62.4
			race.fake_lap_time = 31.0
			var hud_r: RaceHUD = (load("res://ui/hud/race_hud.tscn") as PackedScene).instantiate() as RaceHUD
			sv_h.add_child(hud_r)
			await frames(2)
			race.bind_preview(hud_r, car)
			car.speed_kmh = 187.0
			await frames(4)
			_audit_node(hud_r, "race_hud %s %s%s" % [lang, size, " phone" if spec[1] else " desktop"], size, float(spec[2]))
			sv_h.queue_free()
			await frames(1)
			var sv2 := SubViewport.new()
			sv2.size = size
			tree.root.add_child(sv2)
			var g: Node3D = (load("res://ui/garage/garage.tscn") as PackedScene).instantiate() as Node3D
			sv2.add_child(g)
			await frames(4)
			var hud: GarageHud = g.get_hud()
			for gs: String in GARAGE_SCREENS:
				if gs == "purchase":
					for i: int in 12:  # stand on a car the player does not own
						if not bool(hud._state.get("owned", true)):
							break
						g.step_car(1)
						await frames(3)
				hud.go_screen(gs, false)
				await frames(3)
				_audit_node(hud, "garage/%s %s %s%s" % [gs, lang, size, " phone" if spec[1] else " desktop"], size, float(spec[2]))
			sv2.queue_free()
			await frames(1)
	MSTheme.safe_override = Vector4.ZERO
	_end()
	for line: String in _audit_log:
		print("AUDIT ", line)
	check(_audit_log.is_empty(), "%d UI audit violations (first: %s)" % [_audit_log.size(), "; ".join(_audit_log.slice(0, 3))])


## UI audit 2026-12-14: a long title shrinks to the width its container gives it (MAPA DE LA CIUDAD beside the level chip),
## and the settings dropdown arrow is a real glyph, not the engine's 8 px default.
func test_fit_label_shrinks_and_dropdown_arrow_is_visible() -> void:
	MSTheme.set_phone(false)
	var host := Control.new()
	host.size = Vector2(300.0, 100.0)
	add(host)
	var lab: Label = MSTheme.make_label("MAPA DE LA CIUDAD DEL MUNDO", "slant", 64, MSTheme.TEXT, false, true)
	lab.clip_text = true
	lab.size = Vector2(300.0, 80.0)
	host.add_child(lab)
	lab.size = Vector2(300.0, 80.0)
	await frames(3)
	var px: int = lab.get_theme_font_size("font_size")
	check(px < 64, "the long title shrank (%d px)" % px)
	check(px >= int(64.0 * 0.55), "the title keeps its floor (%d px)" % px)
	var w: float = lab.get_theme_font("font").get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	check(w <= 300.0 or px <= int(64.0 * 0.55) + 1, "the shrunk title fits (%.0f px of 300)" % w)
	var arrow: Texture2D = MSTheme.build().get_icon("arrow", "OptionButton")
	check(arrow != null and arrow.get_width() >= 16, "the dropdown arrow is drawn at a readable size")
	await cleanup([host])


func test_manual_line_breaks_measure_the_widest_line() -> void:
	var host := Control.new()
	add(host)
	var label := Label.new()
	label.clip_text = true
	host.add_child(label)
	label.text = "480 HP\n1320 kg"
	var width := label.get_theme_font("font").get_string_size("1320 kg", HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	label.size = Vector2(ceilf(width), 100)
	var safe := Rect2(0, 0, 500, 500)
	check(Fit.audit(host, safe, 0)["text"].is_empty(), "each line fits independently")
	label.text += " extra"
	check(Fit.audit(host, safe, 0)["text"].size() == 1, "a long second line still fails")
	await cleanup([host])
