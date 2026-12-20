extends RefCounted
## One-time goals, defined as data. Progress is read from the profile (career records, garage, stats and the "goals"
## block), so a goal a veteran already met completes on the next check. GameState marks goals done after every state
## change and pays the cash on claim_goals() (the results screen and the goals list claim). No class_name: preloaded
## by GameState, which keeps the autoload free of a class-cache dependency.
## kinds: wins, podium (chapter), drift_score, pursuit, boss, cars, max_upgrade, reverse, night_rain_win, classic_win,
## three_stars, free_races. "target" defaults to 1, "cash" is the reward.

const MAX_UPGRADE_LEVEL: int = 5  ## GameState.MAX_UPGRADE_LEVEL (a test keeps the two equal; no autoload reference here)
const MAX_STARS: int = 3
const PODIUM_PLACES: int = 3

const GOALS: Array[Dictionary] = [
	{"id": "first_win", "kind": "wins", "cash": 1000},
	{"id": "podium_ch1", "kind": "podium", "chapter": 1, "cash": 1000},
	{"id": "podium_ch2", "kind": "podium", "chapter": 2, "cash": 1500},
	{"id": "podium_ch3", "kind": "podium", "chapter": 3, "cash": 2000},
	{"id": "podium_ch4", "kind": "podium", "chapter": 4, "cash": 2500},
	{"id": "drift_1000", "kind": "drift_score", "target": 1000, "cash": 2000},
	{"id": "escape", "kind": "pursuit", "cash": 2000},
	{"id": "beat_boss", "kind": "boss", "cash": 3000},
	{"id": "own_5", "kind": "cars", "target": 5, "cash": 2500},
	{"id": "max_upgrade", "kind": "max_upgrade", "cash": 2000},
	{"id": "reverse_finish", "kind": "reverse", "cash": 1500},
	{"id": "night_rain_win", "kind": "night_rain_win", "cash": 2500},
	{"id": "classic_win", "kind": "classic_win", "cash": 2000},
	{"id": "stars_10", "kind": "three_stars", "target": 10, "cash": 4000},
	{"id": "free_5", "kind": "free_races", "target": 5, "cash": 1500},
	{"id": "stars_35", "kind": "three_stars", "target": 35, "cash": 50000},
	{"id": "stars_55", "kind": "three_stars", "target": 55, "cash": 110000},
	{"id": "stars_70", "kind": "three_stars", "target": 70, "cash": 125000},
	{"id": "stars_73", "kind": "three_stars", "target": 73, "cash": 180000},
]


static func count() -> int:
	return GOALS.size()


static func id_at(index: int) -> String:
	return str(GOALS[index]["id"])


static func find(id: String) -> Dictionary:
	for g: Dictionary in GOALS:
		if g["id"] == id:
			return g
	return {}


static func name_key(id: String) -> String:
	return "goal.%s.name" % id


static func desc_key(id: String) -> String:
	return "goal.%s.desc" % id


static func reward(id: String) -> int:
	return int(find(id).get("cash", 0))


static func target(id: String) -> int:
	return int(find(id).get("target", 1))


## Ids of goals whose condition holds in profile and that are not in profile["goals"]["done"] yet.
static func pending(profile: Dictionary) -> Array[String]:
	var done: Array = (profile.get("goals", {}) as Dictionary).get("done", [])
	var out: Array[String] = []
	for g: Dictionary in GOALS:
		var id: String = g["id"]
		if not done.has(id) and is_met(id, profile):
			out.append(id)
	return out


static func is_met(id: String, profile: Dictionary) -> bool:
	var p: Vector2i = progress(id, profile)
	return p.x >= p.y


## (current, target) of a goal read from the profile; current never exceeds target. (0, 1) for an unknown id.
static func progress(id: String, profile: Dictionary) -> Vector2i:
	var g: Dictionary = find(id)
	if g.is_empty():
		return Vector2i(0, 1)
	var tgt: int = int(g.get("target", 1))
	var career: Dictionary = profile.get("career", {}) as Dictionary
	var extra: Dictionary = profile.get("goals", {}) as Dictionary
	var flags: Dictionary = extra.get("flags", {}) as Dictionary
	var cur: int = 0
	match str(g["kind"]):
		"wins":
			cur = int((profile.get("stats", {}) as Dictionary).get("wins", 0))
		"podium":
			cur = _count(career, func(_id: String, ev: Dictionary, rec: Dictionary) -> bool:
				return int(ev.get("chapter", 0)) == int(g["chapter"]) and not ev.has("star_times") and _placed(rec, PODIUM_PLACES))
		"drift_score":
			for id2: Variant in career:
				if EventCatalog.is_score_event(str(id2)):
					cur = maxi(cur, int(float((career[id2] as Dictionary).get("best_score", 0.0))))
		"pursuit":
			cur = _count(career, func(_id: String, ev: Dictionary, _rec: Dictionary) -> bool: return bool(ev.get("pursuit", false)))
		"boss":
			cur = _count(career, func(_id: String, ev: Dictionary, rec: Dictionary) -> bool: return bool(ev.get("boss", false)) and _placed(rec, 1))
		"cars":
			cur = (profile.get("owned_cars", []) as Array).size()
		"max_upgrade":
			for setup: Variant in (profile.get("car_setups", {}) as Dictionary).values():
				for lvl: Variant in ((setup as Dictionary).get("upgrades", {}) as Dictionary).values():
					if int(lvl) >= MAX_UPGRADE_LEVEL:
						cur = 1
		"reverse":
			cur = 1 if bool(flags.get("reverse", false)) else _count(career, func(_id: String, ev: Dictionary, _rec: Dictionary) -> bool: return bool(ev.get("reverse", false)))
		"night_rain_win":
			cur = 1 if bool(flags.get("night_rain_win", false)) else _count(career, func(_id: String, ev: Dictionary, rec: Dictionary) -> bool:
				return str(ev.get("tod", "")) == "night" and str(ev.get("weather", "")) != "dry" and not bool(ev.get("pursuit", false)) \
					and (ev.get("skills", []) as Array).size() > 0 and _placed(rec, 1))
		"classic_win":
			cur = _count(career, func(id: String, _ev: Dictionary, rec: Dictionary) -> bool: return id == "classic_cup" and _placed(rec, 1))
		"three_stars":
			for event_id: String in career:
				var record: Variant = career[event_id]
				if record is Dictionary and int(record.get("stars", 0)) >= MAX_STARS and not EventCatalog.find(event_id).is_empty():
					cur += 1
		"free_races":
			cur = int(extra.get("free_races", 0))
	return Vector2i(clampi(cur, 0, tgt), tgt)


## Number of career records whose event passes matcher(id, event_dict, record).
static func _count(career: Dictionary, matcher: Callable) -> int:
	var n: int = 0
	for id: Variant in career:
		var rec: Variant = career[id]
		if rec is Dictionary and bool(matcher.call(str(id), EventCatalog.find(str(id)), rec)):
			n += 1
	return n


static func _placed(rec: Dictionary, best_at_most: int) -> bool:
	var pos: int = int(rec.get("best_position", 0))
	return pos >= 1 and pos <= best_at_most
