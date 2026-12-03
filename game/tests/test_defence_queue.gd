extends "res://tests/test_case.gd"
## Shared defence queue (BLOCKERS B34 balance patch): one district is challenged at a time, the one held longest; after
## a defence race the next challenge waits DistrictCatalog.DEFENCE_COOLDOWN_RACES career races; over a long run with
## every district owned, defences stay below 20 % of the races. Ownership is never lost without a defence race.

const PROFILE: String = "user://test_defence_queue_profile.json"

var _saved_path: String = ""


func _begin() -> void:
	_saved_path = GameState.save_path
	_wipe(PROFILE)
	GameState.open_profile(PROFILE)
	GameState.reset_profile()


func _end() -> void:
	_wipe(PROFILE)
	GameState.open_profile(_saved_path)


func _wipe(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp", path + ".bak.tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Every district owned, conquered in id order (district 1 held longest), on the given race count clock.
func _own_all() -> void:
	var p: Dictionary = GameState.profile
	var races: int = int((p["stats"] as Dictionary)["races"])
	for id: int in range(1, DistrictCatalog.count() + 1):
		(p["owned_districts"] as Array).append(id)
		(p["districts_paid"] as Array).append(id)
		(p["district_clock"] as Dictionary)[str(id)] = races + id - 1


func _race(n: int) -> void:
	for i: int in n:
		GameState.record_result("wharf_sprint", 120.0, 4)


func _attacked() -> Array[int]:
	var out: Array[int] = []
	for id: int in range(1, DistrictCatalog.count() + 1):
		if DistrictCatalog.under_attack(id):
			out.append(id)
	return out


func test_one_district_at_a_time() -> void:
	_begin()
	_own_all()
	_race(DistrictCatalog.DEFENCE_AFTER_RACES + DistrictCatalog.count())
	var a: Array[int] = _attacked()
	check(a.size() == 1, "every district is past its count but one is challenged, got %s" % str(a))
	check(a == [1] and DistrictCatalog.attacker() == 1, "the district held longest goes first, got %s" % str(a))
	check(DistrictCatalog.status(2) == DistrictCatalog.STATUS_OWNED, "the others read as owned, not defend")
	check((GameState.profile["owned_districts"] as Array).size() == DistrictCatalog.count(), "nothing is lost while waiting")
	_end()


func test_cooldown_after_a_defence() -> void:
	_begin()
	_own_all()
	_race(DistrictCatalog.DEFENCE_AFTER_RACES + DistrictCatalog.count())
	var r: Dictionary = GameState.record_result(DistrictCatalog.boss_id(1), 100.0, 1)
	check(int(r.get("defended", 0)) == 1, "the defence race of district 1 is won")
	check(_attacked().is_empty(), "no challenge right after a defence")
	_race(DistrictCatalog.DEFENCE_COOLDOWN_RACES - 1)
	check(_attacked().is_empty(), "one race short of the cooldown: quiet")
	_race(1)
	check(_attacked() == [2], "after the cooldown the next longest-held district is challenged, got %s" % str(_attacked()))
	_end()


func test_a_lost_defence_also_starts_the_cooldown() -> void:
	_begin()
	_own_all()
	_race(DistrictCatalog.DEFENCE_AFTER_RACES + DistrictCatalog.count())
	var r: Dictionary = GameState.record_result(DistrictCatalog.boss_id(1), 100.0, 3)
	check(int(r.get("lost", 0)) == 1 and not GameState.owns_district(1), "a lost defence loses the district")
	check(_attacked().is_empty(), "the next challenge waits for the cooldown")
	_end()


func test_boss_replay_at_the_last_quiet_race_is_not_a_defence() -> void:
	_begin()
	GameState.add_rep(DistrictCatalog.rep_needed(1))
	GameState.record_result("overpass_duel", 100.0, 1)
	_race(DistrictCatalog.DEFENCE_AFTER_RACES - 1)
	check(not DistrictCatalog.under_attack(1), "quiet before the replay")
	var r: Dictionary = GameState.record_result("overpass_duel", 100.0, 3)
	check(not r.has("lost") and GameState.owns_district(1), "a replay lost while the district was quiet costs nothing")
	check(DistrictCatalog.under_attack(1), "the replay counts as the race that brings the challenge")
	_end()


func test_defences_stay_below_a_fifth_of_a_long_run() -> void:
	_begin()
	_own_all()
	var defences: int = 0
	var total: int = 200
	for i: int in total:
		var a: int = DistrictCatalog.attacker()
		if a > 0:  # the player always runs the challenge first and wins it, as the career bot does
			GameState.record_result(DistrictCatalog.boss_id(a), 100.0, 1)
			defences += 1
		else:
			_race(1)
	var share: float = float(defences) / float(total)
	check(share < 0.20, "defence share %.1f %% must stay below 20 %%" % (share * 100.0))
	check(defences > 0, "defences still happen")
	check((GameState.profile["owned_districts"] as Array).size() == DistrictCatalog.count(), "won defences keep every district")
	_end()


func test_old_save_without_the_shared_clock() -> void:
	_begin()
	var p: Dictionary = GameState.profile.duplicate(true)
	p.erase("defence_clock")
	(p["stats"] as Dictionary)["races"] = 30
	p["owned_districts"] = [1, 2]
	p["district_clock"] = {"1": 5, "2": 10}
	var s: Dictionary = GameState._sanitize(p)
	check(int(s["defence_clock"]) == 0, "a missing shared clock reads as 0")
	check(DistrictCatalog.attacker(s) == 1, "the save's due challenge is kept, one district at a time")
	_end()
