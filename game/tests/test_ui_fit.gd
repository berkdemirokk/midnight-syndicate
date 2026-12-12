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
