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
## Side districts (ids above MAIN_DISTRICTS) are not career chapters: they name their "qualifiers" (open events on
## their own track), their boss opens with the reputation and a podium in every qualifier, and "from" is the district
## the map draws their route from. Galata (5): its races are mid-career (street to gt pools), so its leader asks for
## 4 000 reputation, between Maslak (3 000) and the City Crown (5 500): a second late target that the final
## championship does not depend on. Reward 12 000, between the two as well.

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
## Shared defence queue (balance patch B34, 2026-12-02, owner approval pending): at most one district is challenged at a
## time, the one held longest, and after any defence race (won or lost) the next challenge waits this many finished
## career races, whatever the number of districts owned. At most 1 race in DEFENCE_COOLDOWN_RACES + 1 is a defence
## (about 11 %), instead of nine defences every twelve races with all nine districts owned. Profile "defence_clock".
const DEFENCE_COOLDOWN_RACES: int = 8

const DISTRICTS: Array[Dictionary] = [
	{"id": 1, "rep": 250, "boss": "overpass_duel", "leader_car": "arden_havoc", "tune": 1, "cash": 3000, "car": "arden_havoc"},
	{"id": 2, "rep": 1500, "boss": "bogaz_duel", "leader_car": "noctra_azure", "tune": 2, "cash": 6000},
	{"id": 3, "rep": 3000, "boss": "maslak_duel", "leader_car": "kestrel_apex", "tune": 3, "cash": 9000},
	{"id": 4, "rep": 5500, "boss": "istanbul_championship", "leader_car": "kestrel_revenant", "tune": 3, "cash": 15000},
	{"id": 5, "rep": 4000, "boss": "galata_duel", "leader_car": "kestrel_apex", "tune": 2, "cash": 12000, "from": 3,
		"qualifiers": ["galata_sprint", "galata_circuit", "galata_night"]},
	# Yildirim (6): the starting region, street-class races open from the first launch. Its leader asks for 300 reputation
	# (early, below City 01's chapter 2), drives the street-class Sable at part level 1; reward 3 000 (economy band holds:
	# test_economy). Drawn from City 01 on the map.
	{"id": 6, "rep": 300, "boss": "yildirim_duel", "leader_car": "noctra_sable", "tune": 1, "cash": 3000, "from": 1,
		"qualifiers": ["yildirim_simit", "yildirim_isinma", "yildirim_cumba_sprint", "yildirim_dolmus"]},
	# Dolapdere (7): the hill loop, opened by racing the Yildirim duel. Its leader asks for 1 500 reputation (the chapter 2
	# level, design README), drives a level 2 Noctra Azure; reward 9 000. Drawn from Yildirim.
	{"id": 7, "rep": 1500, "boss": "dolapdere_duel", "leader_car": "noctra_azure", "tune": 2, "cash": 9000, "from": 6,
		"qualifiers": ["dolapdere_sprint", "dolapdere_hill_tt", "dolapdere_reverse", "dolapdere_circuit"]},
	# Taksim (8): the ridge hub, opened by racing the Dolapdere duel. Leader asks for 2 500 reputation, drives a level 2
	# Noctra Azure (gt); reward 10 000. Drawn from Dolapdere.
	{"id": 8, "rep": 2500, "boss": "taksim_duel", "leader_car": "noctra_azure", "tune": 2, "cash": 10000, "from": 7,
		"qualifiers": ["taksim_sprint", "taksim_time_attack", "taksim_circuit", "taksim_reverse"]},
	# Nisantasi (9): the prestige district, opened by racing the Taksim duel. Leader asks for 4 500 reputation (design README),
	# drives a level 2 Kestrel Apex; reward 14 000. Drawn from Taksim.
	{"id": 9, "rep": 4500, "boss": "nisantasi_duel", "leader_car": "kestrel_apex", "tune": 2, "cash": 14000, "from": 8,
		"qualifiers": ["nisantasi_time_attack", "nisantasi_sprint", "nisantasi_reverse", "nisantasi_elite"]},
]
const MAIN_DISTRICTS: int = 4  ## the career chapters; the districts after them are side districts


static func count() -> int:
	return DISTRICTS.size()


## The district dictionary for id (1-based), or an empty one.
static func find(id: int) -> Dictionary:
	return DISTRICTS[id - 1] if id >= 1 and id <= DISTRICTS.size() else {}


## District of an event: its chapter. 0 for the modes and pursuit tail and for unknown ids.
static func of_event(event_id: String) -> int:
	var d: int = EventCatalog.chapter_of(event_id)
	if d >= 1 and d <= MAIN_DISTRICTS:
		return d
	for side: Dictionary in DISTRICTS:
		if side.has("qualifiers") and (side["boss"] == event_id or (side["qualifiers"] as Array).has(event_id)):
			return int(side["id"])
	return 0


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
	if find(id).has("qualifiers"):  # a side district names its own
		out.assign(find(id)["qualifiers"])
		return out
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


## Qualification races a side district's boss still asks for (a podium in each); 0 for every other event. The career
## chapters need no such gate: the ladder itself reaches their boss only through every race before it.
static func qualifiers_missing(event_id: String) -> int:
	var id: int = of_boss(event_id)
	if not find(id).has("qualifiers"):
		return 0
	return qualifiers(id).size() - qualifiers_passed(id)


## The district a conquest of id opens on the map: the next career chapter, 0 after the last one and for side districts.
static func opens(id: int) -> int:
	return id + 1 if id < MAIN_DISTRICTS else 0


## The district the map draws the route to id from.
static func route_from(id: int) -> int:
	return int(find(id).get("from", id - 1))


## Finished career races since district id was taken or last defended (0 when it is not owned).
static func races_held(id: int, p: Dictionary = {}) -> int:
	if p.is_empty():
		p = GameState.profile
	if not (p["owned_districts"] as Array).has(id):
		return 0
	var races: int = int((p["stats"] as Dictionary)["races"])
	return maxi(races - int((p["district_clock"] as Dictionary).get(str(id), races)), 0)


## True when the rival crew has challenged an owned district back and the defence race is due. Only the district
## attacker() names can be: one defence at a time (DEFENCE_COOLDOWN_RACES).
static func under_attack(id: int, p: Dictionary = {}) -> bool:
	return id > 0 and attacker(p) == id


## The one owned district the rival crews challenge now, or 0: the district held longest among those held for
## DEFENCE_AFTER_RACES or more (ties: the lower id), once DEFENCE_COOLDOWN_RACES finished career races passed since
## the last defence race.
static func attacker(p: Dictionary = {}) -> int:
	if p.is_empty():
		p = GameState.profile
	var races: int = int((p["stats"] as Dictionary)["races"])
	if races - int(p.get("defence_clock", 0)) < DEFENCE_COOLDOWN_RACES:
		return 0
	var best: int = 0
	var best_held: int = DEFENCE_AFTER_RACES - 1
	for d: Variant in p["owned_districts"]:
		var id: int = int(d)
		var held: int = races_held(id, p)
		if held > best_held or (held == best_held and best > 0 and id < best):
			best = id
			best_held = held
	return best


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
## One-time garage awards at 150 and 210 stars fund the two extra builds without raising replay income.
const MILESTONES: Array[Dictionary] = [
	{"id": "first_win", "stat": "wins", "target": 1, "cash": 1000},
	{"id": "wins_10", "stat": "wins", "target": 10, "cash": 3000},
	{"id": "wins_50", "stat": "wins", "target": 50, "cash": 8000},
	{"id": "district_1", "stat": "districts", "target": 1, "cash": 2000},
	{"id": "district_all", "stat": "districts", "target": -1, "cash": 10000},  ## target -1 = every district of the catalog
	{"id": "cars_5", "stat": "cars", "target": 5, "cash": 3000},
	{"id": "level_10", "stat": "level", "target": 10, "cash": 4000},
	{"id": "garage_150", "stat": "stars", "target": 150, "cash": 120000},
	{"id": "garage_210", "stat": "stars", "target": 210, "cash": 180000},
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
	if p.is_empty():
		p = GameState.profile
	var target: int = int(m["target"])
	if target < 0:
		target = count()
	elif target == 0:
		target = EventCatalog.count() * GameState.MAX_STARS
	# A milestone a save reached under an older catalog stays reached ("milestone_grants", set by the save migration):
	# a player who owned all four districts before Galata was added keeps "rule the city".
	if (p.get("milestone_grants", []) as Array).has(m["id"]):
		return [target, target]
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
