class_name DistrictCatalog
extends RefCounted
## City domination: one district per career chapter (EventCatalog "chapter" 1-4). A rival crew holds each district.
## The chapter's ladder races are the qualification races, its boss race is the fight with the crew's leader, and a
## boss win makes the district the player's for good (GameState "owned_districts").
## The leader's name is the boss event's "boss_rival" key. In the boss race the leader drives "leader_car" with every
## performance part at "tune" (GarageStats.tuned_spec), so a boss is a stronger car, not only a name.
## "rep": reputation needed before the boss can be challenged. "cash" and "car" are paid once, on the conquest;
## a car the player already owns pays half its price instead.
## Economy note: 33 000 cash and one 16 000 car over a career keep tools/economy_sim.py inside its 1.5-2.0 band.

const STATUS_LOCKED: String = "locked"  ## the district before it is not owned yet
const STATUS_CONTESTED: String = "contested"  ## open: qualification races running, the boss not yet reachable
const STATUS_CHALLENGE: String = "challenge"  ## the boss race is open
const STATUS_OWNED: String = "owned"
const STATUS_DEFEND: String = "defend"  ## owned, and the crew wants it back: the defence race is due

## District defence: this many finished career races after a conquest (or after the last defence) the rival crew
## challenges the district back. The defence race is the district's boss race against the leader's tuned car: a win
## keeps the district and restarts the count, any other finish loses it until the boss is beaten again. The conquest
## reward is paid only the first time (GameState "districts_paid"). Until the defence race is run, nothing is lost.
const DEFENCE_AFTER_RACES: int = 12

const DISTRICTS: Array[Dictionary] = [
	{"id": 1, "rep": 250, "boss": "overpass_duel", "leader_car": "arden_havoc", "tune": 1, "cash": 3000, "car": "arden_havoc"},
	{"id": 2, "rep": 1500, "boss": "bogaz_duel", "leader_car": "kestrel_gtr", "tune": 2, "cash": 6000},
	{"id": 3, "rep": 3000, "boss": "maslak_duel", "leader_car": "kestrel_vanta", "tune": 3, "cash": 9000},
	{"id": 4, "rep": 5500, "boss": "istanbul_championship", "leader_car": "bosfor_yildirim", "tune": 3, "cash": 15000},
]


static func count() -> int:
	return DISTRICTS.size()


## The district dictionary for id (1-based), or an empty one.
static func find(id: int) -> Dictionary:
	return DISTRICTS[id - 1] if id >= 1 and id <= DISTRICTS.size() else {}


## District of an event: its chapter. 0 for the modes and pursuit tail and for unknown ids.
static func of_event(event_id: String) -> int:
	var d: int = EventCatalog.chapter_of(event_id)
	return d if d <= DISTRICTS.size() else 0


## The district whose boss race is event_id, 0 when the event is not a boss race.
static func of_boss(event_id: String) -> int:
	for d: Dictionary in DISTRICTS:
		if d["boss"] == event_id:
			return int(d["id"])
	return 0


static func boss_id(id: int) -> String:
	return str(find(id).get("boss", ""))


static func rep_needed(id: int) -> int:
	return int(find(id).get("rep", 0))


static func name_key(id: int) -> String:
	return "district.%d.name" % id


static func crew_key(id: int) -> String:
	return "district.%d.crew" % id


## i18n key of the district leader's name: the boss rival of the boss race.
static func leader_key(id: int) -> String:
	return str(EventCatalog.find(boss_id(id)).get("boss_rival", ""))


## The ladder races of the district without its boss race, in ladder order.
static func qualifiers(id: int) -> Array[String]:
	var out: Array[String] = []
	for i: int in EventCatalog.count():
		var ev: String = EventCatalog.id_at(i)
		if EventCatalog.chapter_of(ev) == id and not EventCatalog.is_boss(ev):
			out.append(ev)
	return out


## Qualification races passed: a podium (2 stars), or any finish on a save that keeps the old 1-star rule.
static func qualifiers_passed(id: int) -> int:
	var need: int = 1 if bool(GameState.profile.get("legacy_unlocks", false)) else 2
	var n: int = 0
	for ev: String in qualifiers(id):
		if GameState.event_stars(ev) >= need:
			n += 1
	return n


## Finished career races since district id was taken or last defended (0 when it is not owned).
static func races_held(id: int, p: Dictionary = {}) -> int:
	if p.is_empty():
		p = GameState.profile
	if not (p["owned_districts"] as Array).has(id):
		return 0
	var races: int = int((p["stats"] as Dictionary)["races"])
	return maxi(races - int((p["district_clock"] as Dictionary).get(str(id), races)), 0)


## True when the rival crew has challenged an owned district back and the defence race is due.
static func under_attack(id: int, p: Dictionary = {}) -> bool:
	return races_held(id, p) >= DEFENCE_AFTER_RACES


static func status(id: int) -> String:
	if GameState.owns_district(id):
		return STATUS_DEFEND if under_attack(id) else STATUS_OWNED
	if GameState.is_event_unlocked(boss_id(id)):
		return STATUS_CHALLENGE
	var q: Array[String] = qualifiers(id)
	if not q.is_empty() and GameState.is_event_unlocked(q[0]):
		return STATUS_CONTESTED
	return STATUS_LOCKED


## Boss setup for a race: {"car": leader car id, "tune": part level}; empty when event_id is not a boss race or the
## leader's car is not in the build.
static func boss_setup(event_id: String) -> Dictionary:
	var d: Dictionary = find(of_boss(event_id))
	if d.is_empty() or not CarCatalog.is_available(str(d["leader_car"])):
		return {}
	return {"car": str(d["leader_car"]), "tune": int(d["tune"])}


## The event to start from the map: the boss race when it is open and not won, else the first qualification race
## without a pass, else the boss race.
static func next_event(id: int) -> String:
	var boss: String = boss_id(id)
	if GameState.is_event_unlocked(boss) and (not GameState.owns_district(id) or under_attack(id)):
		return boss
	var need: int = 1 if bool(GameState.profile.get("legacy_unlocks", false)) else 2
	for ev: String in qualifiers(id):
		if GameState.event_stars(ev) < need:
			return ev
	return boss


# --- milestones and completion ---------------------------------------------------------------------------

## Career milestones, all read from the profile: {"id", "stat", "target", "cash"}. Text key: "milestone.<id>".
## "cash" is paid once when the milestone is reached (GameState.claim_milestones, "milestones_paid"): 43 000 in all,
## under 4 % of a three-star career, so the 1.5-2.0 cost band of test_economy holds.
const MILESTONES: Array[Dictionary] = [
	{"id": "first_win", "stat": "wins", "target": 1, "cash": 1000},
	{"id": "wins_10", "stat": "wins", "target": 10, "cash": 3000},
	{"id": "wins_50", "stat": "wins", "target": 50, "cash": 8000},
	{"id": "district_1", "stat": "districts", "target": 1, "cash": 2000},
	{"id": "district_all", "stat": "districts", "target": 4, "cash": 10000},
	{"id": "cars_5", "stat": "cars", "target": 5, "cash": 3000},
	{"id": "level_10", "stat": "level", "target": 10, "cash": 4000},
	{"id": "stars_all", "stat": "stars", "target": 0, "cash": 12000},  ## target 0 = every star of the catalog
]


## Current value of a milestone stat in profile p (the live profile when p is empty).
static func stat(stat_id: String, p: Dictionary = {}) -> int:
	if p.is_empty():
		p = GameState.profile
	match stat_id:
		"wins":
			return int((p["stats"] as Dictionary)["wins"])
		"districts":
			return (p["owned_districts"] as Array).size()
		"cars":
			return (p["owned_cars"] as Array).size()
		"level":
			return GameState.level_for_xp(int(p["xp"]))
		"stars":
			var n: int = 0
			for i: int in EventCatalog.count():
				n += int(((p["career"] as Dictionary).get(EventCatalog.id_at(i), {}) as Dictionary).get("stars", 0))
			return n
	return 0


## [value, target] of milestone m; done when value >= target.
static func milestone_progress(m: Dictionary, p: Dictionary = {}) -> Array[int]:
	var target: int = int(m["target"])
	if target <= 0:
		target = EventCatalog.count() * GameState.MAX_STARS
	return [mini(stat(str(m["stat"]), p), target), target]


static func milestone_cash(id: String) -> int:
	for m: Dictionary in MILESTONES:
		if m["id"] == id:
			return int(m["cash"])
	return 0


## Ids of the milestones profile p has reached and not been paid for yet.
static func milestones_due(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in MILESTONES:
		var prog: Array[int] = milestone_progress(m, p)
		if prog[0] >= prog[1] and not (p["milestones_paid"] as Array).has(m["id"]):
			out.append(str(m["id"]))
	return out


static func milestones_done() -> int:
	var n: int = 0
	for m: Dictionary in MILESTONES:
		var p: Array[int] = milestone_progress(m)
		if p[0] >= p[1]:
			n += 1
	return n


## Whole-game completion in percent: the mean of stars earned, districts owned and cars owned.
static func completion_pct() -> int:
	var stars: float = float(GameState.total_stars()) / float(maxi(EventCatalog.count() * GameState.MAX_STARS, 1))
	var districts: float = float(GameState.owned_districts().size()) / float(count())
	var cars: Array[String] = CarCatalog.available_ids()
	var owned: int = 0
	for id: String in cars:
		if GameState.has_car(id):
			owned += 1
	return roundi(100.0 * (stars + districts + float(owned) / float(maxi(cars.size(), 1))) / 3.0)
