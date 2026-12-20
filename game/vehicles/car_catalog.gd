class_name CarCatalog
extends RefCounted
## Cars the player can own: id -> class, price, rep needed, scene and spec paths. Entries whose scene or spec file is
## missing are hidden (is_available), so cars that other work adds later light up with no code change.
## Stats for the UI come from the CarSpec through GarageStats, so there is one source of truth.

const STARTER: String = "noctra_sable"
## Sales and seeded grids use this order. See THIRD_PARTY_LICENSES.md for source models.
const DEFAULT_CARS: Array[Dictionary] = [
	{"id": "noctra_sable", "class": "street", "price": 0, "rep": 0, "rival": true},
	{"id": "arden_havoc", "class": "muscle", "price": 20000, "rep": 0, "rival": true},  # entry purchase before the first boss
	{"id": "noctra_azure", "class": "gt", "price": 40000, "rep": 1200, "rival": true},
	{"id": "kestrel_apex", "class": "super", "price": 64000, "rep": 1900, "rival": true},  # CC BY 4.0 model (Khronos Car Concept), see THIRD_PARTY_LICENSES.md
	{"id": "kestrel_revenant", "class": "hyper", "price": 125000, "rep": 4200, "rival": true},
	{"id": "kestrel_marten", "class": "sport", "price": 32000, "rep": 950, "rival": true},
	{"id": "kestrel_gtr", "class": "gt", "price": 36000, "rep": 1100, "rival": true},
	{"id": "noctra_meridian", "class": "gt", "price": 36000, "rep": 1100, "rival": true},
	{"id": "kestrel_vanta", "class": "super", "price": 56000, "rep": 1700, "rival": true},
	{"id": "bosfor_yildirim", "class": "hyper", "price": 100000, "rep": 3200, "rival": true},
]

## Kept for old profiles, purchased setups and restored entitlements. Never offered for sale.
const LEGACY_CARS: Array[Dictionary] = [
	# The cheap tuner sedan. Its stock and taxi variants (project-made models) run in traffic only.
	{"id": "atmaca_modified", "class": "classic", "price": 3000, "rep": 0,
		"scene": "res://vehicles/bosfor_atmaca/atmaca_modified.tscn", "spec": "res://vehicles/specs/atmaca_modified.tres"},
	{"id": "noctra_vela", "class": "hatch", "price": 7500, "rep": 100},
	{"id": "bosfor_kivilcim", "class": "hatch", "price": 4000, "rep": 0},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "bosfor_serce", "class": "hatch", "price": 5500, "rep": 50},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "bosfor_kartal", "class": "classic", "price": 9000, "rep": 150},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "bosfor_lale", "class": "classic", "price": 6000, "rep": 100},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "bosfor_galata", "class": "classic", "price": 5500, "rep": 50},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "bosfor_moda", "class": "classic", "price": 5000, "rep": 50},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "bosfor_pera", "class": "classic", "price": 7000, "rep": 100},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "bosfor_sahil", "class": "classic", "price": 4000, "rep": 0},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "arden_bruiser", "class": "muscle", "price": 14000, "rep": 400, "rival": true},
	{"id": "arden_ramjet", "class": "street", "price": 12000, "rep": 200, "rival": true},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "arden_shaker", "class": "muscle", "price": 16000, "rep": 450, "rival": true},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "noctra_sovereign", "class": "sport", "price": 28000, "rep": 850},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "noctra_volta", "class": "gt", "price": 32000, "rep": 1000},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	{"id": "noctra_titan", "class": "super", "price": 48000, "rep": 1300},  # CC BY 4.0 model, see THIRD_PARTY_LICENSES.md
	# CC BY 4.0 models from Sketchfab (MMC Works, Fishboe), see THIRD_PARTY_LICENSES.md and the in-game credits
	{"id": "bosfor_vali", "class": "street", "price": 9000, "rep": 100},
	{"id": "noctra_regent", "class": "sport", "price": 22000, "rep": 700},
	{"id": "kestrel_lynx", "class": "sport", "price": 26000, "rep": 800, "rival": true},
	# Concept cars by Unity Fan (Sketchfab), public domain by the author's statement: assets_src/third_party/sketchfab_unityfan/LICENSE_EVIDENCE.md
	{"id": "kestrel_strike", "class": "super", "price": 56000, "rep": 1700, "rival": true},
]
const ALL_CARS: Array[Dictionary] = DEFAULT_CARS + LEGACY_CARS

## Tests swap this; the game never writes it.
static var cars: Array[Dictionary] = DEFAULT_CARS.duplicate(true)


static func scene_path(id: String) -> String:
	return str(info(id).get("scene", "res://vehicles/%s/%s.tscn" % [id, id]))


static func spec_path(id: String) -> String:
	return str(info(id).get("spec", "res://vehicles/specs/%s.tres" % id))


## The entry for id ({} when unknown).
static func _active_entry(id: String) -> Dictionary:
	for c: Dictionary in cars:
		if c["id"] == id:
			return c
	return {}


static func info(id: String) -> Dictionary:
	var current := _active_entry(id)
	if not current.is_empty():
		return current
	for c: Dictionary in LEGACY_CARS:
		if c["id"] == id:
			return c
	return {}


static func is_available(id: String) -> bool:
	return not info(id).is_empty() and ResourceLoader.exists(scene_path(id)) and ResourceLoader.exists(spec_path(id))


## Catalog order, available cars only.
static func available_ids() -> Array[String]:
	var out: Array[String] = []
	for c: Dictionary in cars:
		if is_available(str(c["id"])):
			out.append(str(c["id"]))
	return out



## True for the 1930s heritage cars (Nightforge): the garage shows them in their own CLASSICS section after the street cars.
static func is_heritage(id: String) -> bool:
	return CarBrands.brand(id).get("segment", "") == "heritage"


## Garage collection order: cheapest first, the heritage cars last (their own section). Equal prices keep catalog order.
## Only the garage strip is sorted: rival grids read available_ids(), whose catalog order the seeded grids depend on.
static func garage_ids() -> Array[String]:
	var street: Array[String] = []
	var classics: Array[String] = []
	var ids := available_ids()
	for c: Dictionary in LEGACY_CARS:
		var id: String = str(c["id"])
		if GameState.has_car(id) and not ids.has(id) and is_available(id):
			ids.append(id)
	for id: String in ids:
		(classics if is_heritage(id) else street).append(id)
	return _by_price(street) + _by_price(classics)


## ids sorted by price; the catalog index breaks ties so the order is stable.
static func _by_price(ids: Array[String]) -> Array[String]:
	var out: Array[String] = ids.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		return price(a) < price(b) or (price(a) == price(b) and ids.find(a) < ids.find(b)))
	return out

static func price(id: String) -> int:
	return int(info(id).get("price", 0))


static func class_id(id: String) -> String:
	return str(info(id).get("class", "street"))


static func rep_needed(id: String) -> int:
	return int(info(id).get("rep", 0))


## True for the classic tuners and hot hatches: they are balanced for their own cups (classic_cup, hatch_cup), not for the street ladder.
static func is_cup_car(id: String) -> bool:
	return ["classic", "hatch"].has(class_id(id))


## The class rating of id with the given upgrades (GarageStats.rating of its bars); 0 when its files are missing.
static func rating(id: String, upgrades: Dictionary = {}) -> int:
	return GarageStats.rating(stats(id, upgrades))


## "" when the player can buy id now, else "owned", "unknown", "rep" or "cash".
static func buy_block(id: String) -> String:
	if not is_available(id):
		return "unknown"
	if GameState.has_car(id):
		return "owned"
	if _active_entry(id).is_empty():
		return "unknown"
	if GameState.get_rep() < rep_needed(id):
		return "rep"
	if GameState.get_cash() < price(id):
		return "cash"
	return ""


static func buy(id: String) -> bool:
	return buy_block(id).is_empty() and GameState.buy_car(id, price(id))


## 0..1 stat bars for id with the given upgrades (GarageStats.compute); {} when the spec is missing.
static func stats(id: String, upgrades: Dictionary = {}) -> Dictionary:
	var spec: CarSpec = load(spec_path(id)) as CarSpec
	return GarageStats.compute(spec, upgrades) if spec != null else {}


## The car the player races: the selected one if its files exist, else the starter.
static func race_car_id() -> String:
	var id: String = GameState.get_selected_car()
	return id if is_available(id) else STARTER


## n rival models, deterministic for a seed: [{id, scene, spec}]. cls is a comma list of classes ("" = all available).
## exclude_id (the player's car) leaves the pool while two or more other models remain, so a grid does not repeat the player's hull.
## Heritage (vintage) cars only race when cls names their class: a street grid never falls back onto them.
## The caller (race_scene._spawn_cars) builds rival i from entry i instead of config.car_scene / car_spec_path.
static func rival_models(count: int, seed_value: int, cls: String = "", exclude_id: String = "") -> Array[Dictionary]:
	var pool: Array[String] = _rival_pool(cls)
	var others: Array[String] = []
	for id: String in pool:
		if id != exclude_id:
			others.append(id)
	if others.size() >= 2:
		pool = others
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var start: int = rng.randi() % pool.size()
	var out: Array[Dictionary] = []
	for i: int in count:
		# Every model appears before any repeats; the start is seeded so grids differ between races.
		var id: String = pool[(start + i) % pool.size()]
		out.append({"id": id, "scene": scene_path(id), "spec": spec_path(id)})
	return out


## Rival candidates in cls: flagged cars first; a class with no flagged car (classic, hatch) takes every car of that class.
static func _rival_pool(cls: String) -> Array[String]:
	var pool: Array[String] = []
	for id: String in _rival_ids():
		if _in_class(id, cls):
			pool.append(id)
	if pool.is_empty():
		for id: String in available_ids():
			if _in_class(id, cls) and (not cls.is_empty() or not is_heritage(id)):
				pool.append(id)
	if pool.is_empty():
		pool.append(STARTER)
	return pool


static func _in_class(id: String, cls: String) -> bool:
	return cls.is_empty() or class_id(id) in cls.split(",")


## Available ids flagged "rival", or every available non-heritage id while fewer than two are flagged and available.
static func _rival_ids() -> Array[String]:
	var flagged: Array[String] = []
	var modern: Array[String] = []
	for id: String in available_ids():
		if bool(info(id).get("rival", false)):
			flagged.append(id)
		if not is_heritage(id):
			modern.append(id)
	return flagged if flagged.size() >= 2 else modern
