extends "res://tests/test_case.gd"
## Garage: scene instantiates, paint swatch changes the car and the saved setup, upgrades spend cash only when
## affordable, orbit input stays inside its limits, preset buttons reach their poses, strings exist in both languages.
## GameState writes go to a temporary user:// save; the real profile is restored in memory afterwards.

const GARAGE: String = "res://ui/garage/garage.tscn"
const LAYOUT: String = "res://assets/world/garage/garage_layout.json"
const TEMP_SAVE: String = "user://test_garage_save.json"
const SETTLE: int = 70  ## physics frames: preset transitions take 0.9 s at 60 Hz
const SWATCH_INDEX: int = 2  ## deep blue: the factory chip leads, then the curated list


func _open_temp_profile() -> Dictionary:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true), "lang": Settings.language}
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 5000
	return old


func _restore(old: Dictionary) -> void:
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	Settings.language = str(old["lang"])
	var abs_path: String = ProjectSettings.globalize_path(TEMP_SAVE)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(abs_path + suffix)


func _spawn_garage() -> Variant:
	var packed: PackedScene = load(GARAGE) as PackedScene
	return add(packed.instantiate()) as Node3D


func _mat_named(root: Node, nm: String) -> StandardMaterial3D:
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m != null and m.resource_name == nm:
				return m
	return null


func test_scene_instantiates() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(3)
	check(g.get("car") != null, "garage spawns the car")
	check(g.get_hud() != null, "garage builds the HUD")
	check(g.get_probe() != null and not g.get_probe().box_projection, "studio has a reflection probe without box projection (box projection turned the car mesh normals into a sawtooth on the sill)")
	var lights: Node3D = g.get_node("Lights") as Node3D
	var omni_spot: int = 0
	var directional: int = 0
	for n: Node in lights.get_children():
		if n is OmniLight3D or n is SpotLight3D:
			omni_spot += 1
		elif n is DirectionalLight3D:
			directional += 1
	check(omni_spot <= 8, "at most 8 omni and spot lights, got %d" % omni_spot)
	var shadowed: int = 0
	for n: Node in lights.get_children():
		if n is DirectionalLight3D and (n as DirectionalLight3D).shadow_enabled:
			shadowed += 1
	check(directional == 3 and shadowed == 1, "one shadowed key plus a shadowless fill and rim (2026-12-07), got %d lights, %d shadowed" % [directional, shadowed])
	# STREET EMPIRE (2026-11-28): the workshop room was replaced by the studio set shared with the main menu.
	check(g.get_node_or_null("Room") == null, "the retired workshop room is not loaded")
	check(g.find_children("CeilingPanel*", "MeshInstance3D", true, false).size() == 4, "showroom: four ceiling light panels light the paint")
	check(g.find_child("CityView", true, false) != null, "showroom: the Istanbul skyline behind the glass")
	check(g.find_child("WallSign", true, false) is MeshInstance3D, "showroom: the large STREET EMPIRE wall sign (owner brief 2026-12-04, 11_GARAGE_ART_DIRECTION)")
	check(g.find_child("Turntable", true, false) == null, "garage v2: no turntable, the car stands on the floor")
	check(g.find_child("TyreMarks", true, false) is MeshInstance3D and g.find_child("OilStains", true, false) is MeshInstance3D and g.find_child("BayMarking", true, false) == null, "garage v3: tyre marks and a few oil stains, no bay lines at the hero")
	metric("omni_spot_lights", omni_spot)
	await cleanup([g])
	_restore(old)


## The garage paint has no studio-photo pass (2026-12-03): its small hot softbox shapes wobbled over the panels and the
## probe now carries the gloss. Holds on every preset and after switching car.
func test_paint_has_no_studio_photo_pass() -> void:
	var old: Dictionary = _open_temp_profile()
	var prev: String = Settings.get_preset_id()
	var ids: Array[String] = CarCatalog.available_ids()
	for preset: String in ["high", "medium", "low"]:
		Settings.set_preset(preset)
		var g: Variant = _spawn_garage()
		await frames(3)
		var paint: StandardMaterial3D = _mat_named(g.get("car"), "M_Paint")
		check(paint != null and paint.next_pass == null, "paint carries a second pass on %s" % preset)
		g.show_car(ids[ids.size() - 1])  # another car through the same path as the arrows
		await frames(2)
		paint = _mat_named(g.get("car"), "M_Paint")
		check(paint != null and paint.next_pass == null, "paint carries a second pass after switching car on %s" % preset)
		await cleanup([g])
	Settings.set_preset(prev)
	_restore(old)


## The four bars sweep to the values of the car on screen, also while the last car's count-up is still running.
func test_stat_bars_end_on_the_shown_car() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(4)
	var hud: GarageHud = g.get_hud() as GarageHud
	var ids: PackedStringArray = CarCatalog.garage_ids()
	for id: String in [ids[ids.size() - 1], ids[0], ids[ids.size() / 2]]:
		g.show_car(id)
		await frames(6)
	await frames(150)
	for s: String in GarageHud.STATS:
		var want: float = float(((hud.get("_prev_stat") as Dictionary)[s] as Array)[0])
		var got: float = ((hud.get("_bars") as Dictionary)[s] as ProgressBar).value
		check(absf(got - want) < 0.01, "%s bar ends at %.3f, the car has %.3f" % [s, got, want])
	(g as Node).queue_free()
	await frames(2)
	_restore(old)


## The garage keeps the studio's glow: the race presets (on at every preset, up to 0.8) hazed the roof line on High
## and paid a full-screen pass on Low and the phone.
func test_glow_is_the_studios() -> void:
	var old: Dictionary = _open_temp_profile()
	var prev: String = Settings.get_preset_id()
	Settings.set_preset("high")
	var g: Variant = _spawn_garage()
	await frames(3)
	var env: Environment = (g.get_node("Environment") as WorldEnvironment).environment
	check(env.glow_enabled and env.glow_intensity <= g.GLOW_INTENSITY_MAX + 0.001, "High glow %.2f over the studio's %.2f" % [env.glow_intensity, g.GLOW_INTENSITY_MAX])
	check(is_equal_approx(env.glow_hdr_threshold, g.GLOW_THRESHOLD), "glow threshold %.2f" % env.glow_hdr_threshold)
	Settings.set_preset("low")  # the options screen switches the preset with the garage open
	await frames(2)
	check(not env.glow_enabled, "Low keeps a full-screen glow pass in the garage")
	Settings.set_preset("medium")
	await frames(2)
	check(env.glow_enabled and env.glow_intensity <= g.GLOW_INTENSITY_MAX + 0.001, "Medium glow %.2f after a preset switch" % env.glow_intensity)
	check(is_equal_approx(env.glow_hdr_threshold, g.GLOW_THRESHOLD), "glow threshold after a preset switch %.2f" % env.glow_hdr_threshold)
	await cleanup([g])
	Settings.set_preset(prev)
	_restore(old)


## What the reflection probe sees is not what the camera sees: a lit floor and soft ceiling strips for the probe alone
## (without the floor the lower doors mirror a black void), and the room's hard-edged light grid and ceiling panels
## for the camera and the floor mirror alone.
func test_probe_sees_its_own_floor_and_ceiling() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(3)
	var probe: ReflectionProbe = g.get_probe()
	var cam: Camera3D = g.get_camera()
	check((probe.cull_mask & ShowroomSet.PROBE_ONLY_BIT) != 0, "the probe does not draw its own layer")
	check((cam.cull_mask & ShowroomSet.PROBE_ONLY_BIT) == 0, "the camera draws the probe-only layer")
	check((probe.cull_mask & ShowroomSet.NO_PROBE_LAYER_BIT) == 0, "the probe draws the hard-edged room lights")
	check((cam.cull_mask & ShowroomSet.NO_PROBE_LAYER_BIT) != 0, "the camera lost the room's light panels")
	check((probe.cull_mask & ShowroomSet.MIRROR_LAYER_BIT) == 0 and (probe.cull_mask & CarLod.DETAIL_LAYER_BIT) == 0, "the probe draws the mirror floor or the car")
	var own: Array[Node] = g.find_children("ProbeCeiling*", "MeshInstance3D", true, false)
	check(own.size() == g.PROBE_STRIP_X.size(), "%d probe ceiling strips, expected %d" % [own.size(), g.PROBE_STRIP_X.size()])
	own.append(g.find_child("ProbeFloor", true, false))
	for n: Node in own:
		var mi: MeshInstance3D = n as MeshInstance3D
		var nm: String = str(n.name) if n != null else "ProbeFloor (missing)"
		check(mi != null and mi.layers == ShowroomSet.PROBE_ONLY_BIT, "%s is missing or not on the probe-only layer alone" % nm)
		check(mi != null and mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s casts a shadow into the room" % nm)
	var showroom: ShowroomSet = g.get_node_or_null("Showroom") as ShowroomSet
	if showroom != null and showroom.planar != null:
		check((showroom.planar.excluded_layers & ShowroomSet.PROBE_ONLY_BIT) != 0, "the floor mirror draws the probe-only layer")
		check((showroom.planar.excluded_layers & ShowroomSet.NO_PROBE_LAYER_BIT) == 0, "the floor mirror lost the room's light panels")
	var hard: Array[Node] = g.find_children("CeilingPanel*", "MeshInstance3D", true, false)
	hard.append(g.find_child("LightGrid", true, false))
	for n: Node in hard:
		check(n is GeometryInstance3D and ((n as GeometryInstance3D).layers & probe.cull_mask) == 0, "%s is in the probe" % (str(n.name) if n != null else "a room light (missing)"))
	await cleanup([g])
	_restore(old)


## The fill is diffuse only and travels with the camera, so the side the player looks at is lit in every view and the
## glint of a second light never sits on the panel nearest the lens.
func test_fill_follows_the_camera() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(3)
	var fill: DirectionalLight3D = g.get_node("Lights/Fill") as DirectionalLight3D
	var key: DirectionalLight3D = g.get_node("Lights/Key") as DirectionalLight3D
	check(fill.light_specular == 0.0 and not fill.shadow_enabled, "the fill is not a diffuse-only shadowless light")
	check(fill.light_energy < key.light_energy, "the fill (%.2f) is not weaker than the key (%.2f)" % [fill.light_energy, key.light_energy])
	var cam: Camera3D = g.get_camera()
	for view: String in ["front", "side", "rear34"]:
		g.get_hud().get_view_button(view).pressed.emit()
		await frames(SETTLE)
		var travel: Vector3 = -fill.global_transform.basis.z  # the direction the light travels
		var look: Vector3 = -cam.global_transform.basis.z
		var flat_t: Vector2 = Vector2(travel.x, travel.z).normalized()
		var flat_l: Vector2 = Vector2(look.x, look.z).normalized()
		var off: float = rad_to_deg(absf(flat_t.angle_to(flat_l)))
		check(absf(off - 25.0) < 1.5, "%s: the fill is %.1f deg off the lens on the floor plane, want 25" % [view, off])
		check(travel.y < -0.3, "%s: the fill does not come from above (y %.2f)" % [view, travel.y])
	await cleanup([g])
	_restore(old)


func test_swatch_changes_paint_and_saved_setup() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(2)
	var swatches: Array[Button] = g.get_hud().get_swatch_buttons()
	check(swatches.size() == 12, "the factory chip and 11 curated paint swatches, got %d" % swatches.size())
	var target_paint: Color = Color("0A1A5C")
	swatches[SWATCH_INDEX].pressed.emit()
	await frames(2)
	var mat: StandardMaterial3D = _mat_named(g.car, "M_Paint")
	check(mat != null, "car has an M_Paint material")
	if mat != null:
		check(mat.albedo_color.to_html(false) == target_paint.to_html(false), "car paint became the swatch colour")
	var saved: String = str(GameState.get_setup(g.car_id)["paint_color"])
	check(saved == target_paint.to_html(false), "GameState saved the paint, got %s" % saved)
	check(FileAccess.file_exists(TEMP_SAVE), "the temporary save file was written")
	await cleanup([g])
	_restore(old)


func test_upgrade_buys_when_affordable_only() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(2)
	var car_id: String = g.car_id
	var cost: int = GameState.upgrade_cost("engine", 0)
	var before_cash: int = GameState.get_cash()
	check(g.buy_upgrade("engine"), "engine upgrade succeeds with enough cash")
	check(GameState.get_upgrade_level(car_id, "engine") == 1, "engine level rises to 1")
	check(GameState.get_cash() == before_cash - cost, "cash falls by the upgrade cost")

	GameState.profile["cash"] = 100
	var level_before: int = GameState.get_upgrade_level(car_id, "nitro")
	check(not g.buy_upgrade("nitro"), "nitro upgrade refused with too little cash")
	check(GameState.get_upgrade_level(car_id, "nitro") == level_before, "refused upgrade leaves the level alone")
	check(GameState.get_cash() == 100, "refused upgrade leaves the cash alone")
	check(g.get_hud().get_message() == I18n.t("garage.not_enough"), "refused upgrade shows the cash message")
	await cleanup([g])
	_restore(old)


func test_orbit_stays_inside_limits() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	var orbit := GarageOrbit.new()
	orbit.configure(layout)
	for i: int in 400:
		orbit.drag(Vector2(900.0 * (1 if i % 2 == 0 else -1), 700.0))
		orbit.step(1.0 / 60.0)
	check(orbit.pitch >= orbit.min_pitch - 0.001 and orbit.pitch <= orbit.max_pitch + 0.001, "pitch stays in limits, got %.2f" % orbit.pitch)
	for i: int in 200:
		orbit.zoom(0.5)
		orbit.step(1.0 / 60.0)
	check(absf(orbit.dist - orbit.min_dist) < 0.001, "zoom in stops at min distance, got %.3f" % orbit.dist)
	for i: int in 200:
		orbit.zoom(2.0)
		orbit.step(1.0 / 60.0)
	check(absf(orbit.dist - orbit.max_dist) < 0.001, "zoom out stops at max distance, got %.3f" % orbit.dist)
	var cam_dist: float = orbit.camera_position().distance_to(orbit.target)
	check(absf(cam_dist - orbit.dist) < 0.01, "camera sits at the orbit distance")
	orbit.set_pose(0.0, 500.0, 0.0)
	check(orbit.pitch <= orbit.max_pitch and orbit.dist >= orbit.min_dist, "set_pose clamps")
	metric("orbit_pitch_limits", [orbit.min_pitch, orbit.max_pitch])
	metric("orbit_dist_limits", [orbit.min_dist, orbit.max_dist])


func test_preset_views_reach_targets() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(2)
	for view: String in GarageOrbit.PRESETS.keys():
		g.get_hud().get_view_button(view).pressed.emit()
		await frames(SETTLE)
		var want: Dictionary = g.orbit.preset_pose(view)
		check(absf(g.orbit.yaw - float(want["yaw"])) < 0.002, "%s yaw reaches target" % view)
		check(absf(g.orbit.pitch - float(want["pitch"])) < 0.01, "%s pitch reaches target" % view)
		# The target distance is the per-view fit (garage_framing.gd), clamped to the zoom limit. A view the fit could not finish
		# inside the limit (view_limited) may rest a little farther out: the governor keeps the whole car in the free rect.
		var dist_gap: float = g.orbit.dist - float(want["dist"])
		if g.view_limited(view) and absf(float(want["dist"]) - g.orbit.max_dist) < 0.01:
			check(dist_gap > -0.01 and dist_gap < 0.15, "%s distance reaches target (limited at the zoom limit, gap %.3f m)" % [view, dist_gap])
		else:
			check(absf(dist_gap) < 0.01, "%s distance reaches target" % view)
		check(not g.orbit.is_preset_moving(), "%s transition has finished" % view)
	await cleanup([g])
	_restore(old)


func test_strings_exist_in_both_languages() -> void:
	var old: Dictionary = _open_temp_profile()
	var garage_keys: Array = []
	for key: Variant in I18n.all_keys():
		if str(key).begins_with("garage."):
			garage_keys.append(key)
			var entry: Dictionary = I18n.DICT[key]
			check(entry.has("tr") and not str(entry["tr"]).is_empty(), "%s has Turkish text" % key)
			check(entry.has("en") and not str(entry["en"]).is_empty(), "%s has English text" % key)
	check(garage_keys.size() >= 30, "garage strings defined, got %d" % garage_keys.size())
	var g: Variant = _spawn_garage()
	await frames(2)
	for lang: String in ["tr", "en"]:
		Settings.language = lang
		g.get_hud().apply_language()
		var bad: Array[String] = []
		for n: Node in g.get_hud().find_children("*", "", true, false):
			var text: String = ""
			if n is Label:
				text = (n as Label).text
			elif n is Button:
				text = (n as Button).text
			if text.begins_with("garage.") or text.begins_with("menu.") or text.begins_with("common."):
				bad.append(text)
		check(bad.is_empty(), "%s HUD shows raw keys: %s" % [lang, str(bad)])
	await cleanup([g])
	_restore(old)


func test_stats_grow_with_upgrades() -> void:
	var spec: CarSpec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
	var base: Dictionary = GarageStats.compute(spec, {"engine": 0, "tires": 0, "nitro": 0, "weight": 0})
	var up: Dictionary = GarageStats.compute(spec, {"engine": 5, "tires": 5, "nitro": 5, "weight": 5})
	for s: String in ["speed", "accel", "handling", "nitro"]:
		check(float(up[s]) > float(base[s]) or float(up[s]) >= 1.0, "%s rises with upgrades" % s)
		check(float(base[s]) >= 0.0 and float(base[s]) <= 1.0 and float(up[s]) <= 1.0, "%s stays in 0..1" % s)
	metric("stats_base", base)
	metric("stats_max", up)


func test_tuned_spec_does_not_change_shared_resource() -> void:
	var spec := CarSpec.new()
	var base_mass: float = spec.mass_kg
	var base_force: float = spec.engine_force
	var base_torque: float = spec.peak_torque_nm
	var tuned: CarSpec = GarageStats.tuned_spec(spec, {"engine": 2, "tires": 3, "nitro": 1, "weight": 4})
	check(tuned != spec, "upgrades use a private spec")
	check(is_equal_approx(tuned.engine_force, base_force * 1.12), "legacy drive force increases")
	check(is_equal_approx(tuned.peak_torque_nm, base_torque * 1.12), "geared engine torque increases")
	check(is_equal_approx(tuned.mass_kg, base_mass * 0.92), "weight reduction applies")
	check(is_equal_approx(tuned.top_speed_kmh, spec.top_speed_kmh + 12.0), "speed cap rises")
	check(is_equal_approx(tuned.grip_front, spec.grip_front * 1.15), "front grip increases")
	check(is_equal_approx(tuned.grip_rear, spec.grip_rear * 1.15), "rear grip increases")
	check(is_equal_approx(tuned.nitro_capacity_s, spec.nitro_capacity_s * 1.10), "nitro capacity increases")
	check(is_equal_approx(spec.mass_kg, base_mass) and is_equal_approx(spec.peak_torque_nm, base_torque), "base spec unchanged")
	var clamped: CarSpec = GarageStats.tuned_spec(spec, {"engine": 99, "weight": -3})
	check(is_equal_approx(clamped.peak_torque_nm, base_torque * 1.30), "engine level capped at five")
	check(is_equal_approx(clamped.mass_kg, base_mass), "negative level clamped")


func test_factory_paint_and_rim_can_be_chosen_again() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Variant = _spawn_garage()
	await frames(2)
	var hud: Variant = g.get_hud()
	var stock_rim := CarBrands.default_rim(g.car_id).to_html(false)
	check(str(GameState.get_setup(g.car_id)["rim_color"]) == stock_rim, "fresh garage starts with the model rim")
	var factory: Color = BrandPaint.maker_paint(g.car_id, Color(CarMaterials.DEFAULT_PAINT))
	hud.get_swatch_buttons()[SWATCH_INDEX].pressed.emit()
	hud.get_rim_buttons()[0].pressed.emit()
	await frames(2)
	check(BrandPaint.for_car(g.car_id).to_html(false) != factory.to_html(false), "another paint is on the car")
	check(str(GameState.get_setup(g.car_id)["rim_color"]) != stock_rim, "another rim is on the car")
	hud.get_swatch_buttons()[0].pressed.emit()
	hud.get_rim_buttons()[1].pressed.emit()
	await frames(2)
	check(BrandPaint.for_car(g.car_id).to_html(false) == factory.to_html(false), "the factory chip brings the maker's paint back")
	check(str(GameState.get_setup(g.car_id)["rim_color"]) == stock_rim, "the factory rim brings the stock rim back")
	check((hud.get_rim_buttons()[1] as Button).has_meta("on") and bool((hud.get_rim_buttons()[1] as Button).get_meta("on")), "the chosen rim is marked")
	await cleanup([g])
	_restore(old)
