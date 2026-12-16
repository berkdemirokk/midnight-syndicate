extends "res://devtools/capture_scenario.gd"
## AAA race HUD review: the mock HUD over a dark backdrop in several states, each at 2556x1179 and 1334x750 (phone) and
## 1920x1080 (desktop). States: fast (187 km/h, nitro firing, drift), slow (95 km/h: standings, best lap and delta, full
## tank, place gained), alert (wrong way, banked drift, out line), long (three-digit speed, redline, two-digit place).
## Frames: aaa_<state>_<w>x<h>. --lang=tr|en.

const SCENE: String = "res://ui/hud/race_hud.tscn"
const MockRace = preload("res://devtools/scenarios/ui_mock_race.gd")
const MOCK_TRACK: String = "res://devtools/scenarios/ui_mock_track.gd"
const SIZES: Array[Vector3i] = [Vector3i(2556, 1179, 1), Vector3i(1334, 750, 1), Vector3i(1920, 1080, 0)]  ## w, h, phone


func run() -> void:
	var lang: String = "tr"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			lang = a.trim_prefix("--lang=")
	Settings.set_language(lang)
	tree.root.add_child(MockRace.make_backdrop())
	for sz: Vector3i in SIZES:
		MSTheme.set_phone(sz.z == 1)
		cap.set_size(sz.x, sz.y)
		await cap.wait_frames(6)
		for state: String in ["fast", "slow", "alert", "long"]:
			var parts: Array = await _build(state)
			var race = parts[0]
			var car: ArcadeCar = parts[1]
			var hud: RaceHUD = parts[2]
			await cap.wait_frames(30)
			for i: int in 70:
				race.race_time += 1.0 / 60.0
				if state == "alert":
					race.fake_progress[car.get_instance_id()] = float(race.fake_progress[car.get_instance_id()]) - 0.004
				await cap.wait_frames(1)
			if state == "alert":
				hud._flash_bank("%s  +%s" % [I18n.t("hud.banked"), RaceHUD.group_int(2140)])
				hud._on_car_eliminated(car, 5)
				for i: int in 14:
					race.fake_progress[car.get_instance_id()] = float(race.fake_progress[car.get_instance_id()]) - 0.004
					await cap.wait_frames(1)
			if state == "slow":
				hud._pos_flash = 0.9
				hud._pos_flash_col = MSTheme.GO
				await cap.wait_frames(2)
			await cap.shot("aaa_%s_%dx%d_%s" % [state, sz.x, sz.y, lang])
	MSTheme.set_phone(false)
	cap.set_size(1920, 1080)
	Settings.set_language("en")


func _build(state: String) -> Array:
	var hud: RaceHUD = await cap.load_scene(SCENE) as RaceHUD
	var car := ArcadeCar.new()
	var race = MockRace.new()
	race.total_laps = 3
	race.fake_position = 12 if state == "long" else 2
	race.fake_cars = 14 if state == "long" else 6
	race.fake_lap = 2
	race.fake_best = 58.61
	race.fake_lap_time = 22.84
	race.race_time = 74.2
	race.rivals.append(car)
	race.fake_progress[car.get_instance_id()] = 0.42
	var prog: Array[float] = [0.71, 0.55, 0.30, 0.12]
	for i: int in 4:
		var rival := ArcadeCar.new()
		race.rivals.append(rival)
		race.fake_progress[rival.get_instance_id()] = prog[i]
	race.bind_preview(hud, car, (load(MOCK_TRACK) as Script).new())
	match state:
		"fast":
			car.speed_kmh = 187.4
			car.gear = 4
			car.rpm_norm = 0.82
			car.nitro_amount = 0.6
			car.nitro_active = true
			car.is_drifting = true
			car.drift_score = 1240.0
			car.drift_started.emit()
		"slow":
			car.speed_kmh = 95.0
			car.gear = 3
			car.rpm_norm = 0.55
			car.nitro_amount = 1.0
		"alert":
			car.speed_kmh = 120.0
			car.gear = 3
			car.rpm_norm = 0.6
			car.nitro_amount = 0.3
		"long":
			car.speed_kmh = 312.0
			car.gear = 6
			car.rpm_norm = 0.97
			car.nitro_amount = 0.12
	return [race, car, hud]
