extends Node
## Player profile: cash, reputation, garage, car setups, career results and stats.
## JSON at save_path, with save_path + ".bak" holding the last good save. Bad data never
## crashes the game: invalid fields fall back to defaults.

signal cash_changed(new_cash: int)
signal profile_changed
signal save_failed  ## a commit could not be written (locked file, full disk); the in-memory profile is kept

const SAVE_NOTICE: GDScript = preload("res://ui/save_notice.gd")
const SAVE_NOTICE_COOLDOWN_MS: int = 15000  ## a burst of failed commits shows the notice once

var _save_notice_ms: int = -SAVE_NOTICE_COOLDOWN_MS

const CURRENT_VERSION: int = 9
const V8_LAST_EVENT: String = "yildirim_duel"  ## the last event of the version 8 catalog (the version 9 migration)
const STARTER_CAR: String = CarCatalog.STARTER
const OLD_STARTER_CAR: String = "noctra_sable"  ## starter of save versions 0 and 1
const DEFAULT_DRIVER_NAME: String = "Nova Rike"  ## the player name on results and standings until the profile sets one
const DRIVER_NAME_MAX: int = 16
const RETIRED_CAR: String = "noctra_tayfun"  ## left the game in save version 3 (owner decision: silhouette too close to a famous car)
const STARTER_CASH: int = 5000
const FIRST_RACE_EVENT: String = "ortakoy_night"  ## the guided first race (OnboardingHints.EVENT_ID)
const FIRST_RACE_BONUS: int = 2000  ## paid once, on the first finish of FIRST_RACE_EVENT, whatever the place
const DAILY_CASH: int = 500
const WEEKLY_CASH: int = 2000
const WEEKLY_TARGET: int = 3
const MAX_CASH: int = 1000000000
const MAX_UPGRADE_LEVEL: int = 5
const MAX_STARS: int = 3
const MAX_TIME_S: float = 100000.0
const MAX_LEVEL: int = 30
const XP_BASE: int = 40  ## XP of any finished race, before the event's reward multiplier
const XP_PER_STAR: int = 20
const XP_LEVEL_STEP: int = 150  ## level L starts at XP_LEVEL_STEP * (L - 1) * L / 2
const UPGRADE_PARTS: PackedStringArray = ["engine", "tires", "nitro", "weight"]
## Upgrade from level n to n+1 costs base * (n + 1) ** UPGRADE_COST_POWER, rounded to 10 (level 5 costs 11 times level 1,
## so the last steps are a real sink: one car's full set is about 96,000 where it was 51,000).
const UPGRADE_BASE_COST: Dictionary = {"engine": 800, "tires": 500, "nitro": 1200, "weight": 900}
const UPGRADE_COST_POWER: float = 1.5
## Pacing (2026-12-15, directive #056): the cash of a ladder race grows as mult ** CASH_MULT_POWER, slower than the event
## multiplier, so late races no longer make the garage meaningless; rep and XP stay linear in mult. A replay of an event
## that already has 3 stars pays REPLAY_PAY of the cash (a first clear and every new star pay in full). Each owned
## district adds DISTRICT_INCOME of the race's cash payout.
const CASH_MULT_POWER: float = 0.6
const REPLAY_PAY: float = 0.4
const DISTRICT_INCOME: float = 0.025
## Rewards by finishing position (index 0 = 1st). Positions past the table earn nothing.
const REWARD_CASH: PackedInt32Array = [8800, 5280, 2640, 880]  ## x1.12 on 2026-11-29 for the 30-car roster (six new cars; was 7840 for 24 cars): owning everything stays 1.5-2.0 careers (tools/economy_sim.py)
const REWARD_REP: PackedInt32Array = [100, 60, 30, 10]
const REWARD_STARS: PackedInt32Array = [3, 2, 1]
const DEFAULT_PAINT: String = "8e0f1e"  ## candy red, the starter car colour in docs/art/CAR_01_BRIEF.md. Stored without # like every saved colour.
const DEFAULT_RIM: String = "c0c0c0"
const GOALS: GDScript = preload("res://core/goals.gd")  ## one-time goals as data (progress is read from the profile)
const FREE_RACE: GDScript = preload("res://core/free_race.gd")  ## free race options, base event and payout

var save_path: String = "user://save.json"
var profile: Dictionary = {}
var _announced_cash: int = -1
var free_race_ctx: Dictionary = {}  ## set by the free race panel before the race (FreeRace.context); not saved


func _ready() -> void:
	open_profile(save_path)


## Loads the profile at path (main file, then backup, then defaults). Does not write anything.
func open_profile(path: String) -> void:
	save_path = path
	profile = _load_from_disk()
	_announced_cash = get_cash()


func default_profile() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"cash": STARTER_CASH,
		"rep": 0,
		"owned_cars": [STARTER_CAR],
		"selected_car": STARTER_CAR,
		"car_setups": {STARTER_CAR: _default_setup(STARTER_CAR)},
		"career": {},
		"race_goals": {"last_day": -1, "days": 0},
		"stats": {"races": 0, "wins": 0, "cash_earned": 0},
		"onboarded": false,  ## the first-launch flow ran (saves from before it existed count as onboarded: see _sanitize)
		"hints_done": false,  ## the three first-race hints were shown or skipped
		"first_race_paid": false,  ## the one-time first-race bonus (FIRST_RACE_BONUS) was paid
		"driver_name": DEFAULT_DRIVER_NAME,
		"legacy_unlocks": false,  ## saves from before the skill unlock rule keep the 1-star rule (set by _migrate)
		"xp": 0,  ## player level comes from it (level_for_xp)
		"owned_districts": [],  ## DistrictCatalog ids the player conquered (boss race won), in conquest order
		"boss_passes": [],  ## boss races that were open before the reputation gate existed (set by _migrate): they stay open
		"districts_paid": [],  ## districts whose conquest reward was paid: a district lost and retaken pays nothing again
		"milestone_grants": [],  ## milestone ids a save reached under an older catalog (_migrate): they stay reached
		"defence_clock": 0,  ## stats.races at the last defence race, won or lost (DistrictCatalog.DEFENCE_COOLDOWN_RACES)
		"district_clock": {},  ## district id (as text) -> stats.races when it was taken or last defended (DistrictCatalog.DEFENCE_AFTER_RACES)
		"milestones_paid": [],  ## DistrictCatalog milestone ids whose cash was paid
		"goals": _default_goals(),
		"iap": IapCatalog.default_save(),
		"city": {"selected": CityCatalog.DEFAULT_CITY},  ## city screen choice (CityCatalog); an older save has none = Istanbul, no version bump  ## real-money entitlements (IAPService); an older save has none = empty, no version bump needed
	}


func reset_profile() -> void:
	profile = default_profile()
	_commit()


# --- money and reputation ---------------------------------------------------

func get_cash() -> int:
	return int(profile["cash"])


func get_rep() -> int:
	return int(profile["rep"])


func add_cash(amount: int) -> void:
	if amount < 0:
		push_warning("GameState: add_cash with negative amount")
		return
	profile["cash"] = get_cash() + mini(amount, MAX_CASH - get_cash())
	_commit()


## Returns false and changes nothing when amount is negative or more than the cash held.
func spend_cash(amount: int) -> bool:
	if amount < 0 or amount > get_cash():
		return false
	profile["cash"] = get_cash() - amount
	_commit()
	return true


func add_rep(amount: int) -> void:
	if amount < 0:
		push_warning("GameState: add_rep with negative amount")
		return
	profile["rep"] = get_rep() + mini(amount, MAX_CASH - get_rep())
	_commit()


# --- real-money entitlements (written only by IAPService) ---------------------

func iap_owns(sku: String) -> bool:
	return ((profile["iap"] as Dictionary)["products"] as Array).has(sku)


func iap_has_transaction(transaction_id: String) -> bool:
	return not transaction_id.is_empty() and ((profile["iap"] as Dictionary)["tx"] as Array).has(transaction_id)


## Saves the product and the transaction id in one write. False (nothing written) when the transaction id was
## already seen: a store that repeats an event cannot grant twice. An empty id is never a duplicate.
func iap_record(sku: String, transaction_id: String) -> bool:
	if not IapCatalog.is_known(sku) or iap_has_transaction(transaction_id):
		return false
	var previous: Dictionary = profile["iap"]
	var iap: Dictionary = previous.duplicate(true)
	var tx: Array = iap["tx"]
	if not transaction_id.is_empty():
		tx.append(transaction_id)
		if tx.size() > IapCatalog.TX_KEEP:
			iap["tx"] = tx.slice(tx.size() - IapCatalog.TX_KEEP)
	if not (iap["products"] as Array).has(sku):
		(iap["products"] as Array).append(sku)
	# Publish only durable entitlements. Listeners can grant cars and trigger nested saves.
	profile["iap"] = iap
	if not save_profile():
		profile["iap"] = previous
		save_failed.emit()
		return false
	profile_changed.emit()
	return true


# --- cities -----------------------------------------------------------------

## The city the city screen and the career open on. Falls back to the default city when the saved one is gone.
func get_selected_city() -> String:
	var c: String = str((profile.get("city", {}) as Dictionary).get("selected", ""))
	return c if CityCatalog.has_city(c) else CityCatalog.default_city()


## Saves the choice. False (nothing written) for a city that is not playable now.
func select_city(city_id: String) -> bool:
	if not CityCatalog.is_playable(city_id):
		return false
	profile["city"] = {"selected": city_id}
	_commit()
	return true


# --- garage -----------------------------------------------------------------

func has_car(car_id: String) -> bool:
	return (profile["owned_cars"] as Array).has(car_id)


## Returns false if the car is already owned or the id is empty.
func own_car(car_id: String) -> bool:
	if car_id.is_empty() or has_car(car_id):
		return false
	(profile["owned_cars"] as Array).append(car_id)
	_setups()[car_id] = _default_setup(car_id)
	_goals_update()
	_commit()
	return true


## Pays price and adds the car in one save. False when owned, unaffordable or the price is negative.
func buy_car(car_id: String, price: int) -> bool:
	if not CarCatalog.available_ids().has(car_id) or has_car(car_id) or price < 0 or price > get_cash():
		return false
	profile["cash"] = get_cash() - price
	(profile["owned_cars"] as Array).append(car_id)
	_setups()[car_id] = _default_setup(car_id)
	_goals_update()
	_commit()
	return true


func get_selected_car() -> String:
	return profile["selected_car"]


func select_car(car_id: String) -> bool:
	if not has_car(car_id):
		return false
	profile["selected_car"] = car_id
	_commit()
	return true


func get_setup(car_id: String) -> Dictionary:
	var setups: Dictionary = _setups()
	if setups.has(car_id):
		return (setups[car_id] as Dictionary).duplicate(true)
	return _default_setup(car_id)


## True once the player picked a paint for this car (or an older save holds a non-default one): the maker's paint
## then stays out of the way (BrandPaint.for_car).
func has_chosen_paint(car_id: String) -> bool:
	var setup: Dictionary = get_setup(car_id)
	return bool(setup.get("paint_set", false)) or str(setup.get("paint_color", DEFAULT_PAINT)) != DEFAULT_PAINT


func set_paint(car_id: String, color: Color) -> bool:
	return _set_color(car_id, "paint_color", color)


const PAINT_FINISHES: PackedStringArray = ["gloss", "metallic", "matte"]


## "gloss" (the default and what every older save means), "metallic" or "matte".
func get_paint_finish(car_id: String) -> String:
	var f: String = str(get_setup(car_id).get("paint_finish", "gloss"))
	return f if PAINT_FINISHES.has(f) else "gloss"


func set_paint_finish(car_id: String, finish: String) -> bool:
	if not has_car(car_id) or not PAINT_FINISHES.has(finish):
		return false
	var setup: Dictionary = _setup_ref(car_id)
	if finish == "gloss":
		setup.erase("paint_finish")
	else:
		setup["paint_finish"] = finish
	_commit()
	return true


func set_rim(car_id: String, color: Color) -> bool:
	return _set_color(car_id, "rim_color", color)


func get_upgrade_level(car_id: String, part: String) -> int:
	var setup: Dictionary = get_setup(car_id)
	return int((setup["upgrades"] as Dictionary).get(part, 0))


## Cost of the next level for part when the car is at level (0-based current level).
func upgrade_cost(part: String, level: int) -> int:
	return roundi(float(UPGRADE_BASE_COST[part]) * pow(float(level + 1), UPGRADE_COST_POWER) / 10.0) * 10


## Returns false for an unowned car, unknown part, max level or too little cash.
func upgrade(car_id: String, part: String) -> bool:
	if not has_car(car_id) or not UPGRADE_PARTS.has(part):
		return false
	var upgrades: Dictionary = _setup_ref(car_id)["upgrades"]
	var level: int = upgrades[part]
	if level >= MAX_UPGRADE_LEVEL:
		return false
	var cost: int = upgrade_cost(part, level)
	if cost > get_cash():
		return false
	profile["cash"] = get_cash() - cost
	upgrades[part] = level + 1
	_goals_update()
	_commit()
	return true


# --- career -----------------------------------------------------------------

## Count local calendar dates, not elapsed hours (DST and midnight). Only the latest
## date can advance, so turning the clock back cannot pay a claimed day again.
static func _local_day() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system()) / 86400)


func race_goals(day: int = -1) -> Dictionary:
	if day < 0:
		day = _local_day()
	var stamp: Dictionary = profile["race_goals"]
	var last: int = stamp["last_day"]
	# Unix day zero was a Thursday. Weeks start Monday, including across New Year.
	var days: int = stamp["days"] if last >= 0 and int((day + 3) / 7) <= int((last + 3) / 7) else 0
	return {"daily_done": day <= last, "daily_cash": DAILY_CASH, "weekly_days": days,
			"weekly_target": WEEKLY_TARGET, "weekly_done": days == WEEKLY_TARGET, "weekly_cash": WEEKLY_CASH}


## Part of the race's own save. Both awards and the date stamp are persisted together.
func _pay_race_goals(out: Dictionary, day: int) -> void:
	var status := race_goals(day)
	if status.daily_done:
		return
	var days := int(status.weekly_days) + 1
	profile["race_goals"] = {"last_day": day, "days": mini(days, WEEKLY_TARGET)}
	var daily := mini(DAILY_CASH, MAX_CASH - get_cash())
	var weekly := mini(WEEKLY_CASH, MAX_CASH - get_cash() - daily) if days == WEEKLY_TARGET else 0
	if daily > 0:
		out["daily_bonus"] = daily
	if weekly > 0:
		out["weekly_bonus"] = weekly
	profile["cash"] = get_cash() + daily + weekly
	var stats: Dictionary = profile["stats"]
	stats["cash_earned"] = mini(int(stats["cash_earned"]) + daily + weekly, MAX_CASH)


## Records a finished event and returns the rewards: {cash, rep, stars, new_best, xp, level, level_up} and, when the
## result conquers a district, {conquered (district id), conquest_cash, conquest_car ("" = none)}.
## Rewards scale with the event's multiplier and stars follow its rule (EventCatalog); other ids use position only.
## score: the drift score of a drift event (score events take their stars from it); -1 for every other event.
## Returns an empty dictionary for a bad event id, time or position.
## career_finish is true only for a player completion in RaceScene, never a simulated record.
func record_result(event_id: String, time_s: float, position: int, score: float = -1.0, career_finish: bool = false, collect_rewards: bool = false) -> Dictionary:
	# Written as a positive test so NaN (every comparison false) and infinity are rejected too.
	if event_id.is_empty() or not (time_s > 0.0 and time_s <= MAX_TIME_S) or position < 1:
		push_warning("GameState: bad result for event '%s'" % event_id)
		return {}
	if event_id == FREE_RACE.EVENT_ID:
		return _commit_result(_record_free(position), collect_rewards)
	var mult: float = EventCatalog.reward_multiplier(event_id)
	var stars: int = EventCatalog.stars_for(event_id, time_s, position, score)
	# A solo time trial or drift session always finishes in position 1. Pay by achieved star tier instead,
	# using the existing 1st/2nd/3rd reward table, so a slow lap or a low score does not earn the top prize.
	var by_stars: bool = EventCatalog.is_time_event(event_id) or EventCatalog.is_score_event(event_id)
	var reward_position: int = (MAX_STARS - stars + 1) if by_stars else position
	var career: Dictionary = profile["career"]
	var rec: Dictionary = career.get(event_id, {"best_time": 0.0, "best_position": 0, "stars": 0, "best_score": 0.0, "car": ""})
	# A replay of an event that already has every star pays REPLAY_PAY of the cash; a first clear and any new star pay in full.
	var replay: bool = int(rec["stars"]) >= MAX_STARS
	var cash_reward: int = roundi(_reward(REWARD_CASH, reward_position) * pow(mult, CASH_MULT_POWER) * CityCatalog.cash_scale_of_event(event_id) * (REPLAY_PAY if replay else 1.0))
	var rep_reward: int = roundi(_reward(REWARD_REP, reward_position) * mult)
	# Territory income: each district held before this race adds DISTRICT_INCOME of the race's cash (a conquest pays from the next race on).
	var held: int = (profile["owned_districts"] as Array).size()
	var district_income: int = roundi(float(cash_reward) * DISTRICT_INCOME * float(held))
	# Drift sessions always last the time limit and an early elimination is short: only race mode keeps a best time.
	var keeps_best: bool = EventCatalog.mode_of(event_id) == RaceConfig.MODE_RACE
	var previous_best: float = float(rec["best_time"])
	var new_best: bool = keeps_best and (previous_best <= 0.0 or time_s < previous_best)
	if new_best:
		rec["best_time"] = time_s
	var new_score: bool = score >= 0.0 and EventCatalog.is_score_event(event_id) and score > float(rec["best_score"])
	if new_score:
		rec["best_score"] = minf(score, float(MAX_CASH))
	# The car of the best result is the one the record screen shows. Keeps the first car until a result improves.
	if new_best or new_score or str(rec["car"]).is_empty():
		rec["car"] = get_selected_car()
	var best_pos: int = int(rec["best_position"])
	rec["best_position"] = position if best_pos <= 0 else mini(best_pos, position)
	rec["stars"] = maxi(int(rec["stars"]), stars)
	career[event_id] = rec
	profile["cash"] = mini(get_cash() + cash_reward + district_income, MAX_CASH)
	profile["rep"] = mini(get_rep() + rep_reward, MAX_CASH)
	var stats: Dictionary = profile["stats"]
	# Read before this race is counted: a boss replay that ends the count is not the defence race (it was not due).
	var district: int = DistrictCatalog.of_boss(event_id)
	var defending: bool = district > 0 and owns_district(district) and DistrictCatalog.under_attack(district)
	stats["races"] = mini(int(stats["races"]) + 1, MAX_CASH)
	if reward_position == 1:
		stats["wins"] = mini(int(stats["wins"]) + 1, MAX_CASH)
	stats["cash_earned"] = mini(int(stats["cash_earned"]) + cash_reward + district_income, MAX_CASH)
	var out: Dictionary = {"cash": cash_reward, "rep": rep_reward, "stars": stars, "new_best": new_best}
	if keeps_best and previous_best > 0.0:
		out["best_delta"] = time_s - previous_best
	if replay:
		out["replay"] = true  # the results screen says the cash is the replay rate
	if district_income > 0:
		out["district_income"] = district_income  # paid on top of "cash"; the results screen shows it as its own line
		out["districts_held"] = held
	var level_before: int = get_level()
	out["xp"] = xp_for(event_id, stars)
	profile["xp"] = mini(get_xp() + int(out["xp"]), MAX_CASH)
	out["level"] = get_level()
	out["level_up"] = get_level() > level_before
	# City domination: a win of a district's boss race makes the district the player's; the reward is paid the first
	# time only. A boss race run while the crew challenges an owned district back is the defence race: a win keeps the
	# district and restarts the count, any other finish loses it (DistrictCatalog.DEFENCE_AFTER_RACES).
	if district > 0 and owns_district(district):
		if defending:
			profile["defence_clock"] = int(stats["races"])
			if position == 1:
				(profile["district_clock"] as Dictionary)[str(district)] = int(stats["races"])
				out["defended"] = district
			else:
				(profile["owned_districts"] as Array).erase(district)
				(profile["district_clock"] as Dictionary).erase(str(district))
				out["lost"] = district
	elif district > 0 and position == 1:
		(profile["owned_districts"] as Array).append(district)
		(profile["district_clock"] as Dictionary)[str(district)] = int(stats["races"])
		out["conquered"] = district
		out["conquest_cash"] = 0
		out["conquest_car"] = ""
		if not (profile["districts_paid"] as Array).has(district):
			(profile["districts_paid"] as Array).append(district)
			var grant: Dictionary = _grant_district(profile, district)
			stats["cash_earned"] = mini(int(stats["cash_earned"]) + int(grant["cash"]), MAX_CASH)
			out["conquest_cash"] = grant["cash"]
			out["conquest_car"] = grant["car"]
	if event_id == FIRST_RACE_EVENT and not bool(profile["first_race_paid"]):
		profile["first_race_paid"] = true
		profile["cash"] = mini(get_cash() + FIRST_RACE_BONUS, MAX_CASH)
		stats["cash_earned"] = mini(int(stats["cash_earned"]) + FIRST_RACE_BONUS, MAX_CASH)
		out["first_bonus"] = FIRST_RACE_BONUS  # the results screen names it with the car that is now the player's
		out["first_car"] = get_selected_car()
	if career_finish and not EventCatalog.find(event_id).is_empty():
		_pay_race_goals(out, _local_day())
	return _commit_result(out, collect_rewards)


## A live finish pays the same claims as the results panel, in one verified profile write.
func _commit_result(out: Dictionary, collect_rewards: bool) -> Dictionary:
	var fresh: Array[String] = _goals_update()
	if not fresh.is_empty():
		out["goals"] = fresh
		if collect_rewards:
			out["goal_claim"] = _pay_goals()
	if collect_rewards:
		out["milestone_claim"] = _pay_milestones()
	_commit()
	return out


## The cash a win of event_id pays now (the preview on the select card, the menu and the results): the event's pay with the
## replay rate when the event already has every star. Same formula as record_result for a 1st place.
func win_cash(event_id: String) -> int:
	var replay: bool = event_stars(event_id) >= MAX_STARS
	return roundi(float(REWARD_CASH[0]) * pow(EventCatalog.reward_multiplier(event_id), CASH_MULT_POWER) * CityCatalog.cash_scale_of_event(event_id) * (REPLAY_PAY if replay else 1.0))


## A finished free race: 25% of the base event's cash by place, no rep, no stars, no record, no career stats. Only the
## free race counter and the goal flags (reverse finish, night win) move. The options come from free_race_ctx.
func _record_free(position: int) -> Dictionary:
	var ctx: Dictionary = free_race_ctx
	var cash_reward: int = FREE_RACE.payout(str(ctx.get("base", "")), position, REWARD_CASH)
	profile["cash"] = mini(get_cash() + cash_reward, MAX_CASH)
	var stats: Dictionary = profile["stats"]
	stats["cash_earned"] = mini(int(stats["cash_earned"]) + cash_reward, MAX_CASH)
	var g: Dictionary = profile["goals"]
	g["free_races"] = mini(int(g["free_races"]) + 1, MAX_CASH)
	var flags: Dictionary = g["flags"]
	if bool(ctx.get("reverse", false)):
		flags["reverse"] = true
	if position == 1 and str(ctx.get("tod", "")) == "night" and str(ctx.get("weather", "")) != "dry":  # night rains unless forced dry
		flags["night_rain_win"] = true
	return {"cash": cash_reward, "rep": 0, "stars": 0, "new_best": false, "free": true}


# --- goals --------------------------------------------------------------------

func is_goal_done(id: String) -> bool:
	return ((profile["goals"] as Dictionary)["done"] as Array).has(id)


func goals_done_count() -> int:
	return ((profile["goals"] as Dictionary)["done"] as Array).size()


## (current, target) of a goal for the goals list.
func goal_progress(id: String) -> Vector2i:
	return GOALS.progress(id, profile)


## Done goals whose cash has not been paid yet.
func goals_unclaimed() -> Array[String]:
	var g: Dictionary = profile["goals"]
	var out: Array[String] = []
	for id: Variant in g["done"]:
		if not (g["claimed"] as Array).has(id):
			out.append(str(id))
	return out


## Pays every done and unclaimed goal. Returns {"ids": Array[String], "cash": int}; nothing is saved when none is due.
func claim_goals() -> Dictionary:
	var claim := _pay_goals()
	if not claim["ids"].is_empty():
		_commit()
	return claim


func _pay_goals() -> Dictionary:
	var ids: Array[String] = goals_unclaimed()
	var total: int = 0
	for id: String in ids:
		total += GOALS.reward(id)
		((profile["goals"] as Dictionary)["claimed"] as Array).append(id)
	if not ids.is_empty():
		profile["cash"] = mini(get_cash() + total, MAX_CASH)
	return {"ids": ids, "cash": total}


## Marks every goal the profile now meets as done and returns the new ids. The caller saves.
func _goals_update() -> Array[String]:
	var fresh: Array[String] = GOALS.pending(profile)
	var done: Array = (profile["goals"] as Dictionary)["done"]
	for id: String in fresh:
		done.append(id)
	return fresh


func _default_goals() -> Dictionary:
	return {"done": [], "claimed": [], "free_races": 0, "flags": {}}


## Personal record of an event: best_time, best_position, stars, best_score, car. Empty when never finished.
func career_record(event_id: String) -> Dictionary:
	var rec: Variant = (profile["career"] as Dictionary).get(event_id)
	return (rec as Dictionary).duplicate(true) if rec is Dictionary else {}


## True once the first-launch flow ran (or the save predates it). Drives the onboarding screen.
func is_onboarded() -> bool:
	return bool(profile["onboarded"])


func set_onboarded() -> void:
	profile["onboarded"] = true
	_commit()


func hints_done() -> bool:
	return bool(profile["hints_done"])


func mark_hints_done() -> void:
	if hints_done():
		return
	profile["hints_done"] = true
	_commit()


## Best stars earned on an event (0 = never finished).
func event_stars(event_id: String) -> int:
	return int((profile["career"] as Dictionary).get(event_id, {}).get("stars", 0))


## Best finishing time on an event in seconds, 0.0 when never finished.
func best_time(event_id: String) -> float:
	return float((profile["career"] as Dictionary).get(event_id, {}).get("best_time", 0.0))


## The first event is always open. A started event stays open. Otherwise the event before it must be done: a non-boss
## race needs a podium (2 stars), a boss race a win. Saves with legacy_unlocks keep the old rule: 1 star.
## A district boss race also needs the district's reputation (boss_rep_missing).
## "unlock_after" events (drift and elimination modes) open on the gate's star instead. Ids outside the ladder (the dev
## circuit) and showcase events are always open.
func is_event_unlocked(event_id: String) -> bool:
	if CityCatalog.is_city_event(event_id):  # a city pack event: its own ladder, and the city must be playable
		return CityCatalog.is_city_event_unlocked(event_id)
	if EventCatalog.is_open(event_id) or event_stars(event_id) >= 1:
		return true
	# A district boss takes the challenge only from a driver with the district's reputation (DistrictCatalog "rep").
	if boss_rep_missing(event_id) > 0:
		return false
	if DistrictCatalog.qualifiers_missing(event_id) > 0:  # a side district's boss: a podium in each of its races first
		return false
	var gate: String = EventCatalog.unlock_gate(event_id)
	if not gate.is_empty():
		return event_stars(gate) >= 1
	var prev: String = EventCatalog.previous_id(event_id)
	if prev.is_empty() or EventCatalog.is_open(prev):  # a showcase event does not gate the ladder
		return true
	if bool(profile.get("legacy_unlocks", false)):
		return event_stars(prev) >= 1
	if EventCatalog.is_boss(prev):
		return int(career_record(prev).get("best_position", 0)) == 1
	return event_stars(prev) >= 2


## Quick race: a random unlocked race that is not a pursuit run and not exclude_id ("" when there is none).
func quick_race_id(exclude_id: String) -> String:
	var pool: Array[String] = []
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if id != exclude_id and not EventCatalog.is_pursuit(id) and is_event_unlocked(id):
			pool.append(id)
	return pool.pick_random() if not pool.is_empty() else ""


## The player's name on results and standings.
func get_driver_name() -> String:
	return str(profile.get("driver_name", DEFAULT_DRIVER_NAME))


func set_driver_name(raw: String) -> void:
	profile["driver_name"] = clean_driver_name(raw)
	_commit()


## Trimmed and capped at DRIVER_NAME_MAX characters; DEFAULT_DRIVER_NAME when nothing is left.
static func clean_driver_name(raw: Variant) -> String:
	var s: String = (raw as String).strip_edges().left(DRIVER_NAME_MAX) if raw is String else ""
	return s if not s.is_empty() else DEFAULT_DRIVER_NAME


func total_stars() -> int:
	var n: int = 0
	for i: int in EventCatalog.count():
		n += event_stars(EventCatalog.id_at(i))
	return n


# --- city domination and player level ------------------------------------------

func owned_districts() -> Array:
	return profile["owned_districts"] as Array


func owns_district(id: int) -> bool:
	return owned_districts().has(id)


## Pays every milestone the profile has reached and not been paid for (DistrictCatalog.MILESTONES "cash").
## Returns {"ids": Array[String], "cash": int}; nothing is saved when none is due. The results screen and the city map
## call it, so the player sees the payment; a save from before milestone rewards is paid at its first claim.
func claim_milestones() -> Dictionary:
	var claim := _pay_milestones()
	if not claim["ids"].is_empty():
		_commit()
	return claim


func _pay_milestones() -> Dictionary:
	var ids: Array[String] = DistrictCatalog.milestones_due(profile)
	var total: int = 0
	for id: String in ids:
		total += DistrictCatalog.milestone_cash(id)
		(profile["milestones_paid"] as Array).append(id)
	if not ids.is_empty():
		profile["cash"] = mini(get_cash() + total, MAX_CASH)
	return {"ids": ids, "cash": total}


## Reputation still missing before event_id (a district boss race) can be challenged; 0 for every other event,
## for a boss already started and for a boss that an old save had open.
func boss_rep_missing(event_id: String) -> int:
	var district: int = DistrictCatalog.of_boss(event_id)
	if district == 0 or event_stars(event_id) >= 1 or (profile["boss_passes"] as Array).has(event_id):
		return 0
	return maxi(DistrictCatalog.rep_needed(district) - get_rep(), 0)


func get_xp() -> int:
	return int(profile["xp"])


func get_level() -> int:
	return level_for_xp(get_xp())


## XP of one finished race: more stars and a higher-paying event earn more.
static func xp_for(event_id: String, stars: int) -> int:
	return roundi(float(XP_BASE + XP_PER_STAR * clampi(stars, 0, MAX_STARS)) * EventCatalog.reward_multiplier(event_id))


## XP at which level starts (level 1 = 0).
static func xp_for_level(level: int) -> int:
	return XP_LEVEL_STEP * (level - 1) * level / 2


static func level_for_xp(xp: int) -> int:
	var level: int = 1
	while level < MAX_LEVEL and xp >= xp_for_level(level + 1):
		level += 1
	return level


## Pays the conquest reward of district id into p: cash, and the trophy car (half its price when it is already
## owned or not in the build). Returns {"cash": paid, "car": car id added or ""}.
func _grant_district(p: Dictionary, id: int) -> Dictionary:
	var info: Dictionary = DistrictCatalog.find(id)
	var cash: int = int(info.get("cash", 0))
	var car: String = str(info.get("car", ""))
	if not car.is_empty():
		if (p["owned_cars"] as Array).has(car) or not CarCatalog.is_available(car):
			cash += CarCatalog.price(car) / 2
			car = ""
		else:
			(p["owned_cars"] as Array).append(car)
			(p["car_setups"] as Dictionary)[car] = _default_setup(car)
	p["cash"] = mini(int(p["cash"]) + cash, MAX_CASH)
	return {"cash": cash, "car": car}


# --- persistence ------------------------------------------------------------

## Writes the temp file and checks it reads back as JSON, keeps the previous valid save as .bak,
## then swaps the temp file in. A failed step leaves .bak (or the main file) as the last good save.
func save_profile() -> bool:
	var tmp_path: String = save_path + ".tmp"
	var bak_path: String = save_path + ".bak"
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("GameState: cannot write %s" % tmp_path)
		return false
	f.store_string(JSON.stringify(profile))
	var write_ok: bool = f.get_error() == OK
	f.close()
	if not write_ok or _read_file(tmp_path) == null:
		push_error("GameState: save verification failed for %s" % tmp_path)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		return false
	var g_main: String = ProjectSettings.globalize_path(save_path)
	var g_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var g_bak: String = ProjectSettings.globalize_path(bak_path)
	if _read_file(save_path) != null:
		# Stage the backup without deleting the last known-good backup or primary.
		var g_bak_tmp: String = g_bak + ".tmp"
		if DirAccess.dir_exists_absolute(g_bak) or DirAccess.dir_exists_absolute(g_bak_tmp):
			push_warning("GameState: backup path blocked for %s; saving without a new backup" % save_path)
		var copied: bool = DirAccess.copy_absolute(g_main, g_bak_tmp) == OK
		if not copied or _read_file(bak_path + ".tmp") == null or DirAccess.rename_absolute(g_bak_tmp, g_bak) != OK:
			push_warning("GameState: backup of %s failed; saving without a new backup" % save_path)
			if FileAccess.file_exists(bak_path + ".tmp"):
				DirAccess.remove_absolute(g_bak_tmp)
	# Godot supports replacing an existing file by rename. Do not remove the primary first.
	var renamed: bool = DirAccess.rename_absolute(g_tmp, g_main) == OK
	if not renamed:
		push_error("GameState: cannot move %s into place" % tmp_path)
	return renamed


func _commit() -> void:
	var cash: int = get_cash()
	if cash != _announced_cash:
		_announced_cash = cash
		cash_changed.emit(cash)
	profile_changed.emit()
	var started_us := Time.get_ticks_usec()
	var saved := save_profile()
	FlightLog.profile_saved(Time.get_ticks_usec() - started_us, saved)
	if not saved:
		push_warning("GameState: commit not saved to %s (progress is kept in memory only)" % save_path)
		save_failed.emit()
		_show_save_notice()


## One global, non-blocking notice; no rollback. Needs the tree (the autoload has it; a bare test instance stays silent).
func _show_save_notice() -> void:
	var now: int = Time.get_ticks_msec()
	if not is_inside_tree() or now - _save_notice_ms < SAVE_NOTICE_COOLDOWN_MS:
		return
	_save_notice_ms = now
	get_tree().root.add_child(SAVE_NOTICE.new())


func _load_from_disk() -> Dictionary:
	var main: Variant = _read_file(save_path)
	if main != null:
		return _sanitize(main)
	var bak: Variant = _read_file(save_path + ".bak")
	if bak != null:
		push_warning("GameState: main save unreadable, restored from backup")
		return _sanitize(bak)
	return default_profile()


## An empty object has no profile fields and must never replace a readable backup.
func _read_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	var parsed: Variant = json.data
	return parsed if parsed is Dictionary and not parsed.is_empty() else null


## Migrates old saves, then rebuilds every field with type checks and clamps.
func _sanitize(raw: Dictionary) -> Dictionary:
	var data: Dictionary = _migrate(raw)
	var out: Dictionary = default_profile()
	out["cash"] = _as_int(data.get("cash"), STARTER_CASH, 0, MAX_CASH)
	out["rep"] = _as_int(data.get("rep"), 0, 0, MAX_CASH)
	# Added with the first-launch flow. A save without these fields was written before it: treat it as onboarded
	# with the hints already done, so an old player never sees the tutorial. Only a new profile starts with false.
	out["onboarded"] = data.get("onboarded") if data.get("onboarded") is bool else true
	out["hints_done"] = data.get("hints_done") if data.get("hints_done") is bool else true
	out["first_race_paid"] = data.get("first_race_paid") if data.get("first_race_paid") is bool else true  # older saves: no late bonus
	out["driver_name"] = clean_driver_name(data.get("driver_name"))
	out["legacy_unlocks"] = data.get("legacy_unlocks") == true

	var owned: Array = []
	var raw_owned: Variant = data.get("owned_cars")
	if raw_owned is Array:
		for c: Variant in raw_owned:
			if c is String and not (c as String).is_empty() and not owned.has(c):
				owned.append(c)
	if owned.is_empty():
		owned = [STARTER_CAR]
	out["owned_cars"] = owned
	var selected: Variant = data.get("selected_car")
	out["selected_car"] = selected if selected is String and owned.has(selected) else owned[0]

	var raw_setups: Dictionary = data.get("car_setups") if data.get("car_setups") is Dictionary else {}
	var setups: Dictionary = {}
	for car_id: String in owned:
		setups[car_id] = _sanitize_setup(raw_setups.get(car_id), car_id)
	out["car_setups"] = setups

	var career: Dictionary = {}
	var raw_career: Variant = data.get("career")
	if raw_career is Dictionary:
		for ev: Variant in raw_career:
			var rec: Variant = raw_career[ev]
			if ev is String and rec is Dictionary:
				career[ev] = {
					"best_time": _as_float(rec.get("best_time"), 0.0, 0.0, MAX_TIME_S),
					"best_position": _as_int(rec.get("best_position"), 0, 0, 1000),
					"stars": _as_int(rec.get("stars"), 0, 0, MAX_STARS),
					"best_score": _as_float(rec.get("best_score"), 0.0, 0.0, float(MAX_CASH)),
					"car": _as_car_id(rec.get("car")),
				}
	out["career"] = career
	out["goals"] = _sanitize_goals(data.get("goals"))
	if data.get("race_goals") is Dictionary:
		var stamp: Dictionary = data["race_goals"]
		var day := _as_int(stamp.get("last_day"), -1, -1, 2932896)  # up to 9999-12-31
		if day >= 0:
			out["race_goals"] = {"last_day": day, "days": _as_int(stamp.get("days"), 1, 1, WEEKLY_TARGET)}
	out["iap"] = IapCatalog.sanitize(data.get("iap"))
	var raw_city: Dictionary = data["city"] if data.get("city") is Dictionary else {}
	var sel_city: Variant = raw_city.get("selected")
	out["city"] = {"selected": sel_city if sel_city is String and CityCatalog.has_city(sel_city) else CityCatalog.default_city()}

	var stats: Dictionary = (out["stats"] as Dictionary)
	var raw_stats: Variant = data.get("stats")
	if raw_stats is Dictionary:
		for k: String in stats.keys():
			stats[k] = _as_int(raw_stats.get(k), int(stats[k]), 0, MAX_CASH)
	out["stats"] = stats

	out["xp"] = _as_int(data.get("xp"), 0, 0, MAX_CASH)
	var districts: Array = []
	if data.get("owned_districts") is Array:
		for d: Variant in data["owned_districts"]:
			var id: int = int(d) if d is int or d is float else 0
			if id >= 1 and id <= DistrictCatalog.count() and not districts.has(id):
				districts.append(id)
	out["owned_districts"] = districts
	var passes: Array = []
	if data.get("boss_passes") is Array:
		for b: Variant in data["boss_passes"]:
			if b is String and DistrictCatalog.of_boss(b) > 0 and not passes.has(b):
				passes.append(b)
	out["boss_passes"] = passes
	var paid_d: Array = []
	if data.get("districts_paid") is Array:
		for d: Variant in data["districts_paid"]:
			var pid: int = int(d) if d is int or d is float else 0
			if pid >= 1 and pid <= DistrictCatalog.count() and not paid_d.has(pid):
				paid_d.append(pid)
	out["districts_paid"] = paid_d
	# An owned district without a valid count starts its count now: no defence race is due right after a load.
	var clock: Dictionary = {}
	var raw_clock: Dictionary = data["district_clock"] if data.get("district_clock") is Dictionary else {}
	for id: int in districts:
		clock[str(id)] = _as_int(raw_clock.get(str(id)), int(stats["races"]), 0, int(stats["races"]))
	out["district_clock"] = clock
	# The shared defence clock (DistrictCatalog.DEFENCE_COOLDOWN_RACES): a save without one keeps its due challenge.
	out["defence_clock"] = _as_int(data.get("defence_clock"), 0, 0, int(stats["races"]))
	var paid_m: Array = []
	if data.get("milestones_paid") is Array:
		for m: Variant in data["milestones_paid"]:
			if m is String and DistrictCatalog.milestone_cash(m) > 0 and not paid_m.has(m):
				paid_m.append(m)
	out["milestones_paid"] = paid_m
	var grants: Array = []
	if data.get("milestone_grants") is Array:
		for m: Variant in data["milestone_grants"]:
			if m is String and DistrictCatalog.milestone_cash(m) > 0 and not grants.has(m):
				grants.append(m)
	out["milestone_grants"] = grants
	# A save from before city domination already won these bosses: it gets the conquest rewards once, on this load.
	if _as_int(raw.get("version"), 0, 0, CURRENT_VERSION) < 5:
		for id: int in districts:
			_grant_district(out, id)
	# Milestones are never paid here: a save from before milestone rewards has none marked paid, so the ones it has
	# already reached are paid once at its first claim (city map or results), where the player sees it. A load
	# never changes the cash of a save (test_goals, test_domination).
	return out


## Missing or damaged goals block = empty. Only known goal ids survive; claimed is a subset of done.
func _sanitize_goals(raw: Variant) -> Dictionary:
	var out: Dictionary = _default_goals()
	if not (raw is Dictionary):
		return out
	var d: Dictionary = raw
	for key: String in ["done", "claimed"]:
		var src: Variant = d.get(key)
		if src is Array:
			for id: Variant in src:
				if id is String and not GOALS.find(id).is_empty() and not (out[key] as Array).has(id):
					(out[key] as Array).append(id)
	out["claimed"] = (out["claimed"] as Array).filter(func(id: Variant) -> bool: return (out["done"] as Array).has(id))
	out["free_races"] = _as_int(d.get("free_races"), 0, 0, MAX_CASH)
	var flags: Variant = d.get("flags")
	if flags is Dictionary:
		for k: String in ["reverse", "night_rain_win"]:
			(out["flags"] as Dictionary)[k] = (flags as Dictionary).get(k) == true
	return out


func _migrate(raw: Dictionary) -> Dictionary:
	var data: Dictionary = raw.duplicate(true)
	var version: int = _as_int(data.get("version"), 0, 0, CURRENT_VERSION)
	# Add one block per version bump. Version 0 stored the garage under "cars".
	if version < 1:
		if data.has("cars") and not data.has("owned_cars"):
			data["owned_cars"] = data["cars"]
		data.erase("cars")
		version = 1
	# Version 2: the starter became the licensed Noctra Tayfun. Old saves get it for free; a save still sitting in the
	# old starter (Noctra Sable) moves into it. Everything owned stays owned.
	if version < 2:
		var owned: Variant = data.get("owned_cars")
		if owned is Array and not (owned as Array).has(STARTER_CAR):
			(owned as Array).append(STARTER_CAR)
			if not data.has("selected_car") or data["selected_car"] == OLD_STARTER_CAR:
				data["selected_car"] = STARTER_CAR
		version = 2
	# Version 3: the Noctra Tayfun leaves the game. Its owners get the starter for free, and its upgrade levels carry over
	# to the starter when the starter has no saved setup yet. Everything else the player owns stays.
	if version < 3:
		var owned3: Variant = data.get("owned_cars")
		if owned3 is Array and (owned3 as Array).has(RETIRED_CAR):
			(owned3 as Array).erase(RETIRED_CAR)
			if not (owned3 as Array).has(STARTER_CAR):
				(owned3 as Array).append(STARTER_CAR)
		if data.get("selected_car") == RETIRED_CAR:
			data["selected_car"] = STARTER_CAR
		var setups3: Variant = data.get("car_setups")
		if setups3 is Dictionary and (setups3 as Dictionary).has(RETIRED_CAR) and not (setups3 as Dictionary).has(STARTER_CAR):
			(setups3 as Dictionary)[STARTER_CAR] = (setups3 as Dictionary)[RETIRED_CAR]
		version = 3
	# Version 4: the unlock rule needs skill (podium, boss win). Saves from before it keep the old 1-star rule.
	if version < 4:
		data["legacy_unlocks"] = true
		version = 4
	# Version 5: city domination and the player level. Districts whose boss the save already beat are owned, XP is
	# rebuilt from the best result of every event, and a boss race the old rules had open keeps its challenge
	# (the reputation gate is new). Nothing is removed.
	if version < 5:
		var career5: Dictionary = data["career"] if data.get("career") is Dictionary else {}
		var pass_stars: int = 1 if data.get("legacy_unlocks") == true else 2
		var owned5: Array = []
		var passes5: Array = []
		for i: int in DistrictCatalog.count():
			var boss: String = DistrictCatalog.boss_id(i + 1)
			if _rec_int(career5, boss, "best_position") == 1:
				owned5.append(i + 1)
			if _rec_int(career5, EventCatalog.previous_id(boss), "stars") >= pass_stars:
				passes5.append(boss)
		var xp5: int = 0
		for ev: Variant in career5:
			if ev is String and _rec_int(career5, ev, "stars") > 0:
				xp5 += xp_for(ev, _rec_int(career5, ev, "stars"))
		data["owned_districts"] = owned5
		data["boss_passes"] = passes5
		data["xp"] = xp5
		version = 5
	# Version 6: district defence and milestone rewards. Every district the save owns has had its conquest reward
	# (paid at the conquest, or by the version 5 step on this load), and its defence count starts at this load
	# (_sanitize fills "district_clock"). Milestones already reached are paid once at the first claim. Nothing is removed.
	if version < 6:
		data["districts_paid"] = (data["owned_districts"] as Array).duplicate() if data.get("owned_districts") is Array else []
		data.erase("district_clock")
		version = 6
	# Version 7: Galata is the fifth district. A save that held all four districts of the older catalog had reached
	# "rule the city": it keeps the milestone (paid or still to claim) although the catalog now counts five.
	if version < 7:
		var owned7: Variant = data.get("owned_districts")
		if owned7 is Array and (owned7 as Array).size() >= DistrictCatalog.MAIN_DISTRICTS:
			data["milestone_grants"] = ["district_all"]
		version = 7
	# Version 8: Yildirim is the sixth district. A save that held every district of the five-district catalog keeps
	# "rule the city" (paid or still to claim). Nothing else changes: the Yildirim races are appended and open.
	if version < 8:
		var owned8: Variant = data.get("owned_districts")
		if owned8 is Array:
			var all5: bool = true
			for d8: int in range(1, 6):
				if not ((owned8 as Array).has(d8) or (owned8 as Array).has(float(d8))):
					all5 = false
			if all5:
				var grants8: Array = data.get("milestone_grants", []) if data.get("milestone_grants") is Array else []
				if not grants8.has("district_all"):
					grants8.append("district_all")
				data["milestone_grants"] = grants8
		version = 8
	# Version 9: Dolapdere, Taksim and Nisantasi (districts 7-9, 19 races) were appended after version 8 without a bump, so
	# a version 8 save that had reached "rule the city" (all six districts) or "every star" (3 stars on each of the 55
	# events up to yildirim_duel) lost it to the larger catalog. It keeps them (paid or still to claim). Nothing else changes.
	if version < 9:
		var grants9: Array = data.get("milestone_grants", []) if data.get("milestone_grants") is Array else []
		var owned9: Variant = data.get("owned_districts")
		if owned9 is Array:
			var all6: bool = true
			for d9: int in range(1, 7):
				if not ((owned9 as Array).has(d9) or (owned9 as Array).has(float(d9))):
					all6 = false
			if all6 and not grants9.has("district_all"):
				grants9.append("district_all")
		var career9: Dictionary = data["career"] if data.get("career") is Dictionary else {}
		var every_star: bool = true
		for i9: int in range(0, EventCatalog.index_of(V8_LAST_EVENT) + 1):
			if _rec_int(career9, EventCatalog.id_at(i9), "stars") < MAX_STARS:
				every_star = false
				break
		if every_star and not grants9.has("stars_all"):
			grants9.append("stars_all")
		data["milestone_grants"] = grants9
		version = 9
	# Records of the retired car show the starter in every save version (a v3 save can still carry them).
	var career_m: Variant = data.get("career")
	if career_m is Dictionary:
		for ev: Variant in career_m:
			var rec_m: Variant = (career_m as Dictionary)[ev]
			if rec_m is Dictionary and (rec_m as Dictionary).get("car") == RETIRED_CAR:
				(rec_m as Dictionary)["car"] = STARTER_CAR
	data["version"] = version
	return data


func _sanitize_setup(raw: Variant, car_id: String = "") -> Dictionary:
	var s: Dictionary = _default_setup(car_id)
	if not (raw is Dictionary):
		return s
	var d: Dictionary = raw
	s["paint_color"] = _as_color_html(d.get("paint_color"), DEFAULT_PAINT)
	s["rim_color"] = _as_color_html(d.get("rim_color"), str(s["rim_color"]))
	if d.get("paint_set") == true:
		s["paint_set"] = true
	var fin: Variant = d.get("paint_finish")  # optional (2026-12-12): absent = the car's own gloss, so older saves load unchanged
	if fin is String and PAINT_FINISHES.has(fin) and fin != "gloss":
		s["paint_finish"] = fin
	var raw_up: Variant = d.get("upgrades")
	if raw_up is Dictionary:
		var up: Dictionary = s["upgrades"]
		for part: String in UPGRADE_PARTS:
			up[part] = _as_int(raw_up.get(part), 0, 0, MAX_UPGRADE_LEVEL)
	return s


## A new setup: the model's own rim colour (CarBrands.MODEL_RIM, Kagero's gunmetal) or DEFAULT_RIM.
func _default_setup(car_id: String = "") -> Dictionary:
	return {
		"paint_color": DEFAULT_PAINT,
		"rim_color": CarBrands.default_rim(car_id).to_html(false) if CarBrands.MODEL_RIM.has(car_id) else DEFAULT_RIM,
		"upgrades": {"engine": 0, "tires": 0, "nitro": 0, "weight": 0},
	}


func _as_color_html(v: Variant, fallback: String) -> String:
	var base: Color = Color.from_string(fallback, Color.WHITE)
	if v is String:
		base = Color.from_string(v, base)
	return base.to_html(false)


## Integer field of a raw (unsanitized) career record, 0 when anything is missing or mistyped.
func _rec_int(career: Dictionary, event_id: String, field: String) -> int:
	var rec: Variant = career.get(event_id)
	return _as_int((rec as Dictionary).get(field), 0, 0, 1000) if rec is Dictionary else 0


func _as_car_id(v: Variant) -> String:
	return v if v is String and (v as String).length() <= 64 else ""


func _as_int(v: Variant, fallback: int, lo: int, hi: int) -> int:
	if v is int or v is float:
		return clampi(int(v), lo, hi)
	return fallback


func _as_float(v: Variant, fallback: float, lo: float, hi: float) -> float:
	if v is int or v is float:
		return clampf(float(v), lo, hi)
	return fallback


func _reward(table: PackedInt32Array, position: int) -> int:
	return table[position - 1] if position <= table.size() else 0


func _setups() -> Dictionary:
	return profile["car_setups"] as Dictionary


## The stored setup for car_id, created with defaults if missing. Changes to it are not saved by themselves.
func _setup_ref(car_id: String) -> Dictionary:
	var setups: Dictionary = _setups()
	if not setups.has(car_id):
		setups[car_id] = _default_setup(car_id)
	return setups[car_id] as Dictionary


func _set_color(car_id: String, key: String, color: Color) -> bool:
	if not has_car(car_id):
		return false
	var setup: Dictionary = _setup_ref(car_id)
	setup[key] = color.to_html(false)
	if key == "paint_color":
		setup["paint_set"] = true
		if iap_owns("vip_collection") and IapCatalog.is_vip_paint(color):
			setup["paint_finish"] = "metallic"
	_commit()
	return true
