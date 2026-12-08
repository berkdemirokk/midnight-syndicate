extends "res://tests/test_case.gd"
## Wave 6 UI: the restrained race HUD (small gauges, nothing over the car's lane, speed and minimap above the thumb
## zones), the lira wallet and car prices in the Turkish garage, "Sahip" on an owned car next to the selected one, and the
## settings gear (no fake notification bell).

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://test_ui_hud_w6_save.json"
const OWNED: String = "atmaca_modified"
const PHONE_SIZES: Array[Vector2] = [Vector2(2796, 1290), Vector2(1334, 750), Vector2(2732, 2048)]


func _open_temp_profile() -> Dictionary:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true), "lang": Settings.language}
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 18000
	return old


func _restore(old: Dictionary) -> void:
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	Settings.language = str(old["lang"])
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))


## The gauges are small: the minimap and the speed ring are each under a fifth (desktop) or a quarter (phone, bigger type scale) of the screen height.
func test_gauges_are_restrained() -> void:
	for phone: bool in [false, true]:
		MSTheme.set_phone(phone)
		var vp: Vector2 = Vector2(2340.0, 1080.0)
		var boxes: Dictionary = RaceHUD.gauge_boxes(vp, phone)
		for key: String in ["minimap", "speed"]:
			var r: Rect2 = boxes[key]
			# phone 0.3: the 2026-12-08 UI pass grew the speed dial to read at a glance at 200+ km/h (docs/ui/UI_SYSTEM.md)
			check(r.size.y <= vp.y * (0.3 if phone else 0.2), "%s %s gauge is %d px tall of %d" % ["phone" if phone else "desktop", key, int(r.size.y), int(vp.y)])
		for key: String in boxes:
			check(Rect2(Vector2.ZERO, vp).encloses(boxes[key] as Rect2), "%s gauge leaves the screen" % key)
	MSTheme.set_phone(false)


## Speed, gear and the nitro disc fit inside their ring plate, and the gear box sits in the arc's gap under the speed.
func test_speed_cluster_geometry() -> void:
	check(RaceHUD.GEAR_DY + RaceHUD.GEAR_BOX_H * 0.5 <= RaceHUD.TACH_PLATE_R, "the gear box ends inside the ring plate")
	check(Vector2(RaceHUD.GEAR_BOX_W * 0.5, RaceHUD.GEAR_DY + RaceHUD.GEAR_BOX_H * 0.5).length() <= RaceHUD.TACH_PLATE_R, "the gear box corner ends inside the ring plate")
	check(RaceHUD.GEAR_DY - RaceHUD.GEAR_BOX_H * 0.5 > RaceHUD.UNIT_DY + float(RaceHUD.SMALL_PX), "the gear box starts below the unit caption")
	check(RaceHUD.TACH_R < RaceHUD.TACH_PLATE_R, "the arc sits inside the plate")


func test_lira_wallet_and_prices_in_turkish() -> void:
	var old: Dictionary = _open_temp_profile()
	Settings.language = "tr"
	var g: Variant = add((load(GARAGE) as PackedScene).instantiate())
	await frames(3)
	var hud: GarageHud = g.get_hud()
	var cash: Label = hud.find_child("Cash", true, false).get_child(1) as Label
	check(cash.text == "₺18.000", "the wallet shows ₺18.000, got %s" % cash.text)
	check(not cash.text.contains("$"), "no dollar mark in the Turkish wallet")
	check(GameState.get_cash() == 18000, "the amount behind the display is unchanged")
	Settings.language = "en"
	g.get_hud().apply_language()
	check(RaceHUD.money(18000) == "$18 000", "English keeps the dollar mark")
	await cleanup([g])
	_restore(old)


func test_owned_car_says_sahip_and_the_selected_one_says_secili() -> void:
	var old: Dictionary = _open_temp_profile()
	Settings.language = "tr"
	GameState.buy_car(OWNED, 0)
	var g: Variant = add((load(GARAGE) as PackedScene).instantiate())
	await frames(3)
	var hud: GarageHud = g.get_hud()
	var selected: String = GameState.get_selected_car()
	check(selected != OWNED and GameState.has_car(OWNED), "the starter stays selected while a second car is owned")
	var st: Array = hud._card_status(selected)
	check(str(st[0]) == "Seçili" and bool(st[2]), "the selected car says Seçili with a tick, got %s" % str(st))
	var ow: Array = hud._card_status(OWNED)
	check(str(ow[0]) == "Sahip" and bool(ow[2]), "an owned car says Sahip with a tick, got %s" % str(ow))
	check((ow[1] as Color) != (st[1] as Color), "owned and selected read in different colours")
	var other: String = ""
	for id: String in CarCatalog.available_ids():
		if not GameState.has_car(id):
			other = id
			break
	if other != "":
		check(not bool(hud._card_status(other)[2]), "a car that is not owned has no tick")
	var lab: Label = (hud._cards[OWNED] as Dictionary)["state"]
	check(lab.text == "Sahip", "the collection card shows Sahip, got %s" % lab.text)
	await cleanup([g])
	_restore(old)


func test_settings_gear_opens_the_settings_screen_and_there_is_no_bell() -> void:
	for phone: bool in [false, true]:
		MSTheme.set_phone(phone)
		var old: Dictionary = _open_temp_profile()
		var g: Variant = add((load(GARAGE) as PackedScene).instantiate())
		await frames(3)
		var hud: GarageHud = g.get_hud()
		var gear: Button = hud.find_child("SettingsButton", true, false) as Button
		check(gear != null, "the garage top bar has a settings button")
		if gear != null:
			check(gear.size.x >= MSTheme.button_h() and gear.size.y >= MSTheme.button_h(), "the settings button is a full touch target, got %s" % gear.size)
			gear.pressed.emit()
			await frames(2)
			check(hud.find_children("*", "SettingsMenu", true, false).size() == 1, "the gear opens one settings screen")
			gear.pressed.emit()
			await frames(1)
			check(hud.find_children("*", "SettingsMenu", true, false).size() == 1, "a second press does not stack another screen")
			var menu: SettingsMenu = hud.find_children("*", "SettingsMenu", true, false)[0] as SettingsMenu
			check(menu.overlay, "the settings screen opens as an overlay, so BACK returns to the garage")
		check(hud.find_child("NotificationButton", true, false) == null and hud.find_child("Bell", true, false) == null, "no notification bell: the game has no notification system")
		await cleanup([g])
		_restore(old)
	MSTheme.set_phone(false)


## Phone: the minimap sits in the top half (a narrow 1920 canvas: under the standings card), out of the left thumb's reach, and clear of the top-centre lap strip.
func test_phone_minimap_out_of_thumb_zone() -> void:
	MSTheme.set_phone(true)
	for vp: Vector2 in [Vector2(2340.0, 1080.0), Vector2(1920.0, 1080.0)]:
		var mm: Rect2 = RaceHUD.gauge_boxes(vp, true)["minimap"]
		check(vp.x < 2000.0 or mm.end.y <= vp.y * 0.5, "minimap ends at %d of %d px on a %dx%d screen" % [int(mm.end.y), int(vp.y), int(vp.x), int(vp.y)])
		check(mm.end.y < TouchControls.thumb_top(vp), "minimap reaches the thumb zones on %d px" % int(vp.x))
	MSTheme.set_phone(false)
