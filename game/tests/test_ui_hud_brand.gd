extends "res://tests/test_case.gd"
## HUD brand pass: the race HUD and the touch layer draw only brand tokens (no cyan, violet or magenta), the speed and
## the position read in the display face, the phone touch targets keep their size, and the pursuit HUD builds with its
## banner in the right colour on desktop and phone.

const MOCK_RACE: String = "res://devtools/scenarios/ui_mock_race.gd"
const TOUCH_PATH: String = "res://vehicles/touch/touch_controls.tscn"
const PHONE_VP: Vector2 = Vector2(2532.0, 1170.0)
const DESKTOP_VP: Vector2 = Vector2(1920.0, 1080.0)

var _saved_language: String = "en"
var _saved_autosave: bool = true


func _begin(phone: bool) -> void:
	_saved_autosave = Settings.autosave
	_saved_language = Settings.language
	Settings.autosave = false
	Settings.set_language("en")
	MSTheme.set_phone(phone)


func _end() -> void:
	MSTheme.set_phone(false)
	Settings.set_language(_saved_language)
	Settings.autosave = _saved_autosave


## Colours a HUD text may use: the brand tokens only.
func _brand_colours() -> Array[Color]:
	return [MSTheme.PEARL, MSTheme.TITANIUM, MSTheme.STEEL, MSTheme.RED, MSTheme.DANGER, MSTheme.GO, MSTheme.GOLD]


func _is_brand(c: Color, palette: Array[Color]) -> bool:
	for p: Color in palette:
		if c.is_equal_approx(p):
			return true
	return false


func _check_hud_brand(hud: RaceHUD, label: String) -> void:
	var texts: Array = hud.get("_texts")
	var palette: Array[Color] = _brand_colours()
	check(texts.size() > 20, "%s: HUD builds its texts (%d)" % [label, texts.size()])
	for t: HudText in texts:
		check(_is_brand(t.color, palette), "%s: text %s uses a colour outside the brand palette %s" % [label, t.text, t.color])
	var speed: HudText = hud.get("_speed_label")
	check(speed.get("_font") == MSTheme.font("display"), "%s: speed is not in the display face" % label)
	var pos: HudText = hud.get("_pos_num")
	check(pos.get("_font") == MSTheme.font("display"), "%s: position is not in the display face" % label)


func test_race_hud_is_brand_on_desktop_and_phone() -> void:
	for phone: bool in [false, true]:
		_begin(phone)
		var race = load(MOCK_RACE).new()
		var car := ArcadeCar.new()
		race.rivals.append(car)
		var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
		await frames(2)
		hud.bind(car, race, null)
		car.speed_kmh = 187.4
		car.gear = 4
		car.rpm_norm = 0.92
		car.nitro_amount = 1.0
		car.nitro_active = true
		car.is_drifting = true
		car.drift_score = 1240.0
		car.drift_started.emit()
		await frames(3)
		_check_hud_brand(hud, "phone" if phone else "desktop")
		check(hud.get_readout().get("speed", "") == "187", "speed readout changed by the brand pass")
		check(hud.get_readout().get("drift_visible", false) == true, "drift popup not shown in the brand pass")
		await cleanup([hud, car, race])
		_end()


func test_minimap_and_gauges_use_brand_tokens() -> void:
	check(MiniMap.ARROW_COL.is_equal_approx(MSTheme.RED), "minimap player arrow is not racing red")
	check(MiniMap.RIVAL_COL.is_equal_approx(MSTheme.PEARL), "minimap rival dots are not pearl")
	check(SpeedGauge.REDLINE_COL.r > SpeedGauge.REDLINE_COL.b, "redline band is not red-shifted")
	check(SpeedGauge.TRACK_COL.is_equal_approx(MSTheme.GRAPHITE_3.lerp(MSTheme.TITANIUM, 0.18)), "speed track is not titanium over graphite")


func test_minimap_arrow_sits_on_the_loop_at_the_player() -> void:
	var m := MiniMap.new()
	m.set_track(PackedVector2Array([Vector2(0.0, 0.0), Vector2(100.0, 0.0), Vector2(100.0, 100.0), Vector2(0.0, 100.0)]))
	m.set_dot_count(2)
	m.set_dot(1, 0.9, false)
	check(m.player_offset() == Vector2.ZERO, "without a player the arrow stays in the middle")
	m.set_dot(0, 0.125, true)
	check(m.player_offset().is_equal_approx(m._turn(m._point_at(0.125))), "the arrow is not at the player's place on the loop")
	check(m.player_offset().length() > m.radius_px * 0.3, "the arrow floats in the middle of the loop")


func test_alone_on_the_road_there_is_no_place_and_no_table() -> void:
	_begin(false)
	for rivals: int in [0, 1]:
		var race = load(MOCK_RACE).new()
		var car := ArcadeCar.new()
		var other := ArcadeCar.new()
		race.fake_cars = 1 + rivals
		if rivals == 1:
			race.rivals.append(other)
		var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
		await frames(2)
		hud.bind(car, race, null)
		await frames(3)
		var shown: bool = (hud.get("_pos_num") as HudText).visible and (hud.get("_pos_total") as HudText).visible
		check(shown == (rivals == 1), "%d rivals: place shown %s" % [rivals, shown])
		check((hud.get("_lb_name") as Array)[0].visible == (rivals == 1), "%d rivals: standings row shown wrongly" % rivals)
		await cleanup([hud, car, other, race])
	_end()


func test_touch_targets_keep_phone_size_and_brand_pause() -> void:
	MSTheme.set_phone(true)
	var t: TouchControls = add((load(TOUCH_PATH) as PackedScene).instantiate()) as TouchControls
	t.force_visible = true
	t._layout(PHONE_VP)
	var pause: Rect2 = t.get_pause_rect()
	check(pause.size.x >= MSTheme.button_h() and pause.size.y >= MSTheme.button_h(),
		"pause button %s is smaller than the 44 pt target %s" % [pause.size, MSTheme.button_h()])
	for z: int in [TouchControls.Zone.NITRO, TouchControls.Zone.DRIFT]:
		var r: Rect2 = t.get_zone_rect(z)
		check(r.size.x >= MSTheme.button_h() and r.size.y >= MSTheme.button_h(),
			"touch zone %d %s is smaller than the 44 pt target" % [z, r.size])
	check(t.idle_color.is_equal_approx(MSTheme.tint(MSTheme.GRAPHITE, 0.8)), "touch idle colour is not carbon")  # R8 R4-UI-11: 0.58 let the road show through the pads
	check(t.pressed_color.is_equal_approx(MSTheme.tint(MSTheme.ACCENT, 0.88)), "touch pressed colour is not the brand accent")
	check(t.brake_color.is_equal_approx(MSTheme.tint(MSTheme.RED, 0.88)), "held brake colour is not racing red")
	# the nitro button follows the tank: it redraws on a step of the ring, and on crossing the least charge that fires
	t.set_nitro(0.5, false, 0.15)
	var key: int = t.get("_nitro_key")
	t.set_nitro(0.501, false, 0.15)
	check(int(t.get("_nitro_key")) == key, "a change under one ring step redraws the touch layer")
	for state: Array in [[0.6, false], [0.5, true], [0.1, false]]:
		t.set_nitro(state[0], state[1], 0.15)
		check(int(t.get("_nitro_key")) != key, "nitro %s does not change the button" % [state])
	MSTheme.set_phone(false)
	await cleanup([t])


func test_pursuit_hud_banner_colours_follow_the_outcome() -> void:
	var hud: PursuitHud = add(PursuitHud.new()) as PursuitHud
	await frames(1)
	hud.set_heat(3, 5)
	hud.set_goal("ESCAPE")
	hud.set_gauges(0.5, 0.25, PackedVector2Array([Vector2(2.0, 14.0)]))
	await frames(2)
	hud.set_banner(I18n.t("pursuit.busted"))
	var banner: Label = hud.get("_banner")
	check(banner.get_theme_color("font_color").is_equal_approx(MSTheme.DANGER), "BUSTED banner is not DANGER")
	hud.set_banner(I18n.t("pursuit.escaped") % 500)
	check(banner.get_theme_color("font_color").is_equal_approx(MSTheme.GO), "ESCAPED banner is not GO")
	check(banner.get_theme_font("font") == MSTheme.font("display"), "banner is not in the display face")
	await frames(2)
	await cleanup([hud])


## The track caption is for the start: after CAPTION_HOLD_S the strip alone shows the progress, the standings stay.
func test_track_caption_leaves_after_the_start() -> void:
	_begin(false)
	var race = load(MOCK_RACE).new()
	var car := ArcadeCar.new()
	race.rivals.append(car)
	var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
	await frames(2)
	hud.bind(car, race, null)
	race.race_time = RaceHUD.CAPTION_HOLD_S - 1.0
	await frames(60)
	check((hud.get("_track_label") as HudText).modulate.a > 0.95 and (hud.get("_pct") as HudText).modulate.a > 0.95, "the track caption shows at the start")
	race.race_time = RaceHUD.CAPTION_HOLD_S + 2.0
	await frames(3)
	check((hud.get("_track_label") as HudText).modulate.a < 0.05 and (hud.get("_pct") as HudText).modulate.a < 0.05, "the track caption leaves after the start")
	check((hud.get("_lb_name") as Array)[0].modulate.a > 0.95, "the standings stay")
	await cleanup([hud, car, race])
	_end()


## In a police chase the race HUD clears the places the chase HUD uses. Until 2026-12-14 the track caption and "RACE 0%"
## were printed over the heat and the goal line, and the standings over the radar, below 150 km/h, on every screen.
func test_race_hud_makes_room_for_the_chase() -> void:
	for phone: bool in [false, true]:
		_begin(phone)
		var tag: String = "phone" if phone else "desktop"
		var race = load(MOCK_RACE).new()
		var car := ArcadeCar.new()
		race.rivals.append(car)
		race.fake_lap = 2
		race.total_laps = 3
		race.fake_lap_time = 31.0
		var hud: RaceHUD = add(RaceHUD.new()) as RaceHUD
		var chase: PursuitHud = add(PursuitHud.new()) as PursuitHud
		await frames(2)
		hud.bind(car, race, null)
		car.speed_kmh = 60.0
		await frames(90)
		check(float(hud.get("_sec_a")) > 0.95, "%s: caption and standings show outside a chase" % tag)
		chase.set_heat(1, 5)
		chase.set_goal(I18n.t("pursuit.goal.survive") % [2, 30])
		await frames(90)
		check(float(hud.get("_sec_a")) < 0.05, "%s: caption and standings must go during a chase, opacity %.2f" % [tag, hud.get("_sec_a")])
		var o: float = RaceHUD.frame_origin().y
		var k: float = RaceHUD.hud_scale()
		var clock: HudText = hud.get("_clock")
		var heat: Label = chase.get("_heat")
		var goal: Label = chase.get("_goal")
		check(PursuitHud.RADAR_POS.y >= o + (clock.pos.y + clock.height()) * k, "%s: the radar starts below the lap clock" % tag)
		check(PursuitHud.RADAR_POS.y + PursuitHud.RADAR_RADIUS_PX * 2.0 <= TouchControls.thumb_top(DESKTOP_VP), "%s: the radar ends above the pads" % tag)
		check(heat.position.y >= o + (RaceHUD.STRIP_Y + RaceHUD.STRIP_H) * k, "%s: the heat line starts below the progress strip" % tag)
		check(goal.position.y >= heat.position.y + heat.size.y - 2.0, "%s: the goal line starts below the heat line" % tag)
		check(goal.get_theme_font_size("font_size") >= roundi(22.0 * k), "%s: the goal line is as large as the race HUD captions" % tag)
		chase.clear()
		await frames(90)
		check(float(hud.get("_sec_a")) > 0.95, "%s: caption and standings come back after the chase" % tag)
		await cleanup([hud, chase, car, race])
		_end()
