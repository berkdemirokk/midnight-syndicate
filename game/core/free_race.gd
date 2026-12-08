extends RefCounted
## Free race: a replay race on any track the career has opened. The player picks the track, the time of day, the
## direction and the rival count; the race runs with the garage's selected car. It pays 25% of the base event's cash by
## finishing place, with no stars, no rep and no career record (GameState._record_free). The "base event" of a track is
## the best-paying unlocked ladder race on it: it lends the laps, the rival skills, the rival class and the reward.
## No class_name and no GameState reference: GameState preloads this file, the store is handed in as an argument.

const EVENT_ID: String = "free_race"  ## RaceConfig.event_id of every free race: GameState.record_result routes it
const PAYOUT: float = 0.25
const TODS: PackedStringArray = ["day", "sunset", "night"]
const MIN_RIVALS: int = 1
const MAX_RIVALS: int = 5
const DEFAULT_RIVALS: int = 3
## Track keys in menu order. "arden" is the default city (no "track" in the event), the other two name their scene.
const CUP_CLASSES: PackedStringArray = ["classic", "hatch"]  ## the open cups run one car class: not a base for a free race
const TRACKS: PackedStringArray = ["arden", "maslak", "bogaz", "galata", "yildirim", "dolapdere", "taksim", "nisantasi"]
## Device-test builds (tag ios-perf-N in build-ios.yml) carry this export feature: every track is open for the owner's
## perf run. The repo's iOS preset, and so the App Store build, never has it (tests/test_export_perf_build.gd).
const PERF_FEATURE: String = "perf_build"
static var open_all: bool = OS.has_feature(PERF_FEATURE)  ## tests flip it; the game reads it as set at load
const TRACK_NAME_KEYS: Dictionary = {"arden": "place.arden", "maslak": "place.maslak", "bogaz": "place.bogaz", "galata": "place.galata", "yildirim": "place.yildirim", "dolapdere": "place.dolapdere", "taksim": "place.taksim", "nisantasi": "place.nisantasi"}


## "arden", "maslak" or "bogaz" for an event dictionary.
static func track_of(ev: Dictionary) -> String:
	var scene: String = str(ev.get("track", ""))
	if scene.contains("maslak"):
		return "maslak"
	if scene.contains("galata"):
		return "galata"
	if scene.contains("yildirim"):
		return "yildirim"
	if scene.contains("dolapdere"):
		return "dolapdere"
	if scene.contains("taksim"):
		return "taksim"
	if scene.contains("nisantasi"):
		return "nisantasi"
	return "bogaz" if scene.contains("bogaz") else "arden"


## The base event of a track: the unlocked, non-pursuit race (2+ rivals) with the highest reward multiplier. "" when
## nothing on the track is unlocked. store: the GameState to ask (is_event_unlocked). open_all skips the unlock check.
static func base_event(store: Object, track: String) -> String:
	var best: String = ""
	var best_mult: float = -1.0
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var ev: Dictionary = EventCatalog.find(id)
		if track_of(ev) != track or bool(ev.get("pursuit", false)) or EventCatalog.mode_of(id) != RaceConfig.MODE_RACE:
			continue
		if CUP_CLASSES.has(str(ev.get("cls", ""))) or (ev.get("skills", []) as Array).size() < 2 or not (open_all or bool(store.call("is_event_unlocked", id))):
			continue
		if float(ev.get("mult", 1.0)) > best_mult:
			best_mult = float(ev.get("mult", 1.0))
			best = id
	return best


## Track keys that have a base event, in TRACKS order.
static func available_tracks(store: Object) -> Array[String]:
	var out: Array[String] = []
	for t: String in TRACKS:
		if not base_event(store, t).is_empty():
			out.append(t)
	return out


## Cash for finishing in position (1-based) when the base event is base; 0 past the reward table.
static func payout(base: String, position: int, reward_table: PackedInt32Array) -> int:
	if position < 1 or position > reward_table.size():
		return 0
	return roundi(float(reward_table[position - 1]) * EventCatalog.reward_multiplier(base) * PAYOUT)


## The RaceConfig of a free race, or null for an unavailable track or a bad option. The base event lends laps, rival
## skills (cut or padded to rivals) and rival class; everything the player chose overrides it.
static func build(store: Object, track: String, tod: String, reverse: bool, rivals: int) -> RaceConfig:
	var base: String = base_event(store, track)
	if base.is_empty() or not TODS.has(tod) or rivals < MIN_RIVALS or rivals > MAX_RIVALS:
		return null
	var cfg: RaceConfig = EventCatalog.config_for(base)
	var skills := PackedFloat32Array()
	var lent: PackedFloat32Array = cfg.opponent_skills
	for i: int in rivals:
		skills.append(lent[mini(i, lent.size() - 1)])
	cfg.opponent_skills = skills
	cfg.opponent_count = rivals
	cfg.event_id = EVENT_ID
	cfg.boss_rival_key = ""
	cfg.time_of_day = tod
	cfg.weather = ""
	cfg.reverse_route = reverse
	return cfg


## What GameState keeps while a free race runs (read by record_result for EVENT_ID).
static func context(store: Object, track: String, tod: String, reverse: bool, rivals: int) -> Dictionary:
	return {"base": base_event(store, track), "track": track, "tod": tod, "reverse": reverse, "rivals": rivals}
