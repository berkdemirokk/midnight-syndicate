extends "res://tests/test_case.gd"


func test_phone_standings_clear_rear_warning_and_long_rival_names() -> void:
	var lang := Settings.language
	var autosave := Settings.autosave
	var phone := MSTheme.phone
	Settings.autosave = false
	MSTheme.set_phone(true)
	var hud := add(RaceHUD.new()) as RaceHUD
	var car := ArcadeCar.new()
	hud._car = car
	hud.set_online_rows([
		{"car": car, "name": "Driver", "place": 1, "distance": 100.0},
		{"car": null, "name": "WWWWWWW", "place": 2, "distance": 0.0},
		{"car": null, "name": "Ilse", "place": 3, "distance": -2.0},
		{"car": null, "name": "Kade", "place": 4, "distance": -4.0},
	])
	for language in ["tr", "en"]:
		Settings.set_language(language)
		hud._refresh_leaderboard()
		hud._layout_top_left(HudTris.new())
		var rival := hud._lb_name[1]
		var gap := hud._lb_gap[1]
		check(rival.width() > 0 and rival.pos.x + rival.width() + 8.0 <= gap.pos.x, "%s: %s touches %s" % [language, rival.text, gap.text])
		hud._rear_side = -1.0
		hud._rear_a = 1.0
		var tri := HudTris.new()
		hud._paint_rear(RaceHUD.frame_size(Vector2(2340, 1080)), tri)
		check(tri.points.size() == 3, "rear warning remains visible")
		var last := hud._lb_place[3]
		for p: Vector2 in tri.points:
			check(p.y >= last.pos.y + last.height() + 6.0, "warning covers place 4")
	hud._car = null
	MSTheme.set_phone(phone)
	Settings.set_language(lang)
	Settings.autosave = autosave
	await cleanup([hud, car])
