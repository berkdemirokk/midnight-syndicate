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


func test_grid_order_and_partial_online_updates() -> void:
	var hud := add(RaceHUD.new()) as RaceHUD
	var car := ArcadeCar.new()
	hud._car = car
	var mine := {"car": car, "name": "Driver", "place": 2, "distance": 0.0}
	var rival := {"car": null, "name": "Ada", "place": 1, "distance": 0.0}
	var grid := [mine, rival]
	hud.set_online_rows(grid)
	hud._refresh_leaderboard()
	check(grid[0] == mine and hud._me_row == 1, "sort by starting slot without changing the incoming packet")
	check(hud._lb_gap[0].text == I18n.decimal(0.0, 2) and hud._lb_gap[1].text == hud._lb_gap[0].text, "equal distances have no false behind warning")
	check(hud._chaser_row == -1, "tied cars have no warning marker")
	hud.set_online_rows([rival, mine, {"car": null, "name": "Ece", "place": 3, "distance": -0.25}, {"car": null, "name": "Efe", "place": 4, "distance": -0.5}])
	hud._refresh_leaderboard()
	check(hud._lb_gap[2].color == MSTheme.DANGER and hud._lb_gap[3].color == MSTheme.PEARL, "only nearest chaser gets the warning")
	check(hud._chaser_row == 2, "a single shape identifies the same chaser as the warning color")
	hud.set_online_rows(grid)
	hud._refresh_leaderboard()
	check(hud._chaser_row == -1, "the marker clears when the chaser leaves")
	hud.set_online_rows([rival])
	hud._refresh_leaderboard()
	check(hud._me_row == 1 and hud._online_place() == 2, "missing local row cannot turn a rival into the player")
	hud._map_start = 0.125
	rival["distance"] = 1.25 * hud._track_length()
	hud.set_online_rows(grid)
	check(hud._minimap.dot_count() == 2 and hud._minimap.dot_shown(1), "remote car appears on the map and progress strip")
	check(is_equal_approx(hud._minimap.dot_progress(1), 0.375), "second lap wraps at the track finish offset")
	rival["distance"] = -0.25 * hud._track_length()
	hud.set_online_rows(grid)
	check(is_equal_approx(hud._minimap.dot_progress(1), 0.875), "negative grid distance wraps backwards")
	hud.set_online_rows([])
	check(hud._minimap.dot_count() == 1, "online dots are removed on disconnect")
	check(hud._online_rows.is_empty(), "explicit clear still returns to local standings")
	hud._car = null
	await cleanup([hud, car])


func test_online_rear_warning_clears_on_disconnect() -> void:
	var hud := add(RaceHUD.new()) as RaceHUD
	var player := add(ArcadeCar.new()) as ArcadeCar
	var rival := add(ArcadeCar.new()) as ArcadeCar
	var race := RaceManager.new()
	race.state = RaceManager.State.RACING
	hud._race = race
	hud._car = player
	player.speed_kmh = 80.0
	rival.speed_kmh = 90.0
	rival.position = Vector3(-2.0, 0.0, 5.0)
	hud.set_online_rows([{"car": player, "place": 1, "distance": 5.0}, {"car": rival, "place": 2, "distance": 0.0}])
	hud._refresh_rear(0.5)
	check(hud._rear_a > 0.9 and hud._rear_side < 0.0, "remote car closing on the left triggers a warning")
	hud.remove_online_car(rival)
	hud._refresh_rear(0.5)
	check(hud._rear_a < 0.03 and hud._minimap.dot_count() == 1, "departed car leaves no warning or map dot")
	hud._race = null
	hud._car = null
	await cleanup([hud, player, rival, race])
