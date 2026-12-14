class_name CityCatalog
extends RefCounted
## City contract (schema 1). One manifest per city: res://cities/<id>/city.json. A city is an extension of the one
## game: it brings tracks, events, a career ladder, strings and an optional purchase entitlement, and races through the
## same RaceConfig / race_scene / RaceManager as Istanbul. Garage, cars, cash, upgrades and reputation stay global.
##
## Istanbul is the default free city. Its events stay in EventCatalog (the legacy ladder, unchanged, so old saves keep
## every unlock): its manifest says "events_source": "event_catalog". Every other city declares its events inline;
## EventCatalog.find() falls back to city_event(), so RaceConfig, stars and rewards work for them unchanged.
## City events never carry "chapter" (that key is the Istanbul district chapter); they use "city_chapter".
##
## Availability:
##   "available"       listed, playable when owned (free or entitled), purchasable when it has a sku and is not owned
##   "in_development"  never purchasable; listed (IN DEVELOPMENT badge) and playable only in debug builds
##                     (OS.is_debug_build(): the editor, tests, CI) or with dev_override; release builds do not list it
##   "coming_soon"     a teaser: never playable, never purchasable, no tracks shown as playable; listed in debug
##                     builds only (a release build shows no city the player cannot reach, decision of 2026-12-14)
##   "hidden"          not listed
## Details and the manifest schema: docs/design/CITY_CONTRACT.md.

const SCHEMA: int = 1
const ROOT: String = "res://cities"
const DEFAULT_CITY: String = "istanbul"
const AVAILABLE: String = "available"
const IN_DEVELOPMENT: String = "in_development"
const COMING_SOON: String = "coming_soon"
const HIDDEN: String = "hidden"
const STATES: PackedStringArray = ["available", "in_development", "coming_soon", "hidden"]
const TRACK_PLAYABLE: String = "playable"
const TRACK_PLANNED: String = "planned"
const REQUIRED_KEYS: PackedStringArray = ["schema", "id", "country", "names", "availability", "languages", "asset_version", "order"]

## Test and capture switch: true lets in_development cities play in any build. Never set by game code.
static var dev_override: bool = false
## Test switch: true applies the release-build rules in a debug build. Never set by game code.
static var release_rules: bool = false
static var _cities: Dictionary = {}  ## id -> manifest (parsed, validated)
static var _order: Array[String] = []
static var _event_city: Dictionary = {}  ## inline event id -> city id
static var _errors: PackedStringArray = []
static var _loaded: bool = false


## Parses every manifest once. reload() forces a new scan (tests).
static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_cities.clear()
	_order.clear()
	_event_city.clear()
	_errors.clear()
	var ids: PackedStringArray = DirAccess.get_directories_at(ROOT)
	for id: String in ids:
		var path: String = ROOT.path_join(id).path_join("city.json")
		if not FileAccess.file_exists(path):
			continue
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (raw is Dictionary):
			_errors.append("%s: not a JSON object" % path)
			continue
		var m: Dictionary = raw
		var problems: PackedStringArray = validate(m)
		if str(m.get("id", "")) != id:
			problems.append("id '%s' does not match its folder '%s'" % [m.get("id", ""), id])
		if not problems.is_empty():
			for p: String in problems:
				_errors.append("%s: %s" % [path, p])
			continue
		_cities[id] = m
		for ev: Dictionary in _inline_events(m):
			var eid: String = str(ev["id"])
			if _event_city.has(eid) or EventCatalog.index_of(eid) >= 0:
				_errors.append("%s: event id '%s' is not unique" % [path, eid])
				continue
			_event_city[eid] = id
	_order.assign(_cities.keys())
	_order.sort_custom(func(a: String, b: String) -> bool:
		return int(_cities[a]["order"]) < int(_cities[b]["order"]) or (int(_cities[a]["order"]) == int(_cities[b]["order"]) and a < b))
	for e: String in _errors:
		push_warning("CityCatalog: " + e)


static func reload() -> void:
	_loaded = false
	_ensure()


## Schema problems of one manifest ([] = valid). Used at load and by tests/test_city_catalog.gd.
static func validate(m: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in REQUIRED_KEYS:
		if not m.has(k):
			out.append("missing key '%s'" % k)
	if not out.is_empty():
		return out
	if int(m["schema"]) != SCHEMA:
		out.append("schema %s, expected %d" % [m["schema"], SCHEMA])
	if not STATES.has(str(m["availability"])):
		out.append("unknown availability '%s'" % m["availability"])
	if not (m["names"] is Dictionary) or not (m["names"] as Dictionary).has("en"):
		out.append("names needs at least 'en'")
	if not (m["languages"] is Array) or (m["languages"] as Array).is_empty():
		out.append("languages must be a non-empty list")
	var tracks: Array = m.get("tracks", [])
	var track_ids: Array = []
	for t: Variant in tracks:
		if not (t is Dictionary) or not (t as Dictionary).has("id") or not (t as Dictionary).has("scene"):
			out.append("a track needs id and scene")
			continue
		track_ids.append(str(t["id"]))
		if str(t.get("state", TRACK_PLANNED)) == TRACK_PLAYABLE and not ResourceLoader.exists(str(t["scene"])):
			out.append("playable track '%s' has no scene %s" % [t["id"], t["scene"]])
	var ev_ids: Array = []
	for ev: Variant in m.get("events", []):
		if not (ev is Dictionary):
			out.append("an event is not an object")
			continue
		var e: Dictionary = ev
		for k: String in ["id", "track_id", "laps", "skills", "tod"]:
			if not e.has(k):
				out.append("event %s: missing '%s'" % [e.get("id", "?"), k])
		if e.has("chapter"):
			out.append("event %s: use 'city_chapter', 'chapter' is the Istanbul district key" % e.get("id", "?"))
		if e.has("track_id") and not track_ids.has(str(e["track_id"])):
			out.append("event %s: unknown track_id '%s'" % [e.get("id", "?"), e["track_id"]])
		if ev_ids.has(e.get("id")):
			out.append("event %s: duplicate id" % e.get("id"))
		ev_ids.append(e.get("id"))
	var ladder: Array = (m.get("career", {}) as Dictionary).get("ladder", [])
	for id: Variant in ladder:
		if not ev_ids.has(id):
			out.append("career ladder names unknown event '%s'" % id)
	var ent: Variant = m.get("entitlement", {})
	if ent is Dictionary and not bool((ent as Dictionary).get("free", true)):
		var sku: String = str((ent as Dictionary).get("sku", ""))
		if sku.is_empty():
			out.append("a paid city needs entitlement.sku")
		elif not IapCatalog.CITY_PRODUCTS.has(sku):
			out.append("entitlement sku '%s' is not in IapCatalog.CITY_PRODUCTS" % sku)
	if m.has("cash_scale") and not (float(m["cash_scale"]) > 0.0 and float(m["cash_scale"]) <= 1.0):
		out.append("cash_scale must be in (0, 1], got %s" % m["cash_scale"])
	if bool(m.get("default", false)) and str(m["availability"]) != AVAILABLE:
		out.append("the default city must be available")
	return out


static func load_errors() -> PackedStringArray:
	_ensure()
	return _errors


# --- registry ------------------------------------------------------------------

## Every valid city id, menu order.
static func ids() -> Array[String]:
	_ensure()
	return _order.duplicate()


## Cities shown on the city screen, menu order: the finished ones, and where dev_unlocked() also the cities in
## development and the teasers.
static func listed_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in ids():
		var a: String = availability(id)
		if a == AVAILABLE or (a != HIDDEN and dev_unlocked()):
			out.append(id)
	return out


static func has_city(id: String) -> bool:
	_ensure()
	return _cities.has(id)


static func manifest(id: String) -> Dictionary:
	_ensure()
	return _cities.get(id, {})


static func availability(id: String) -> String:
	return str(manifest(id).get("availability", HIDDEN))


static func asset_version(id: String) -> String:
	return str(manifest(id).get("asset_version", ""))


static func country(id: String) -> String:
	return str(manifest(id).get("country", ""))


static func languages(id: String) -> Array:
	return manifest(id).get("languages", [])


static func preview_path(id: String) -> String:
	var p: String = str(manifest(id).get("preview", ""))
	return p if not p.is_empty() and ResourceLoader.exists(p) else ""


## True when the preview image is a real capture from devtools/capture (manifest "preview_is_capture"). The city screen
## never labels a painted or placeholder card as gameplay.
static func preview_is_capture(id: String) -> bool:
	return not preview_path(id).is_empty() and bool(manifest(id).get("preview_is_capture", false))


static func is_free(id: String) -> bool:
	var ent: Variant = manifest(id).get("entitlement", {})
	return not (ent is Dictionary) or bool((ent as Dictionary).get("free", true))


## Store sku of a paid city, "" for a free one.
static func sku(id: String) -> String:
	if is_free(id):
		return ""
	return str((manifest(id)["entitlement"] as Dictionary).get("sku", ""))


## Display price hint for the docs only (USD); the UI shows StoreKit's localized price, never this.
static func proposed_price_usd(id: String) -> float:
	var ent: Variant = manifest(id).get("entitlement", {})
	return float((ent as Dictionary).get("proposed_price_usd", 0.0)) if ent is Dictionary else 0.0


## The city with "default": true (Istanbul).
static func default_city() -> String:
	for id: String in ids():
		if bool(manifest(id).get("default", false)):
			return id
	return DEFAULT_CITY


static func owns(id: String) -> bool:
	if not has_city(id):
		return false
	return is_free(id) or GameState.iap_owns(sku(id))


## Debug builds (editor, tests, CI) may play cities still in development; release builds never do.
static func dev_unlocked() -> bool:
	return dev_override or (OS.is_debug_build() and not release_rules)


static func is_playable(id: String) -> bool:
	match availability(id):
		AVAILABLE:
			return owns(id)
		IN_DEVELOPMENT:
			return dev_unlocked()
	return false


## A city can be sold only when it is finished ("available"), paid and not yet owned.
static func is_purchasable(id: String) -> bool:
	return availability(id) == AVAILABLE and not is_free(id) and not owns(id)


## Cities whose sku the store may offer: finished and paid (owned ones too, so restore and "owned" badges work).
static func sellable_skus() -> Array[String]:
	var out: Array[String] = []
	for id: String in ids():
		if availability(id) == AVAILABLE and not is_free(id):
			out.append(sku(id))
	return out


static func city_of_sku(s: String) -> String:
	for id: String in ids():
		if sku(id) == s:
			return id
	return ""


# --- localized text --------------------------------------------------------------

## Text from a {lang: text} dictionary: the current language, then English, then fallback.
static func pick_text(d: Variant, fallback: String = "") -> String:
	if not (d is Dictionary):
		return fallback
	var lang: String = Settings.language
	return str((d as Dictionary).get(lang, (d as Dictionary).get("en", fallback)))


static func display_name(id: String) -> String:
	return pick_text(manifest(id).get("names", {}), id)


static func country_name(id: String) -> String:
	return pick_text(manifest(id).get("country_names", {}), country(id))


static func tagline(id: String) -> String:
	return pick_text(manifest(id).get("tagline", {}), "")


## City string table entry (event names etc.), "" when the city has no such key.
static func city_text(id: String, key: String) -> String:
	var strings: Dictionary = manifest(id).get("strings", {})
	return pick_text(strings.get(key), "") if strings.has(key) else ""


## A string key from any city's table (I18n.t falls back here): "" when no city has it.
static func find_text(key: String) -> String:
	for id: String in ids():
		var strings: Dictionary = manifest(id).get("strings", {})
		if strings.has(key):
			return pick_text(strings[key], "")
	return ""


# --- tracks ---------------------------------------------------------------------------

static func tracks(id: String) -> Array:
	return manifest(id).get("tracks", [])


static func track(id: String, track_id: String) -> Dictionary:
	for t: Dictionary in tracks(id):
		if str(t["id"]) == track_id:
			return t
	return {}


static func playable_tracks(id: String) -> Array:
	return tracks(id).filter(func(t: Dictionary) -> bool: return str(t.get("state", TRACK_PLANNED)) == TRACK_PLAYABLE)


static func track_name(id: String, track_id: String) -> String:
	return pick_text(track(id, track_id).get("names", {}), track_id)


# --- events and career ---------------------------------------------------------------

static func _inline_events(m: Dictionary) -> Array:
	return m.get("events", []) if str(m.get("events_source", "inline")) == "inline" else []


## City of an event id: the inline owner, the default city for EventCatalog events, "" when unknown.
static func city_of_event(event_id: String) -> String:
	_ensure()
	if _event_city.has(event_id):
		return str(_event_city[event_id])
	return default_city() if EventCatalog.index_of(event_id) >= 0 else ""


static func is_city_event(event_id: String) -> bool:
	_ensure()
	return _event_city.has(event_id)


## The inline event dictionary in EventCatalog's schema ("track" resolved to the scene path), {} when unknown.
static func city_event(event_id: String) -> Dictionary:
	_ensure()
	if not _event_city.has(event_id):
		return {}
	var cid: String = _event_city[event_id]
	for ev: Dictionary in _inline_events(_cities[cid]):
		if str(ev["id"]) == event_id:
			var out: Dictionary = ev.duplicate(true)
			out["track"] = str(track(cid, str(ev["track_id"])).get("scene", ""))
			out["city"] = cid
			return out
	return {}


## Event ids of a city in career order. Istanbul: the EventCatalog ladder.
static func event_ids(id: String) -> Array[String]:
	var out: Array[String] = []
	if str(manifest(id).get("events_source", "inline")) == "event_catalog":
		for i: int in EventCatalog.count():
			out.append(EventCatalog.id_at(i))
		return out
	var ladder: Array = (manifest(id).get("career", {}) as Dictionary).get("ladder", [])
	if not ladder.is_empty():
		out.assign(ladder)
		return out
	for ev: Dictionary in _inline_events(manifest(id)):
		out.append(str(ev["id"]))
	return out


## Events whose track is built ("playable") and therefore raceable now.
## Career cash scale of a city pack's events (manifest "cash_scale", default 1.0). Reputation and XP are not scaled, so
## unlocks and the ladder pace do not move; only the cash a pack adds to the shared garage economy does (BLOCKERS B32).
static func cash_scale_of_event(event_id: String) -> float:
	var city: String = city_of_event(event_id)
	if city.is_empty():
		return 1.0
	return clampf(float(manifest(city).get("cash_scale", 1.0)), 0.01, 1.0)


static func raceable_event_ids(id: String) -> Array[String]:
	var out: Array[String] = []
	for eid: String in event_ids(id):
		var ev: Dictionary = EventCatalog.find(eid)
		var tid: String = str(ev.get("track_id", ""))
		if tid.is_empty() or str(track(id, tid).get("state", TRACK_PLANNED)) == TRACK_PLAYABLE:
			out.append(eid)
	return out


static func event_name(event_id: String) -> String:
	var cid: String = city_of_event(event_id)
	if is_city_event(event_id):
		var t: String = city_text(cid, "event.%s.name" % event_id)
		return t if not t.is_empty() else event_id
	return I18n.t(EventCatalog.name_key(event_id))


## Unlock rule of a city event: the city is playable, its track is built, and the event before it in the city ladder
## has a podium (a win when it closes a city chapter, "boss": true). The first event of a city is open.
static func is_city_event_unlocked(event_id: String) -> bool:
	var cid: String = city_of_event(event_id)
	if cid.is_empty() or not is_playable(cid):
		return false
	if not raceable_event_ids(cid).has(event_id):
		return false
	if GameState.event_stars(event_id) >= 1 or bool(city_event(event_id).get("open", false)):
		return true
	var ladder: Array[String] = raceable_event_ids(cid)
	var i: int = ladder.find(event_id)
	if i <= 0:
		return i == 0
	var prev: String = ladder[i - 1]
	if bool(city_event(prev).get("boss", false)):
		return int(GameState.career_record(prev).get("best_position", 0)) == 1
	return GameState.event_stars(prev) >= 2


## Career progress of a city: Vector2i(events with at least one star, events in the ladder).
static func progress(id: String) -> Vector2i:
	var ids_: Array[String] = event_ids(id)
	var done: int = 0
	for eid: String in ids_:
		if GameState.event_stars(eid) >= 1:
			done += 1
	return Vector2i(done, ids_.size())
