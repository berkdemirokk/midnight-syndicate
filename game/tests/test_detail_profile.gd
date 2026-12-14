extends "res://tests/test_case.gd"
## Detail profile (GraphicsPreset.is_phone_profile): the four districts that ship the iPhone LOD cuts (Taksim, Nisantasi,
## Dolapdere, Yildirim) and the race car LODs keep those values on the phone profile and on the Low preset, and take the
## desktop values on Medium and High in a desktop build. A headless test run is a desktop build, so every phone
## assertion here forces the profile with GraphicsPreset.set_phone_profile_for_test(1) and restores -1 at the end.
## Run at --fixed-fps 60.

const DISTRICTS: PackedStringArray = [
	"res://world/istanbul_taksim/istanbul_taksim.tscn",
	"res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
	"res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"res://world/istanbul_yildirim/istanbul_yildirim.tscn",
]
const BOGAZ: String = "res://world/istanbul_bogaz/istanbul_bogaz.tscn"  ## a track without desktop overrides
const RACE_SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const MISSING_PATH: String = "res://does_not_exist/none.tscn"  ## RaceScene falls back to the development circuit
## The values the iPhone budgets were measured on (High 450k primitives / 500 draws, Low 230k / 230).
const PHONE: Dictionary = {"lod0_end_m": 18.0, "lod1_end_m": 140.0, "prop_lod1_begin_m": 20.0, "prop_far_end_m": 110.0, "parked_car_count": 48}
## Low LOD1 to 110 m (was 35, copied from Yildirim): past 35 m the facades became grey impostor boxes on Low (Taksim Low
## day 2026-12-07). Measured at 110 m, Low, 10 s after GO: Taksim 165,422 tris / 202 draws worst, Nisantasi 129,449 / 140,
## Dolapdere 156,637 / 180, Yildirim 158,367 / 148 (desktop counts; the 230k / 230 Low cap keeps >= 10 % headroom).
## Low LOD0 to 35 m (was 10, Yildirim 18): at 10 m nearly every facade on Low was the flat LOD1 card (both reviewers,
## QUALITY_SCORECARD 2026-12-07). Measured at 35 m, Low, 10 s after GO: Taksim 193,774 / 187 worst, Nisantasi 150,945 / 139,
## Dolapdere 176,361 / 180, Yildirim 187,631 / 153 (desktop counts, under the 230k / 230 Low cap).
const PHONE_LOW: Dictionary = {"lod0_end_m": 35.0, "lod1_end_m": 110.0, "prop_lod1_begin_m": 20.0, "prop_far_end_m": 110.0, "parked_car_count": 48}
## Yildirim: Low LOD0 50 m (district look pass 2026-12-07: balconies and reveals of the first career district to 50 m).
## Measured phone profile, Low, 22 harness frames (tod_tracks day/sunset/night + yildirim_gate night, RTX 5060 Ti desktop,
## not an iPhone): worst 197,471 prims / 205 draws, under the 230k / 230 Low cap (evidence/district_yildirim/phone_low).
## Dolapdere shares the 50 m Low LOD0 (2026-12-07 night: Low measured 176k / 171 draws at 35 m; lane must re-measure under 230k / 250).
const PHONE_LOW_YILDIRIM: Dictionary = {"lod0_end_m": 50.0, "lod1_end_m": 110.0, "prop_lod1_begin_m": 20.0, "prop_far_end_m": 110.0, "parked_car_count": 48}


func _low(path: String) -> Dictionary:
	return PHONE_LOW_YILDIRIM if (path.contains("yildirim") or path.contains("dolapdere")) else PHONE_LOW


## Nisantasi: denser kerb parking for the boulevard concept (district pass 701b276e, 2026-12-07): 64 on the phone values; desktop
## 80 cars and a 35 m prop LOD1 since round 2 (ff485162, 2026-12-11).
## Taksim: no parked cars (pedestrian Istiklal).
## Yildirim: desktop LOD0 27 m (lead-accepted budget cut 2026-12-07: High with AI cars beside the camera 413k, was 514k at 45 m).
func _w(path: String, want: Dictionary) -> Dictionary:
	if path.contains("yildirim") and want == DESKTOP:
		var y: Dictionary = want.duplicate()
		y["lod0_end_m"] = 27.0
		return y
	if path.contains("taksim"):
		# Istiklal is a pedestrian street: the kerb pass put cars on the pavement among the standing crowd (lane E, 2026-12-08)
		var t: Dictionary = want.duplicate()
		t["parked_car_count"] = 0
		return t
	if not path.contains("nisantasi"):
		return want
	var d: Dictionary = want.duplicate()
	if want == DESKTOP:
		# round 2 budget cut (ff485162, High prims 287k to 254k): props hand over to LOD1 at 35 m, 80 parked cars
		d["prop_lod1_begin_m"] = 35.0
		d["parked_car_count"] = 80
	else:
		d["parked_car_count"] = 64
	return d
const DESKTOP: Dictionary = {"lod0_end_m": 45.0, "lod1_end_m": 140.0, "prop_lod1_begin_m": 60.0, "prop_far_end_m": 200.0, "parked_car_count": 80}
const SIGN_END_LOW_M: float = 40.0  ## Low: min(prop_far_end_m, prop_far_end_low_m 75, prop_sign_end_low_m 40)
const SIGN_LOD1_LOW_M: float = 1.0  ## sign_lod1_begin_low_m of the four districts
const RIVAL_LOD1_M: float = 6.0
const RIVAL_LOD2_PHONE_M: float = 20.0
const RIVAL_LOD2_PHONE_MEDIUM_M: float = 32.0
const RIVAL_LOD2_DESKTOP_M: float = 50.0
const RIVAL_LOD2_LOW_M: float = 12.0
const BIAS_LOW: float = 0.3

var _sign_far_rx: RegEx = RegEx.create_from_string("_2\\d{3}_far_")  ## sign props sit in cells numbered from 2000


func _authored(path: String) -> CityBuilder:
	return (load(path) as PackedScene).instantiate() as CityBuilder  # not in the tree: _ready() has not resolved anything


func _same(got: Dictionary, want: Dictionary) -> bool:
	if got.size() != want.size():
		return false
	for key: String in want.keys():
		if not got.has(key) or not is_equal_approx(float(got[key]), float(want[key])):
			return false
	return true


func test_districts_resolve_phone_values_on_the_phone_profile() -> void:
	GraphicsPreset.set_phone_profile_for_test(1)
	check(GraphicsPreset.is_phone_profile(), "the forced phone profile does not read as the phone profile")
	for path: String in DISTRICTS:
		var city: CityBuilder = _authored(path)
		var phone: bool = GraphicsPreset.is_phone_profile()
		for preset: String in ["high", "medium"]:
			check(_same(city.detail_values(preset, phone), _w(path, PHONE)), "%s %s on the phone profile: %s" % [path.get_file(), preset, str(city.detail_values(preset, phone))])
		check(_same(city.detail_values("low", phone), _w(path, _low(path))), "%s low on the phone profile: %s" % [path.get_file(), str(city.detail_values("low", phone))])
		city.free()
	GraphicsPreset.set_phone_profile_for_test(-1)


func test_districts_resolve_desktop_values_on_medium_and_high_only() -> void:
	GraphicsPreset.set_phone_profile_for_test(0)
	check(not GraphicsPreset.is_phone_profile(), "a desktop test run with the profile forced to 0 reads as the phone profile")
	for path: String in DISTRICTS:
		var city: CityBuilder = _authored(path)
		var phone: bool = GraphicsPreset.is_phone_profile()
		for preset: String in ["high", "medium"]:
			check(_same(city.detail_values(preset, phone), _w(path, DESKTOP)), "%s %s on the desktop profile: %s" % [path.get_file(), preset, str(city.detail_values(preset, phone))])
		check(_same(city.detail_values("low", phone), _w(path, _low(path))), "%s low on the desktop profile must keep the phone values: %s" % [path.get_file(), str(city.detail_values("low", phone))])
		city.free()
	GraphicsPreset.set_phone_profile_for_test(-1)


func test_track_without_overrides_is_the_same_on_both_profiles() -> void:
	var city: CityBuilder = _authored(BOGAZ)
	var want: Dictionary = {"lod0_end_m": city.lod0_end_m, "lod1_end_m": city.lod1_end_m, "prop_lod1_begin_m": city.prop_lod1_begin_m,
		"prop_far_end_m": city.prop_far_end_m, "parked_car_count": city.parked_car_count}
	for preset: String in ["high", "medium", "low"]:
		check(_same(city.detail_values(preset, false), city.detail_values(preset, true)), "Bogaz %s differs between the profiles" % preset)
	check(_same(city.detail_values("high", false), want), "Bogaz High does not build with its authored values: %s" % str(city.detail_values("high", false)))
	city.free()


## Builds the track and reads what the builder wrote: building LOD ranges, the far band of the sign props and the parked cars.
func _check_built(path: String, want: Dictionary, sign_lod1_m: float, sign_end_m: float, label: String) -> void:
	want = _w(path, want)
	var city: CityBuilder = _authored(path)
	add(city)
	await frames(1)
	var who: String = "%s %s" % [path.get_file().get_basename(), label]
	var lod0: int = 0
	var lod1: int = 0
	for n: Node in city.get_node("Geometry/FirstRow").find_children("LOD?", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if String(mi.name) == "LOD0":
			lod0 += 1
			check(is_equal_approx(mi.visibility_range_end, float(want["lod0_end_m"])), "%s: %s LOD0 ends at %.1f m" % [who, mi.get_parent().name, mi.visibility_range_end])
		elif String(mi.name) == "LOD1":
			lod1 += 1
			check(is_equal_approx(mi.visibility_range_begin, float(want["lod0_end_m"])) and is_equal_approx(mi.visibility_range_end, float(want["lod1_end_m"])),
				"%s: %s LOD1 range %.1f to %.1f m" % [who, mi.get_parent().name, mi.visibility_range_begin, mi.visibility_range_end])
	check(lod0 > 100 and lod1 > 100, "%s: only %d LOD0 and %d LOD1 first-row meshes found" % [who, lod0, lod1])
	var signs: int = 0
	for n: Node in city.get_node("Geometry/Props").get_children():
		var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
		if mmi == null or _sign_far_rx.search(String(mmi.name)) == null:
			continue
		signs += 1
		check(is_equal_approx(mmi.visibility_range_begin, sign_lod1_m) and is_equal_approx(mmi.visibility_range_end, sign_end_m),
			"%s: sign band %s is %.1f to %.1f m" % [who, mmi.name, mmi.visibility_range_begin, mmi.visibility_range_end])
	check(signs > 20, "%s: only %d far sign bands found" % [who, signs])
	check(int(city.stats["parked_candidates"]) >= int(DESKTOP["parked_car_count"]), "%s: %d parked-car places, fewer than the desktop count" % [who, int(city.stats["parked_candidates"])])
	check(int(city.stats["parked_cars"]) == int(want["parked_car_count"]), "%s: %d parked cars built" % [who, int(city.stats["parked_cars"])])
	metric("%s_parked" % who, int(city.stats["parked_cars"]))
	await cleanup([city])


func test_built_districts_keep_the_phone_ranges_on_the_phone_profile() -> void:
	var prev_preset: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	GraphicsPreset.set_phone_profile_for_test(1)
	Settings.set_preset("high")
	for path: String in DISTRICTS:
		await _check_built(path, PHONE, float(PHONE["prop_lod1_begin_m"]), float(PHONE["prop_far_end_m"]), "phone high")
	Settings.set_preset("low")
	await _check_built(DISTRICTS[3], _low(DISTRICTS[3]), SIGN_LOD1_LOW_M, SIGN_END_LOW_M, "phone low")
	Settings.set_preset(prev_preset)
	Settings.autosave = prev_autosave
	GraphicsPreset.set_phone_profile_for_test(-1)


func test_built_districts_take_the_desktop_ranges_off_the_phone_profile() -> void:
	var prev_preset: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	GraphicsPreset.set_phone_profile_for_test(0)
	Settings.set_preset("high")
	for path: String in DISTRICTS:
		await _check_built(path, DESKTOP, float(_w(path, DESKTOP)["prop_lod1_begin_m"]), float(DESKTOP["prop_far_end_m"]), "desktop high")
	Settings.set_preset("medium")
	await _check_built(DISTRICTS[3], DESKTOP, float(_w(DISTRICTS[3], DESKTOP)["prop_lod1_begin_m"]), float(DESKTOP["prop_far_end_m"]), "desktop medium")
	# Low is the weak-machine choice on desktop too: it keeps the phone city, sign cuts included.
	Settings.set_preset("low")
	await _check_built(DISTRICTS[3], _low(DISTRICTS[3]), SIGN_LOD1_LOW_M, SIGN_END_LOW_M, "desktop low")
	Settings.set_preset(prev_preset)
	Settings.autosave = prev_autosave
	GraphicsPreset.set_phone_profile_for_test(-1)


func test_rival_lod2_start_by_preset_and_profile() -> void:
	var cfg := RaceConfig.new()
	check(is_equal_approx(cfg.rival_lod2_start_m, RIVAL_LOD2_PHONE_M) and is_equal_approx(cfg.rival_lod2_start_low_m, RIVAL_LOD2_LOW_M), "the phone rival LOD2 distances changed")
	for preset: String in ["high", "medium"]:
		check(is_equal_approx(cfg.rival_lod2_start(preset, true), RIVAL_LOD2_PHONE_MEDIUM_M if preset == "medium" else RIVAL_LOD2_PHONE_M), "%s phone profile: rivals drop to LOD2 at %.1f m" % [preset, cfg.rival_lod2_start(preset, true)])
		check(is_equal_approx(cfg.rival_lod2_start(preset, false), RIVAL_LOD2_DESKTOP_M), "%s desktop profile: rivals drop to LOD2 at %.1f m" % [preset, cfg.rival_lod2_start(preset, false)])
	for phone: bool in [true, false]:
		check(is_equal_approx(cfg.rival_lod2_start("low", phone), RIVAL_LOD2_LOW_M), "low: rivals drop to LOD2 at %.1f m" % cfg.rival_lod2_start("low", phone))


## One race on the development circuit with the real car scene (it has the CarLod root), two rivals and the player.
func _check_race(preset: String, rival_lod2_m: float, rival_bias: float, player_bias: float, label: String) -> void:
	Settings.set_preset(preset)
	var cfg := RaceConfig.new()
	cfg.autopilot = true
	cfg.laps = 1
	cfg.opponent_count = 2
	cfg.track_scene = MISSING_PATH
	cfg.car_scene = CAR_SCENE
	var scene: RaceScene = (load(RACE_SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(3)
	check(scene.cars.size() == 3 and scene.player != null, "%s: %d cars in the race" % [label, scene.cars.size()])
	var low: bool = preset == "low"
	for car: ArcadeCar in scene.cars:
		var lod: CarLod = scene._car_lod(car)
		check(lod != null, "%s: a car has no CarLod root" % label)
		if lod == null:
			continue
		var rival: bool = car != scene.player
		var who: String = "%s %s" % [label, "rival" if rival else "player"]
		var want_bias: float = rival_bias if rival else player_bias
		check(is_equal_approx(lod.mesh_lod_bias, want_bias), "%s: mesh_lod_bias %.2f, expected %.2f" % [who, lod.mesh_lod_bias, want_bias])
		var meshes: Array[Node] = lod.get_node("LOD0").find_children("*", "MeshInstance3D", true, false)
		check(not meshes.is_empty(), "%s: LOD0 has no mesh" % who)
		for n: Node in meshes:
			check(is_equal_approx((n as MeshInstance3D).lod_bias, want_bias), "%s: LOD0 mesh %s has lod_bias %.2f" % [who, n.name, (n as MeshInstance3D).lod_bias])
		# fx/perf: phone-profile rivals switch by script on every preset (hard switch, no dither band drawing two LODs)
		var scripted: bool = low or (rival and GraphicsPreset.is_phone_profile())
		check(lod.script_switch == scripted and lod.min_lod == (1 if low and rival else 0), "%s: script_switch %s, min_lod %d" % [who, str(lod.script_switch), lod.min_lod])
		if rival:
			check(is_equal_approx(lod.lod1_start_m, RIVAL_LOD1_M) and is_equal_approx(lod.lod2_start_m, rival_lod2_m),
				"%s: LOD1 from %.1f m and LOD2 from %.1f m, expected %.1f and %.1f" % [who, lod.lod1_start_m, lod.lod2_start_m, RIVAL_LOD1_M, rival_lod2_m])
			check(lod.lod_for_distance(rival_lod2_m - 1.0) == 1 and lod.lod_for_distance(rival_lod2_m + 1.0) == 2, "%s: the LOD1/LOD2 switch is not at %.1f m" % [who, rival_lod2_m])
		else:
			check(is_equal_approx(lod.lod1_start_m, 22.0) and is_equal_approx(lod.lod2_start_m, 70.0), "%s: the player LOD distances changed (%.1f, %.1f)" % [who, lod.lod1_start_m, lod.lod2_start_m])
	await cleanup([scene])


func test_race_cars_keep_the_phone_lods_on_the_phone_profile() -> void:
	var prev_preset: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	GraphicsPreset.set_phone_profile_for_test(1)
	await _check_race("high", RIVAL_LOD2_PHONE_M, 1.0, 1.0, "phone high")
	await _check_race("medium", RIVAL_LOD2_PHONE_MEDIUM_M, 1.0, 1.0, "phone medium")
	await _check_race("low", RIVAL_LOD2_LOW_M, BIAS_LOW, BIAS_LOW, "phone low")
	Settings.set_preset(prev_preset)
	Settings.autosave = prev_autosave
	GraphicsPreset.set_phone_profile_for_test(-1)


func test_race_cars_on_the_desktop_profile() -> void:
	var prev_preset: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	GraphicsPreset.set_phone_profile_for_test(0)
	await _check_race("high", RIVAL_LOD2_DESKTOP_M, 1.0, 1.0, "desktop high")
	await _check_race("medium", RIVAL_LOD2_DESKTOP_M, 1.0, 1.0, "desktop medium")
	# Low on desktop: rivals as on a phone, the player's meshes keep the bias of the other presets.
	await _check_race("low", RIVAL_LOD2_LOW_M, BIAS_LOW, 1.0, "desktop low")
	Settings.set_preset(prev_preset)
	Settings.autosave = prev_autosave
	GraphicsPreset.set_phone_profile_for_test(-1)
