extends "res://tests/test_case.gd"
## Maker identity in the UI and on the car: the garage state carries brand and model, the badge decals sit on the bonnet
## and the tail inside the car's AABB, a saved paint is never replaced by the maker's, and the brand strings exist.
## GameState writes go to a temporary user:// save; the real profile is restored in memory afterwards.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://test_brand_ui_save.json"
const CAR: String = "bosfor_yildirim"  ## Aerovane Valkyr


func _open_temp_profile() -> Dictionary:
	var old: Dictionary = {"path": GameState.save_path, "profile": GameState.profile.duplicate(true), "lang": Settings.language}
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	GameState.profile["cash"] = 900000
	return old


func _restore(old: Dictionary) -> void:
	GameState.save_path = str(old["path"])
	GameState.profile = old["profile"]
	Settings.language = str(old["lang"])
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))


func test_garage_state_has_brand_and_model() -> void:
	var old: Dictionary = _open_temp_profile()
	var g: Node3D = add((load(GARAGE) as PackedScene).instantiate()) as Node3D
	await frames(10)
	g.call("show_car", CAR)
	await frames(10)
	var st: Dictionary = g.call("state")
	var id: String = str(st["car_id"])
	check(str(st.get("brand", "")) == CarBrands.brand_name(id) and str(st.get("brand", "")) != "", "state has no brand for %s" % id)
	check(str(st.get("model", "")) == CarBrands.model_name(id) and str(st.get("model", "")) != "", "state has no model for %s" % id)
	check(str(st["name"]) == "%s %s" % [st["brand"], st["model"]], "state name is %s" % st["name"])
	check(str(st.get("brand_tag", "")) != "", "no maker tagline in the garage state")
	await cleanup([g])
	_restore(old)
	await frames(1)


func test_badge_decals_stay_on_the_car() -> void:
	var packed: PackedScene = load(CarCatalog.scene_path(CAR)) as PackedScene
	var car: CarLod = add(packed.instantiate()) as CarLod
	await frames(2)
	check(CarBadge.car_id_of(car) == CAR, "car id not found from the scene path")
	var lod: Node3D = car.get_node("LOD0") as Node3D
	if CarBrands.emblem(CAR) == null:
		check(CarBadge.attach(car, CAR, true).is_empty(), "decals placed without an emblem")
		metric("badge_emblem_art", false)
	else:
		var decals: Array[Decal] = CarBadge.attach(car, CAR, true)
		check(decals.size() == 2, "%d badge decals, expected 2" % decals.size())
		var box: AABB = CarBadge.body_aabb(lod).grow(0.01)
		for d: Decal in decals:
			check(d.get_parent() == lod, "%s is not a child of LOD0" % d.name)
			check(box.has_point(d.position), "%s centre %s outside the car AABB %s" % [d.name, d.position, box])
			check(d.cull_mask & CarLod.MIRROR_LAYER_BIT == 0, "%s reaches the mirror layer" % d.name)
		if decals.size() == 2:
			check(decals[0].position.z > 0.0 and decals[1].position.z < 0.0, "front decal not in front of the rear one")
			check(absf(decals[0].position.x - decals[1].position.x) < 0.01, "decals are not on the centre line")
			# A decal picture's top is local -Z, its right is local +X. The car faces +Z, so right is -X for a driver behind it.
			check(-decals[1].basis.z.normalized().y > 0.99, "the tail emblem is upside down, its top points to %s" % -decals[1].basis.z)
			check(-decals[1].basis.x.normalized().x > 0.99, "the tail emblem is mirrored, its right points to %s" % decals[1].basis.x)
		check(CarBadge.attach(car, CAR, true).size() == 2 and lod.get_children().filter(func(n: Node) -> bool: return n is Decal).size() == 2, "a second attach stacked decals")
	await cleanup([car])
	await frames(1)


func test_saved_paint_beats_maker_paint() -> void:
	var old: Dictionary = _open_temp_profile()
	var maker: Color = CarBrands.paint(CAR)
	GameState.buy_car(CAR, 0)
	check(not GameState.has_chosen_paint(CAR), "fresh car counts as painted")
	check(BrandPaint.for_car(CAR).is_equal_approx(maker), "unpainted car does not wear the maker paint")
	check(GameState.has_car(CAR), "test car not owned")
	var mine := Color("#2a9d8f")
	check(GameState.set_paint(CAR, mine), "set_paint refused")
	check(GameState.has_chosen_paint(CAR), "chosen paint not remembered")
	check(BrandPaint.for_car(CAR).is_equal_approx(mine), "maker paint replaced the saved paint")
	var again := Color(GameState.DEFAULT_PAINT)  # choosing the default red on purpose is still a choice
	check(GameState.set_paint(CAR, again) and BrandPaint.for_car(CAR).is_equal_approx(again), "an explicit default red was overwritten")
	_restore(old)
	await frames(1)


func test_brand_strings_in_both_languages() -> void:
	for bid: String in CarBrands.BRANDS:
		for suffix: String in ["tag", "country"]:
			var key: String = "brand.%s.%s" % [bid, suffix]
			check(I18n.has_key(key), "missing %s" % key)
			if I18n.has_key(key):
				var e: Dictionary = I18n.DICT[key]
				check(str(e.get("tr", "")) != "" and str(e.get("en", "")) != "", "%s lacks a language" % key)
	await frames(1)


## Roster variety: no two catalog cars of one maker leave the factory in the same colour (look-alike hulls must read
## as different cars in the collection and on the grid).
func test_models_of_a_maker_have_their_own_paint() -> void:
	var seen: Dictionary = {}
	for id: String in CarCatalog.available_ids():
		var key: String = "%s/%s" % [CarBrands.brand_id(id), CarBrands.paint(id).to_html(false)]
		check(not seen.has(key), "%s has the same factory paint as %s" % [id, seen.get(key, "")])
		seen[key] = id
	await frames(1)


func test_no_rival_wears_the_players_colour() -> void:
	var red: Color = CarBrands.paint("noctra_sable")
	var worn: Array[Color] = [red]
	for id: String in ["arden_havoc", "noctra_sovereign", "bosfor_pera", "kestrel_strike"]:
		var c: Color = BrandPaint.apart(CarBrands.paint(id), worn)
		for w: Color in worn:
			check(Vector3(c.r - w.r, c.g - w.g, c.b - w.b).length() >= BrandPaint.ALIKE, "%s is hard to tell from another car on the grid" % id)
		worn.append(c)
	check(worn[4] == CarBrands.paint("kestrel_strike"), "a paint nobody wears stays the maker's")
