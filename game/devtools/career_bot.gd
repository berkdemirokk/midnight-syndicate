extends Node
## Career playthrough bot: plays the career from a new save the way the game offers it, in real race scenes, and writes
## what happened per event. Machine evidence where no human has played the game end to end.
##   godot --headless --audio-driver Dummy --fixed-fps 60 --path game -s res://devtools/career_bot_boot.gd -- [options]
## (the boot script adds this node to the root: a -s script cannot name the autoloads at compile time)
## Run it with APPDATA pointing at an empty folder: the bot resets the profile it opens (user://career_bot_save.json).
## Options: --out=<json path> (default <repo>/evidence/playthrough/career_bot.json), --skill=0.97 (autopilot skill),
## --events=a,b (only these, in this order, after the shop rule), --max-races=N, --no-tail (ladder only),
## --no-cities (skip the city packs, Barcelona), --resume (keep the profile and continue the --out json: rows, blocked, tries and defences are read back; --max-races counts all rows).
## Rules: next event = a due district defence, else the first unlocked ladder event not yet passed (a podium, a win
## for a boss); the player drives the fastest owned car; before each race the bot buys a clearly faster car when it
## can pay for it; it upgrades (cheapest part first) only when no faster car is within its reputation. An event not passed after TRIES_BEFORE_GRIND tries is retried
## after GRINDS_PER_TRY replays of the race it can expect the most cash from; after TRIES_MAX tries it is logged as blocked.
## After the ladder the bot plays every open event once (TAIL first), then each in-development city pack through the city contract's own dev path
## (CityCatalog.dev_override: debug builds only, never a purchase; the city stays unpurchasable and nothing is written to the iap block),
## and writes a per-event and per-district report ("report" in the json: stuck, teleports, errors, blocked, unreached).
## Drift events get a handbrake pulse on corner entry on top of the AI (the AI driver never drifts by itself).

const SAVE: String = "user://career_bot_save.json"
const RACE: String = "res://race/race_scene.tscn"
const TRIES_BEFORE_GRIND: int = 2
const TRIES_MAX: int = 6
const GRINDS_PER_TRY: int = 2  ## replays for cash before each further try
const FASTER_KMH: float = 12.0  ## a car is worth buying when it is this much faster than the current one
const TELEPORT_M: float = 6.0  ## a car that moves further than this in one tick was reset
const DRIFT_CAR_SPEED_SHARE: float = 0.9  ## a drift event takes the shortest-wheelbase owned car with at least this share of the best top speed
const PRACTICE_SKILL_STEP: float = 0.01  ## a driver learns an event: each failed try of it adds this to the autopilot skill (capped at 1.0, the 0.97 start is the --skill flag)
const SECONDS_PER_LAP_CAP: float = 200.0
const TAIL: PackedStringArray = ["bogaz_escape", "pursuit_wharf_escape", "pursuit_wharf_survive", "pursuit_maslak_escape",
	"classic_cup", "hatch_cup", "galata_sprint", "galata_circuit", "galata_night"]


## Handbrake techniques for the drift events: [pulse s, max slip deg (with the rotation still to come), max start heading deg, max pulse km/h, rest s,
## sustain deg (the body slip the throttle holds in a drift), max start yaw rate, min bend curvature (0 = any steering)].
## Measured with the top-level Ardore Vampa (bosfor_yildirim, every part at level 5, --maxup) on drift_bogaz, one run each: 874, 837, 916, 970, 780, 765
## points (800 = the 2 star gate); on drift_harbour (gate for 1 star: 250) 598, 626, 410, 454, 333, 363 with 1 to 5 wall resets. The order puts the
## technique with the fewest resets on both events first. Each try of the same event uses the next one (a replay with the same one repeats the score).
const DRIFT_TECHNIQUES: Array = [
	[0.5, 30.0, 30.0, 110.0, 0.9, 26.0, 99.0, 0.0],
	[0.7, 35.0, 45.0, 999.0, 0.9, 28.0, 99.0, 0.0],
	[0.7, 40.0, 30.0, 999.0, 0.9, 28.0, 99.0, 0.0],
	[1.2, 50.0, 60.0, 999.0, 1.2, 28.0, 99.0, 0.0],
	[1.0, 45.0, 45.0, 999.0, 0.9, 30.0, 99.0, 0.0],
	[0.7, 40.0, 30.0, 999.0, 0.9, 24.0, 99.0, 0.0],
]


## Per-event techniques, tried first (the default list follows). The value list has four more entries than DRIFT_TECHNIQUES: edge margin m (0 = off),
## overspeed (share of the AI's target speed above which the AI keeps its brake, 0 = off), sustain_extra_deg (how far over the start heading the sustain
## throttle and a running pulse still hold; 0 = they let go as soon as the nose is over the start heading), max yaw rate rad/s (0 = off).
## Why: the default techniques sent the player into the guard rail in the CI career bot run 46885656775 (drift_bogaz 3, dolapdere_drift 1, taksim_drift 1
## recoveries): a pulse or the sustain throttle kept pushing while the nose was already 40 to 60 deg off the line, the car crossed the road sideways at
## 90 km/h and stopped at the opposite rail. One run per row on the maxed Vampa and on the stock one (2026-12-03, 60 fps headless):
## bogaz 1007 / 1018 points and 845 / 1121 points, no recovery; taksim 256 / 409 and 459 / 560 (gate 280), dolapdere 313 / 376 and 191 / 252, none either.
const EVENT_DRIFT_TECHNIQUES: Dictionary = {
	"drift_bogaz": [
		[0.7, 35.0, 45.0, 999.0, 0.9, 28.0, 99.0, 0.0, 0.0, 0.0, 0.0, 1.6],
		[0.7, 35.0, 45.0, 999.0, 0.9, 26.0, 99.0, 0.0, 0.0, 0.0, 10.0, 1.3],
	],
	"taksim_drift": [
		[0.7, 35.0, 45.0, 999.0, 0.9, 28.0, 99.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		[0.7, 35.0, 45.0, 140.0, 0.9, 26.0, 99.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
	"dolapdere_drift": [
		[0.7, 35.0, 45.0, 999.0, 0.9, 28.0, 99.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		[0.7, 35.0, 45.0, 140.0, 0.9, 26.0, 99.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	],
}


## AIDriver settings of the bot's own car (a human does not drive the lane-error slowdown the rivals have).
## Racecraft of a human, not of the rivals' safe pass rule: the rivals pull out only on near-straights (shift_stop_curvature 0.008,
## radius 125 m), freeze lane changes while braking into a bend, and a follower held to the speed of the car ahead never counts
## that car as slower. On the twisty Montjuic park loop and the 9 m Nisantasi street the bot therefore sat behind the third car all race
## (TRACE runs 2026-12-02: held behind it most laps, pass_ok false on nearly every bend), 4th whatever car it drove (q85: four
## cars, 166.3-166.8 s, rivals at 0.85 instead of 0.92-0.94 made it 182.3 s, still 4th). With these three settings and the same
## rivals: Montjuic 2nd in 159.0 s (maxed Ardore Vampa) and 3rd in 163.8 s (stock Revenant), Nisantasi reverse 3rd in 92.5 s.
const PLAYER_AI: Dictionary = {"lane_slack_lag_s": 0.8, "pass_held": 1.0, "shift_stop_curvature": 0.05, "corner_hold_curvature": 1.0}


## A driver brakes at the same point every lap (no brake noise) and takes a fast bend nearer the car's limit than the rivals' safety margin
## (corner_derate 0.3 to 0.15). maslak_elite, same car and seed: 105.28 s and 4th with the defaults, 103.65 s and 2nd with the first style
## (evidence/playthrough/career_bot_s20_maslak_*.json). Rivals keep their own settings.
## Brake noise and corner derate of the player by failed try of the event. Neon strip circuit sits 0.1 to 0.3 s from the podium cut; styles and
## skill move the race by 0.02 to 0.15 s there (one run each, 149.4 to 149.6 s), so a replay is a different draw, not a proven improvement.
const PLAYER_STYLES: Array[Dictionary] = [
	{"brake_noise": 0.0, "corner_derate": 0.15},
	{"brake_noise": 0.04, "corner_derate": 0.3},
	{"brake_noise": 0.0, "corner_derate": 0.3},
	{"brake_noise": 0.0, "corner_derate": 0.0},
	{"brake_noise": 0.04, "corner_derate": 0.15},
	{"brake_noise": 0.0, "corner_derate": 0.22},
]


class ErrLogger extends Logger:
	var count: int = 0
	var last: String = ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != Logger.ERROR_TYPE_WARNING:
			count += 1
			last = "%s:%d in %s: %s %s" % [file, line, function, code, rationale]


## Handbrake pulse into corners for drift events; a child of the player after the AIDriver, so it runs after it.
class DriftAssist extends Node:
	const PULSE_LEAD_S: float = 0.25  ## s of yaw rate added to the slip angle when the pulse ends
	const SUSTAIN_GAIN: float = 0.05  ## throttle per deg of body slip under the target
	const CORNER_LOOK_M: float = 15.0  ## m ahead of the car where the bend is read
	var hold_s: float = 0.7  ## length of a pulse
	var max_angle_deg: float = 35.0  ## slip angle (plus the rotation still to come, PULSE_LEAD_S) beyond which the pulse ends (held 0.7 s with no limit a hypercar spun to 50 deg into the wall)
	var start_heading_deg: float = 25.0  ## no pulse while the nose is further than this off the line (the second pulse of a spin made it worse)
	var max_pulse_kmh: float = 999.0  ## no pulse faster than this
	var rest_s: float = 1.6  ## time from the start of a pulse to the next possible one
	var sustain_deg: float = 0.0  ## 0 = off; body slip the throttle controller holds while drifting
	var max_start_yaw: float = 99.0  ## rad/s: no pulse while the car already turns faster (a second pulse in a rotation spun the car through 90 deg)
	var corner_k: float = 0.0  ## 1/m, 0 = off (a pulse on any steering input). A pulse starts only for a bend at least this tight, steered into it: on a straight the old trigger (steer > 0.1) fired the pulse on every small correction and the car wobbled +-30 deg
	var edge_margin_m: float = 0.0  ## m, 0 = off. No pulse starts (and a running one ends) while the car is closer than this to the road edge (the guard rail): a pulse there threw the car into the rail
	var overspeed: float = 0.0  ## 0 = off. While the car is faster than this times the AI's target speed (read where the AI reads it), the AI keeps its brake: no pulse, no sustain throttle. The sustain override held full throttle into a bend the AI wanted to take at 45 km/h (taksim_drift 126 km/h, drift_bogaz) and the car left the road into the rail
	var max_yaw_rate: float = 0.0  ## rad/s, 0 = off. Above it (at speed) a running pulse ends and the sustain throttle lets go: the AI's brake and wheel take the slide
	var abort_pulse: bool = false  ## a running pulse also ends beyond start_heading_deg + sustain_extra_deg (off = the original technique)
	var sustain_extra_deg: float = 20.0  ## deg over start_heading_deg up to which the sustain throttle and a running pulse keep the AI's brake and wheel out of it; beyond it the AI catches the slide alone (the sustain at 40 to 60 deg off the line carried the car across the road into the rail)
	var car: ArcadeCar
	var ai: AIDriver
	var _hold: float = 0.0
	var _rest: float = 0.0

	## The slowest AI target speed (m/s) over the stretch it reads ahead of the car.
	func _ai_target_ms() -> float:
		var v: float = maxf(car.forward_speed, 0.0)
		var look: float = minf(ai.target_look_ahead_time * v, ai.target_look_ahead_max)
		return minf(ai._target_speed(ai._last_s), ai._target_speed(ai._last_s + look))

	func _physics_process(delta: float) -> void:
		if car == null:
			return
		_rest -= delta
		var k: float = ai._track.get_curvature(ai._last_s + CORNER_LOOK_M) if ai != null and corner_k > 0.0 else 0.0
		var heading_ok: bool = ai == null or absf(ai._heading_signed_deg(ai._last_s)) < start_heading_deg
		if edge_margin_m > 0.0 and ai != null:
			var span: Vector2 = ai._track.get_road_span(ai._last_s)
			if minf(ai._lat_me - span.x, span.y - ai._lat_me) < edge_margin_m:  # too close to the rail: no pulse, a running one ends
				_hold = 0.0
				heading_ok = false
		var too_fast: bool = false
		if max_yaw_rate > 0.0 and absf(car.angular_velocity.y) > max_yaw_rate and car.speed_kmh > 40.0:  # the nose is swinging round faster than a drift needs: let go (the sustain and the handbrake carried the car into a spin)
			too_fast = true
			_hold = 0.0
		if overspeed > 0.0 and ai != null:
			var v: float = maxf(car.forward_speed, 0.0)
			too_fast = v > _ai_target_ms() * overspeed
			if too_fast:
				_hold = 0.0
				heading_ok = false
		# Sustain: the AI lifts the throttle and brakes in any slide (slide rule: full brake at 17 deg), which ends the drift (and its
		# score) at once, and a brake in a 40 deg slide of the upgraded hypercar spun it to 90 deg into the wall. While the car drifts in
		# a bend and still faces roughly along the line, a throttle controller holds the body slip at sustain_deg: no brake, throttle up
		# when under the target, off when over it (the AI's counter-steer stays).
		if sustain_deg > 0.0 and not too_fast and _hold <= 0.0 and car.is_drifting and (corner_k <= 0.0 or absf(k) >= corner_k * 0.5) 				and (ai == null or absf(ai._heading_signed_deg(ai._last_s)) < start_heading_deg + sustain_extra_deg):
			car.input.brake = 0.0
			car.input.throttle = clampf(0.5 + (sustain_deg - absf(car.drift_angle_deg)) * SUSTAIN_GAIN, 0.0, 1.0)
		if _hold > 0.0 and abort_pulse and ai != null and absf(ai._heading_signed_deg(ai._last_s)) > start_heading_deg + sustain_extra_deg:
			_hold = 0.0
		if _hold > 0.0:
			_hold -= delta
			if absf(car.drift_angle_deg) + rad_to_deg(absf(car.angular_velocity.y)) * PULSE_LEAD_S > max_angle_deg:
				_hold = 0.0
				return
			car.input.handbrake = true
			car.input.throttle = 1.0
			car.input.brake = 0.0  # the AI's slide rule had braked (full brake from 17 deg of slip): brake and handbrake with full throttle together
			var dir: float = signf(k) if corner_k > 0.0 else signf(car.input.steer)
			car.input.steer = dir * maxf(absf(car.input.steer), 0.6)
		elif _rest <= 0.0 and car.speed_kmh > 65.0 and car.speed_kmh < max_pulse_kmh and absf(car.angular_velocity.y) < max_start_yaw and heading_ok 				and ((corner_k > 0.0 and absf(k) >= corner_k) or (corner_k <= 0.0 and absf(car.input.steer) > 0.1)):
			_hold = hold_s
			_rest = rest_s


var _err := ErrLogger.new()
var _rows: Array[Dictionary] = []
var _tries: Dictionary = {}
var _blocked: Array[String] = []
var _skill: float = 0.97
var _defences: int = 0
var _telemetry: bool = false  ## --telemetry: per-frame state for the 5 s before each stuck reset, in row["telemetry"]
var _cities_on: bool = false  ## the city packs are part of this run (default on for a full run)
var _max_races: int = 0
var _fixed_car: String = ""  ## --car=<id>: that car drives every race (comparable counts), shop off


func _ready() -> void:
	OS.add_logger(_err)
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(key):
			return a.trim_prefix(key)
	return fallback


func _run() -> void:
	MusicPlayer.get_instance()
	UiSounds.get_instance()
	await get_tree().process_frame
	_skill = float(_arg("--skill=", "0.97"))
	var out_path: String = _arg("--out=", ProjectSettings.globalize_path("res://").path_join("../evidence/playthrough/career_bot.json"))
	var max_races: int = int(_arg("--max-races=", "400"))
	_max_races = max_races
	var only: PackedStringArray = _arg("--events=", "").split(",", false)
	GameState.open_profile(SAVE)
	if "--resume" in OS.get_cmdline_user_args():  # continue the run of the same out json and APPDATA save (one tool call cannot hold a whole career)
		var prev: Variant = JSON.parse_string(FileAccess.get_file_as_string(out_path))
		if prev is Dictionary and (prev as Dictionary).has("tries"):
			for r: Variant in (prev as Dictionary)["rows"]:
				_rows.append(r as Dictionary)
			for b: Variant in (prev as Dictionary)["blocked"]:
				_blocked.append(str(b))
			_tries = (prev as Dictionary)["tries"] as Dictionary
			_defences = int((prev as Dictionary)["defences"])
			_err.count += int((prev as Dictionary).get("errors", 0))  # keep the earlier chunks' error count
		else:
			push_error("career_bot --resume: no resumable out json at " + out_path)
			get_tree().quit(2)
			return
	else:
		GameState.reset_profile()
	GameState.set_onboarded()
	_fixed_car = _arg("--car=", "")
	_telemetry = "--telemetry" in OS.get_cmdline_user_args()
	if _fixed_car != "":
		GameState.own_car(_fixed_car)
		GameState.select_car(_fixed_car)
		if "--maxup" in OS.get_cmdline_user_args():  # every part of the fixed car at the top level (the car of the late career)
			GameState.add_cash(100000000)
			for part: String in GameState.UPGRADE_PARTS:
				while GameState.get_upgrade_level(_fixed_car, part) < GameState.MAX_UPGRADE_LEVEL and GameState.upgrade(_fixed_car, part):
					pass
			GameState.add_cash(-100000000)
	if not only.is_empty():
		GameState.add_cash(int(_arg("--cash=", "0")))
		GameState.add_rep(int(_arg("--rep=", "0")))
		for id: String in only:
			_shop()
			_tries[id] = int(_tries.get(id, 0)) + 1  # a repeated listed event cycles the drift techniques like the ladder tries do
			_rows.append(await _race(id, "listed"))
	else:
		_cities_on = "--no-cities" not in OS.get_cmdline_user_args() and "--no-tail" not in OS.get_cmdline_user_args()
		if _cities_on and not CityCatalog.dev_unlocked():
			CityCatalog.dev_override = true  # the contract's test switch for in_development cities; no purchase is granted
		while _rows.size() < max_races:
			var pick: Array = _next_event()
			if pick.is_empty():
				break
			_shop()
			_rows.append(await _race(str(pick[0]), str(pick[1])))
			_write(out_path)
	_write(out_path)
	var cov: Dictionary = coverage()
	print("CAREER_BOT races=%d blocked=%s districts=%s defences=%d cash=%d rep=%d level=%d errors=%d" % [_rows.size(), str(_blocked),
		str(GameState.owned_districts()), _defences, GameState.get_cash(), GameState.get_rep(), GameState.get_level(), _err.count])
	print("CAREER_BOT_COVERAGE events %d/%d played, unreached=%s" % [int(cov["covered"]), int(cov["total"]), str(cov["unreached"])])
	get_tree().quit(0 if _blocked.is_empty() and _err.count == 0 else 1)


## True when the event's result opens what comes after it: a win for a boss, a podium (2 stars) otherwise.
## A city pack event follows its own ladder (the next raceable event of the city); a side district's qualifier needs the podium its boss asks for.
static func passed(id: String) -> bool:
	if EventCatalog.is_boss(id):
		return int(GameState.career_record(id).get("best_position", 0)) == 1
	if CityCatalog.is_city_event(id):
		var ladder: Array[String] = CityCatalog.raceable_event_ids(CityCatalog.city_of_event(id))
		var i: int = ladder.find(id)
		return GameState.event_stars(id) >= (2 if i >= 0 and i + 1 < ladder.size() else 1)
	if EventCatalog.is_open(id) and not _is_side_qualifier(id):
		return GameState.event_stars(id) >= 1  # open rows gate nothing (events.gd): next_id() names the following ladder event, which never waits on them
	if _is_side_qualifier(id):
		return GameState.event_stars(id) >= (1 if bool(GameState.profile.get("legacy_unlocks", false)) else 2)
	var next: String = EventCatalog.next_id(id)
	if next == "" or not EventCatalog.unlock_gate(next).is_empty():
		return GameState.event_stars(id) >= 1  # nothing waits on this result: a finish is enough
	return GameState.event_stars(id) >= 2


## True for a race the boss of a side district asks a podium in (DistrictCatalog "qualifiers").
static func _is_side_qualifier(id: String) -> bool:
	for d: int in range(DistrictCatalog.MAIN_DISTRICTS + 1, DistrictCatalog.count() + 1):
		if DistrictCatalog.find(d).has("qualifiers") and (DistrictCatalog.find(d)["qualifiers"] as Array).has(id):
			return true
	return false


## The tries, grind and block rule of one event: [id, why] to race it now, a grind race for cash first, or [] when it is blocked.
func _attempt(id: String, why: String) -> Array:
	var n: int = int(_tries.get(id, 0))
	if n >= TRIES_MAX:
		if not _blocked.has(id):
			_blocked.append(id)
		return []
	var g: int = int(_tries.get("grind:" + id, 0))
	if n >= TRIES_BEFORE_GRIND and g < (n - TRIES_BEFORE_GRIND + 1) * GRINDS_PER_TRY:
		_tries["grind:" + id] = g + 1
		return [_best_paying(), "cash for " + id]
	_tries[id] = n + 1
	return [id, why]


func _played(id: String) -> bool:
	for r: Dictionary in _rows:
		if str(r.get("event", "")) == id:
			return true
	return false


## [event id, reason] or [] when everything is done (or what is left is blocked or behind a blocked event, or the open and city events are off).
func _next_event() -> Array:
	for d: int in range(1, DistrictCatalog.count() + 1):
		if GameState.owns_district(d) and DistrictCatalog.under_attack(d):
			return [DistrictCatalog.boss_id(d), "defence"]
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if EventCatalog.is_open(id) or passed(id) or _blocked.has(id):
			continue
		if not GameState.is_event_unlocked(id):
			if GameState.boss_rep_missing(id) > 0:
				return [_best_paying(), "rep for " + id]
			if DistrictCatalog.qualifiers_missing(id) > 0:  # a side district's boss: the podium in its qualifiers first (open races off the ladder)
				for q: String in DistrictCatalog.qualifiers(DistrictCatalog.of_boss(id)):
					if not passed(q) and not _blocked.has(q) and GameState.is_event_unlocked(q):
						var qp: Array = _attempt(q, "ladder")
						if not qp.is_empty():
							return qp
			continue  # behind a blocked event
		var pick: Array = _attempt(id, "ladder")
		if not pick.is_empty():
			return pick
	if "--no-tail" in OS.get_cmdline_user_args():
		return []
	for id: String in _open_events():  # every open event once: the showcase, the cups, the Galata and the district starters
		if not _played(id):
			return [id, "open"]
	if _cities_on:
		for cid: String in CityCatalog.ids():
			if cid == CityCatalog.default_city() or not CityCatalog.is_playable(cid):
				continue
			for id: String in CityCatalog.raceable_event_ids(cid):
				if passed(id) or _blocked.has(id) or not GameState.is_event_unlocked(id):
					continue
				var cp: Array = _attempt(id, "city")
				if not cp.is_empty():
					return cp
	return []


## The open events, the TAIL order first (as the earlier bot runs played them), then the rest in catalog order.
func _open_events() -> Array[String]:
	var out: Array[String] = []
	for id: String in TAIL:
		if EventCatalog.is_open(id):
			out.append(id)
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if EventCatalog.is_open(id) and not out.has(id):
			out.append(id)
	return out


## The race to replay for cash or reputation: the unlocked race the bot can expect the most cash from, going by its
## own best finish there (an open race it has not tried counts as a second place). A player does the same: the open
## first race pays a win every time, a later race where the car finishes fifth pays nothing.
func _best_paying() -> String:
	var best: String = EventCatalog.id_at(0)
	var best_cash: float = -1.0
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if EventCatalog.is_pursuit(id) or EventCatalog.mode_of(id) != RaceConfig.MODE_RACE or EventCatalog.is_time_event(id) or not GameState.is_event_unlocked(id):
			continue
		var place: int = int(GameState.career_record(id).get("best_position", 0))
		if place == 0:
			place = 2 if EventCatalog.is_open(id) else 99
		var cash: float = EventCatalog.reward_multiplier(id) * float(GameState.REWARD_CASH[place - 1]) if place <= GameState.REWARD_CASH.size() else 0.0
		if cash > best_cash:
			best_cash = cash
			best = id
	return best


## The technique number n (0 = the first try of an event) as the --drift= value list.
static func technique_args(n: int, event_id: String = "") -> PackedStringArray:
	var out := PackedStringArray()
	var own: Array = EVENT_DRIFT_TECHNIQUES.get(event_id, []) as Array
	var pick: Array = own[n] as Array if n < own.size() else DRIFT_TECHNIQUES[(n - own.size()) % DRIFT_TECHNIQUES.size()] as Array
	for v: Variant in pick:
		out.append(str(v))
	return out


## Adds the handbrake assist to the scene's autopilot player; dp is the value list of DRIFT_TECHNIQUES (see there).
static func attach_drift_assist(scene: RaceScene, dp: PackedStringArray) -> DriftAssist:
	var da := DriftAssist.new()
	da.car = scene.player
	da.ai = scene.player_ai
	da.hold_s = float(dp[0])
	da.max_angle_deg = float(dp[1])
	da.start_heading_deg = float(dp[2])
	da.max_pulse_kmh = float(dp[3])
	da.rest_s = float(dp[4])
	da.sustain_deg = float(dp[5])
	da.max_start_yaw = float(dp[6]) if dp.size() > 6 else 99.0
	da.corner_k = float(dp[7]) if dp.size() > 7 else 0.0
	da.edge_margin_m = float(dp[8]) if dp.size() > 8 else 0.0
	da.overspeed = float(dp[9]) if dp.size() > 9 else 0.0
	da.sustain_extra_deg = float(dp[10]) if dp.size() > 10 else 20.0
	da.abort_pulse = dp.size() > 10
	da.max_yaw_rate = float(dp[11]) if dp.size() > 11 else 0.0
	scene.player_ai.process_physics_priority = AIDriver.AI_PHYSICS_PRIORITY - 1
	da.process_physics_priority = AIDriver.AI_PHYSICS_PRIORITY  # after the AI wrote the input, before the car reads it
	scene.player.add_child(da)
	return da


static func _top(id: String) -> float:
	var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
	return spec.top_speed_kmh if spec != null else 0.0


## Buy a clearly faster car when the cash and reputation allow it, drive the fastest owned car, then upgrade it.
func _shop() -> void:
	if _fixed_car != "":  # --car=: the same car in every race, no buying or upgrades
		return
	var cur: String = GameState.get_selected_car()
	var buy: String = ""
	for id: String in CarCatalog.available_ids():
		if not GameState.has_car(id) and CarCatalog.rep_needed(id) <= GameState.get_rep() and CarCatalog.price(id) <= GameState.get_cash() \
				and _top(id) >= _top(cur) + FASTER_KMH and (buy == "" or _top(id) > _top(buy)):
			buy = id
	if buy != "":
		GameState.buy_car(buy, CarCatalog.price(buy))
	for id: String in CarCatalog.available_ids():
		if GameState.has_car(id) and _top(id) > _top(GameState.get_selected_car()):
			GameState.select_car(id)
	cur = GameState.get_selected_car()
	# Saving rule: while a clearly faster car is within the player's reputation, the cash is kept for it (upgrades on
	# the old car starved the next purchase in the first runs and the bot sat in fifth place with no income).
	for id: String in CarCatalog.available_ids():
		if not GameState.has_car(id) and CarCatalog.rep_needed(id) <= GameState.get_rep() and _top(id) >= _top(cur) + FASTER_KMH:
			return
	while true:
		var part: String = ""
		for p: String in GameState.UPGRADE_PARTS:
			var lvl: int = GameState.get_upgrade_level(cur, p)
			if lvl < GameState.MAX_UPGRADE_LEVEL and GameState.upgrade_cost(p, lvl) <= GameState.get_cash() \
					and (part == "" or GameState.upgrade_cost(p, lvl) < GameState.upgrade_cost(part, GameState.get_upgrade_level(cur, part))):
				part = p
		if part == "" or not GameState.upgrade(cur, part):
			break


func _race(id: String, why: String) -> Dictionary:
	if EventCatalog.mode_of(id) == RaceConfig.MODE_DRIFT and _fixed_car == "":
		GameState.select_car(_drift_car())  # before config_for: the config copies the selected car
	var cfg: RaceConfig = EventCatalog.config_for(id)
	var row: Dictionary = {"n": _rows.size() + 1, "event": id, "why": why, "car": GameState.get_selected_car(), "mode": EventCatalog.mode_of(id),
		"pursuit": EventCatalog.is_pursuit(id), "position": 0, "stars": 0, "time_s": 0.0, "score": 0.0, "finished": false, "busted": false}
	var defence: bool = why == "defence"
	if cfg == null:
		row["error"] = "no config"
		return row
	cfg.autopilot = true
	cfg.autopilot_skill = minf(_skill + PRACTICE_SKILL_STEP * (maxf(float(_tries.get(id, 1)) - 1.0, 0.0) if why == "ladder" or why == "city" else 0.0), 1.0)  # each failed try of an event is practice
	var err0: int = _err.count
	var scene: RaceScene = (load(RACE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	get_tree().root.add_child(scene)
	for i: int in 600:
		if scene.race != null and scene.player != null:
			break
		await get_tree().physics_frame
	if scene.race == null:
		row["error"] = "race did not build"
		scene.queue_free()
		return row
	if cfg.mode == RaceConfig.MODE_DRIFT:
		# --drift=hold s,max slip deg,max start heading deg,max pulse km/h,rest s,sustain deg overrides the technique; by default each
		# try of the same event uses the next technique of DRIFT_TECHNIQUES (a replay with the same one repeats the same score).
		var dp: PackedStringArray = _arg("--drift=", "").split(",", false)
		if dp.size() < 8:
			dp = technique_args(maxi(int(_tries.get(id, 1)) - 1, 0), id)
		attach_drift_assist(scene, dp)
		row["drift_technique"] = ",".join(dp)
	row["field"] = scene.cars.size()
	var roster: Array = []  ## [spec name, top km/h, AI skill, rubber band max] per car, the player last: who is in the field
	for car: ArcadeCar in scene.cars:
		var rd0: AIDriver = car.get_node_or_null(RaceScene.AI_NAME) as AIDriver
		roster.append([car.spec.display_name, roundi(car.spec.top_speed_kmh), snappedf(rd0.skill, 0.001) if rd0 != null else 0.0, snappedf(rd0.rubber_band_max, 0.001) if rd0 != null else 0.0])
	row["roster"] = roster
	_apply_ai_overrides(scene)
	var style_i: int = int(_tries.get(id, 1)) - 1 if why == "ladder" or why == "city" else 0
	row["skill"] = cfg.autopilot_skill  # evidence: what this try actually used
	row["style"] = style_i % PLAYER_STYLES.size()
	_apply_player_ai(scene, style_i)
	var last: Dictionary = {}
	var seen_stuck: Dictionary = {}
	var stuck_at: Array = []
	var teleport_at: Array = []
	var tele: Dictionary = {}  ## car -> ring of per-frame telemetry (--telemetry): the 5 s before a reset
	var tele_dump: Array = []
	var impacts: Array = []
	var probe: Dictionary = {}
	var dstat: Array = [0, 0, 0.0, 0.0]  ## drift events: ticks, ticks drifting, sum |slip|, sum km/h
	var probe_side: Dictionary = {}
	var probe_rows: Array = []
	var prev_kmh: Dictionary = {}
	var lane_err: Dictionary = {}  ## car model -> [sum of squared lane error, samples]
	var teleports: int = 0
	var player_resets: int = 0
	var cap: int = int((float(cfg.laps) * SECONDS_PER_LAP_CAP + maxf(cfg.time_limit_s, float(EventCatalog.find(id).get("survive_s", 0.0))) + 60.0) * 60.0)
	var frames: int = 0
	while frames < cap and scene.race.state != RaceManager.State.FINISHED and not scene._pursuit_busted:
		await get_tree().physics_frame
		frames += 1
		if scene.race.state != RaceManager.State.RACING:
			continue
		for car: ArcadeCar in scene.cars:
			if not is_instance_valid(car):
				continue
			var ai: AIDriver = car.get_node_or_null(RaceScene.AI_NAME) as AIDriver
			if ai != null and car.speed_kmh > 60.0 and absf(scene.track.get_curvature(ai._last_s)) < 0.0008:  # lane-keeping on straights: how far the car is off its lane target
				var key: String = car.spec.display_name
				var e: Array = lane_err.get(key, [0.0, 0])
				e[0] = float(e[0]) + (ai._lat_me - ai._lane_cmd) * (ai._lat_me - ai._lane_cmd)
				e[1] = int(e[1]) + 1
				lane_err[key] = e
			if car == scene.player and ai != null and "--laneprobe" in OS.get_cmdline_user_args():
				var bk: int = int(ai._last_s / 50.0)
				var lp: Array = probe.get(bk, [0, 0, 0.0, 0.0])
				var le: float = absf(ai._lat_me - ai._lane_cmd)
				lp[0] = int(lp[0]) + 1
				lp[1] = int(lp[1]) + (1 if le > 1.0 else 0)
				lp[2] = float(lp[2]) + le
				lp[3] = float(lp[3]) + car.speed_kmh
				probe[bk] = lp
				var pw: PackedStringArray = _arg("--probe_s=", "").split(",", false)
				if pw.size() == 2 and ai._last_s > float(pw[0]) and ai._last_s < float(pw[1]) and frames % 6 == 0 and probe_rows.size() < 400:
					probe_rows.append([snappedf(scene.race.race_time, 0.1), roundi(ai._last_s), snappedf(ai._lat_me, 0.1), snappedf(ai._lane_cmd, 0.1), roundi(car.speed_kmh),
						snappedf(scene.track.get_curvature(ai._last_s + 10.0), 0.0001), roundi(scene.track.get_target_speed(ai._last_s) * 3.6), snappedf(car.input.steer, 0.01), snappedf(car.input.throttle, 0.01), snappedf(car.input.brake, 0.01),
						snappedf(car.angular_velocity.y, 0.01), snappedf(ai._yaw_gain, 0.01)])
				if le > 1.0:  # inside or outside of the bend: + = the car is on the inner side of its lane target
					var kk: float = scene.track.get_curvature(ai._last_s + 15.0)
					var side: String = "straight" if absf(kk) < 0.002 else ("inside" if (ai._lat_me - ai._lane_cmd) * kk > 0.0 else "outside")
					probe_side[side] = int(probe_side.get(side, 0)) + 1
			if car == scene.player and ai != null and frames % 60 == 0 and "--trace" in OS.get_cmdline_user_args():  # diagnosis: why the player is where it is, once a second
				print("TRACE t=%.0f s=%.0f pos=%d kmh=%.0f want=%.0f held=%s pass_ok=%s side=%d zone_curv=%.4f lat=%.1f near=%d width=%.1f" % [scene.race.race_time, ai._last_s,
					scene.race.get_position(car), car.speed_kmh, scene.track.get_target_speed(ai._last_s) * 3.6 * ai.skill,
					str(ai._held), str(ai._pass_ok), ai._pass_side, ai._zone_curv, ai._lat_me, ai._near_n, scene.track.width])
			if _telemetry and ai != null:
				_tele_push(tele, car, ai, scene.track, scene)
				_impact_probe(impacts, prev_kmh, car, ai, scene, tele)
			if ai != null and ai.stuck_count > int(seen_stuck.get(car, 0)):
				if _telemetry:
					tele_dump.append({"car": car.spec.display_name, "t": snappedf(scene.race.race_time, 0.1), "rows": (tele[car] as Array).duplicate()})
			if ai != null and ai.stuck_count > int(seen_stuck.get(car, 0)):  # where on the lap, how fast, which car
				seen_stuck[car] = ai.stuck_count
				stuck_at.append([car.spec.display_name, roundi(ai._last_s), roundi(car.speed_kmh), snappedf(scene.race.race_time, 0.1), roundi(car.global_position.x), roundi(car.global_position.z)] + _reset_probe(car, scene.track, ai._last_s))
			if car == scene.player and cfg.mode == RaceConfig.MODE_DRIFT:
				dstat[0] += 1
				if car.is_drifting:
					dstat[1] += 1
					dstat[2] += absf(car.drift_angle_deg)
					dstat[3] += car.speed_kmh
			var p: Vector3 = car.global_position
			if last.has(car) and p.distance_to(last[car]) > TELEPORT_M:
				teleports += 1
				if car == scene.player:
					player_resets += 1
				teleport_at.append([car.spec.display_name, roundi(last[car].x), roundi(last[car].z), roundi(p.x), roundi(p.z), snappedf(scene.race.race_time, 0.1)])
			last[car] = p
	for i: int in 20:
		await get_tree().physics_frame
	row["frames"] = frames
	if int(dstat[0]) > 0:
		var nd: float = maxf(float(dstat[1]), 1.0)
		row["drift_stats"] = {"share_drifting": snappedf(float(dstat[1]) / float(dstat[0]), 0.01), "mean_slip_deg": snappedf(float(dstat[2]) / nd, 0.1), "mean_kmh": roundi(float(dstat[3]) / nd)}
	if not probe.is_empty():
		var pr: Array = []
		for bk: int in probe:
			var lp: Array = probe[bk]
			pr.append([bk * 50, int(lp[0]), snappedf(float(lp[1]) / float(lp[0]), 0.01), snappedf(float(lp[2]) / float(lp[0]), 0.01), roundi(float(lp[3]) / float(lp[0]))])
		row["laneprobe_side"] = probe_side
		row["laneprobe_rows"] = probe_rows
		row["laneprobe"] = pr  # [s m, ticks, share of ticks >1 m off the lane, mean abs lane error m, mean km/h]
	row["finished"] = scene.race.state == RaceManager.State.FINISHED
	row["busted"] = scene._pursuit_busted
	var order: Array = []
	for r: Dictionary in scene.last_results:
		order.append([str(r.get("name", "")), int(r.get("position", 0)), snappedf(float(r.get("total_time", 0.0)), 0.01), bool(r.get("is_player", false))])
	row["results"] = order  # finishing order: [name, position, time s, is player]
	for r: Dictionary in scene.last_results:
		if bool(r.get("is_player", false)):
			row["position"] = int(r.get("position", 0))
			row["time_s"] = snappedf(float(r.get("total_time", 0.0)), 0.01)
			row["score"] = snappedf(float(r.get("score", 0.0)), 0.1)
	row["stars"] = EventCatalog.stars_for(id, float(row["time_s"]), int(row["position"]), float(row["score"])) if bool(row["finished"]) and not bool(row["busted"]) else 0
	var stuck: int = 0
	var stuck_by: Dictionary = {}  # car model -> recoveries: which cars wedge
	for car: ArcadeCar in scene.cars:
		var d: AIDriver = car.get_node_or_null(RaceScene.AI_NAME) as AIDriver if is_instance_valid(car) else null
		if d != null:
			stuck += d.stuck_count
			if d.stuck_count > 0:
				var key: String = ("player " if car == scene.player else "") + car.spec.display_name
				stuck_by[key] = int(stuck_by.get(key, 0)) + d.stuck_count
	row["stuck_by"] = stuck_by
	var rms: Dictionary = {}
	for key: String in lane_err:
		var e: Array = lane_err[key]
		if int(e[1]) > 200:
			rms[key] = snappedf(sqrt(float(e[0]) / float(e[1])), 0.01)
	row["lane_rms_m"] = rms  # per car model: RMS of (lateral offset - lane target) on straights above 60 km/h
	if _telemetry:
		row["telemetry"] = tele_dump
		row["impacts"] = impacts
	row["stuck_at"] = stuck_at  # [car, lap offset m, km/h, race time s, x, z]
	row["teleport_at"] = teleport_at  # [car, from x, from z, to x, to z, race time s]
	var traffic: Node = scene._world.get_node_or_null("Traffic") if scene._world != null else null
	row["stuck"] = stuck
	row["teleports"] = teleports
	row["player_resets"] = player_resets  # the 6 m metric (kept to compare with the first run); a reset that lands near the car is not seen by it
	var resets: int = 0  # direct count: every teleport onto the line by an AIDriver
	var player_direct: int = 0
	for car: ArcadeCar in scene.cars:
		var rd: AIDriver = car.get_node_or_null(RaceScene.AI_NAME) as AIDriver if is_instance_valid(car) else null
		if rd != null:
			resets += rd.reset_count
			if car == scene.player:
				player_direct += rd.reset_count
	row["resets"] = resets
	row["player_resets_direct"] = player_direct
	row["traffic_hits"] = int(traffic.get("hit_count")) if traffic != null else -1
	row["script_errors"] = _err.count - err0
	if _err.count > err0:
		row["last_error"] = _err.last
	row["cash"] = GameState.get_cash()
	row["rep"] = GameState.get_rep()
	row["level"] = GameState.get_level()
	row["districts"] = GameState.owned_districts().duplicate()
	row["passed"] = passed(id)
	if defence:
		_defences += 1
		row["defended"] = GameState.owns_district(DistrictCatalog.of_boss(id))
	print("BOT %3d %-24s %-18s car=%-16s pos=%d/%d stars=%d t=%.1f stuck=%d tp=%d hits=%d err=%d cash=%d rep=%d%s" % [int(row["n"]), id, why, str(row["car"]),
		int(row["position"]), int(row["field"]), int(row["stars"]), float(row["time_s"]), stuck, teleports, int(row["traffic_hits"]), int(row["script_errors"]),
		int(row["cash"]), int(row["rep"]), ("" if bool(row["finished"]) else (" BUSTED" if bool(row["busted"]) else " NOT FINISHED")) + ((" " + str(stuck_by)) if not stuck_by.is_empty() else "")])
	scene.queue_free()
	for i: int in 10:
		await get_tree().physics_frame
	return row


## At a stuck reset: heading error vs the track (deg, + = nose to the right of the line), forward speed (m/s), the track
## sample index, and the collider 3 m to each side and ahead at bumper height ("" = nothing hit).
func _reset_probe(car: ArcadeCar, track: Track, s: float) -> Array:
	var b: Basis = car.global_transform.basis
	var fwd: Vector3 = -b.z
	var tg: Vector3 = track.get_tangent_at(s)
	var head: float = rad_to_deg(atan2(fwd.x * tg.z - fwd.z * tg.x, fwd.x * tg.x + fwd.z * tg.z))
	var idx: int = roundi(s / (track.length / float(track.get_minimap_points().size())))
	var space: PhysicsDirectSpaceState3D = car.get_world_3d().direct_space_state
	var o: Vector3 = car.global_position + Vector3.UP * 0.4
	var hit_names: Array = []
	for d: Vector3 in [-b.x, b.x, fwd]:
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o, o + d * 3.0)
		q.exclude = [car.get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		hit_names.append(String((hit["collider"] as Node).name) if hit.has("collider") else "")
	return [snappedf(head, 0.1), snappedf(car.forward_speed, 0.01), idx, hit_names[0], hit_names[1], hit_names[2]]


## One telemetry row (0.033 s): [x, z, s, lateral m, km/h, fwd m/s, lateral speed m/s, yaw rate rad/s,
## heading err deg (+ = nose left of the line), steer, throttle, brake, handbrake, nitro, grounded wheels, y, lane cmd, drifting,
## nearest traffic ahead: along, lateral, dir, curvature (+ = right), target km/h, road span left, right]. Every 2 frames, last 200 rows.
func _tele_push(tele: Dictionary, car: ArcadeCar, ai: AIDriver, track: Track, scene: RaceScene) -> void:
	if not tele.has(car):
		tele[car] = []
	var n: int = Engine.get_physics_frames()
	if n % 2 != 0:
		return
	var s: float = ai._last_s
	var tg: Vector3 = track.get_tangent_at(s)
	var fwd: Vector3 = -car.global_transform.basis.z
	var head: float = rad_to_deg(atan2(fwd.x * tg.z - fwd.z * tg.x, fwd.x * tg.x + fwd.z * tg.z))
	var lat_v: float = car.linear_velocity.dot(Vector3(-tg.z, 0.0, tg.x))
	var c: Vector3 = track.get_point_at(s)
	var lat: float = Vector3(car.global_position.x - c.x, 0.0, car.global_position.z - c.z).dot(Vector3(-tg.z, 0.0, tg.x))
	var ring: Array = tele[car]
	var tr: Array = [0.0, 0.0, 0.0]  ## nearest traffic car ahead (race direction) within 150 m: along m, actual lateral m, dir
	var traffic: Node = scene._world.get_node_or_null("Traffic") if scene._world != null else null
	if traffic != null:
		var best: float = 150.0
		for t: Node3D in traffic.get("cars"):
			if is_instance_valid(t) and bool(t.get("placed")):
				var ts: float = float(t.get("s"))
				var al: float = fposmod(ts - s + track.length * 0.5, track.length) - track.length * 0.5
				if al > -3.0 and al < best:
					best = al
					tr = [snappedf(al, 0.1), snappedf(track.get_lateral_offset(t.global_position, ts), 0.1), int(t.get("dir"))]
	ring.append([snappedf(car.global_position.x, 0.1), snappedf(car.global_position.z, 0.1), roundi(s), snappedf(lat, 0.1), roundi(car.speed_kmh),
		snappedf(car.forward_speed, 0.1), snappedf(lat_v, 0.1), snappedf(car.angular_velocity.y, 0.01), snappedf(head, 1.0),
		snappedf(car.input.steer, 0.01), snappedf(car.input.throttle, 0.01), snappedf(car.input.brake, 0.01), int(car.input.handbrake),
		int(car.input.nitro), car.grounded_wheels, snappedf(car.global_position.y, 0.01), snappedf(ai._lane_cmd, 0.1), int(car.is_drifting), tr[0], tr[1], tr[2], snappedf(track.get_curvature(s), 0.0001), roundi(track.get_target_speed(s) * 3.6),
		snappedf(track.get_road_span(s).x, 0.1), snappedf(track.get_road_span(s).y, 0.1), snappedf(float(ai.get("_yaw_gain") if ai.get("_yaw_gain") != null else 0.0), 0.01)])
	if ring.size() > 200:
		ring.pop_front()


## A one-frame speed drop of 25 km/h or more is a hit: log where, and what is within 5 m (rays on four sides, traffic cars).
func _impact_probe(impacts: Array, prev: Dictionary, car: ArcadeCar, ai: AIDriver, scene: RaceScene, tele: Dictionary) -> void:
	var before: float = float(prev.get(car, car.speed_kmh))
	prev[car] = car.speed_kmh
	var ring0: Array = tele.get(car, []) as Array
	var spun: bool = false  ## a spin: more than 35 deg off the line above 70 km/h (logged once per 4 s, the cause comes before any hit)
	if not ring0.is_empty() and absf(float((ring0[-1] as Array)[8])) > 35.0 and car.speed_kmh > 70.0 and Engine.get_physics_frames() - int(prev.get(str(car.get_instance_id()), -999)) > 240:
		spun = true
		prev[str(car.get_instance_id())] = Engine.get_physics_frames()
	if before - car.speed_kmh < 25.0 and not spun:
		return
	var b: Basis = car.global_transform.basis
	var space: PhysicsDirectSpaceState3D = car.get_world_3d().direct_space_state
	var o: Vector3 = car.global_position + Vector3.UP * 0.4
	var names: Array = []
	for d: Vector3 in [-b.z, b.z, -b.x, b.x]:
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o, o + d * 5.0)
		q.exclude = [car.get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		names.append(String((hit["collider"] as Node).name) + "@%.1f" % o.distance_to(hit["position"]) if hit.has("collider") else "")
	var near_traffic: float = INF
	var tinfo: Array = []
	var traffic: Node = scene._world.get_node_or_null("Traffic") if scene._world != null else null
	if traffic != null:
		for t: Node3D in traffic.get("cars"):
			if is_instance_valid(t) and t.visible:
				var dd: float = t.global_position.distance_to(car.global_position)
				if dd < near_traffic:
					near_traffic = dd
					var loc: Vector3 = car.global_transform.affine_inverse() * t.global_position
					tinfo = [t.name, int(t.get("dir")), snappedf(float(t.get("lat")), 0.1), snappedf(float(t.get("speed")), 0.1), snappedf(loc.x, 0.1), snappedf(-loc.z, 0.1)]
	var other_car: float = INF
	var oinfo: Array = []  ## nearest other race car: name, its position in this car's frame (x right, z ahead), its km/h, its heading vs ours (deg)
	for c: ArcadeCar in scene.cars:
		if c != car and is_instance_valid(c):
			var dd2: float = c.global_position.distance_to(car.global_position)
			if dd2 < other_car:
				other_car = dd2
				var loc2: Vector3 = car.global_transform.affine_inverse() * c.global_position
				var rel: Vector3 = c.global_transform.basis.inverse() * -car.global_transform.basis.z
				oinfo = [c.spec.display_name, snappedf(loc2.x, 0.1), snappedf(-loc2.z, 0.1), roundi(c.speed_kmh), roundi(rad_to_deg(atan2(rel.x, -rel.z)))]
	impacts.append([car.spec.display_name + (" SPIN" if spun else ""), snappedf(scene.race.race_time, 0.1), roundi(ai._last_s), roundi(before), roundi(car.speed_kmh),
		snappedf(ai._lat_me, 0.1), names, snappedf(near_traffic, 0.1), snappedf(other_car, 0.1), tinfo, oinfo, (tele[car] as Array).slice(-90) if tele.has(car) else []])


## --ai=name=value,name=value: sets those AIDriver exports on every car's driver (A/B tests of an AI tunable).
func _apply_ai_overrides(scene: RaceScene) -> void:
	var spec: String = _arg("--ai=", "")
	if spec == "":
		return
	for car: ArcadeCar in scene.cars:
		var ai: AIDriver = car.get_node_or_null(RaceScene.AI_NAME) as AIDriver
		if ai == null:
			continue
		for kv: String in spec.split(",", false):
			var parts: PackedStringArray = kv.split("=")
			if parts.size() == 2:
				ai.set(parts[0], float(parts[1]))


## The player's autopilot driver: PLAYER_AI defaults, then --pai=name=value,... (the rivals keep their own settings).
func _apply_player_ai(scene: RaceScene, failed_tries: int = 0) -> void:
	if scene.player_ai == null:
		return
	var vals: Dictionary = PLAYER_AI.duplicate()
	vals.merge(PLAYER_STYLES[failed_tries % PLAYER_STYLES.size()], true)  # a failed try is replayed with the next driving style: the same style repeats the same race
	for kv: String in _arg("--pai=", "").split(",", false):
		var parts: PackedStringArray = kv.split("=")
		if parts.size() == 2:
			vals[parts[0]] = float(parts[1])
	for k: String in vals:
		scene.player_ai.set(k, float(vals[k]))


## Every raceable event of every city (Istanbul and the city packs), once each; test_progression_gates uses it.
static func all_event_ids() -> Array[String]:
	var out: Array[String] = []
	for c: String in CityCatalog.ids():
		for id: String in CityCatalog.raceable_event_ids(c):
			if not out.has(id):
				out.append(id)
	return out


func _universe() -> Array[String]:
	var out: Array[String] = []
	for i: int in EventCatalog.count():
		if not out.has(EventCatalog.id_at(i)):  # (the catalog lists wharf_championship twice)
			out.append(EventCatalog.id_at(i))
	if _cities_on:
		for cid: String in CityCatalog.ids():
			if cid != CityCatalog.default_city() and CityCatalog.is_playable(cid):
				out.append_array(CityCatalog.raceable_event_ids(cid))
	return out


## The report group of an event: its Istanbul district (1-9, "d6" = Yildirim), a city pack ("city:barcelona"), else "other" (modes, pursuit, cups).
static func district_label(id: String) -> String:
	if CityCatalog.is_city_event(id):
		return "city:" + CityCatalog.city_of_event(id)
	var d: int = DistrictCatalog.of_event(id)
	return ("d%d" % d) if d > 0 else "other"


## {"total", "covered", "unreached": [ids never raced], "played_once": share}: an event is covered once it has one race row.
func coverage() -> Dictionary:
	var uni: Array[String] = _universe()
	var unreached: Array[String] = []
	for id: String in uni:
		if not _played(id):
			unreached.append(id)
	return {"total": uni.size(), "covered": uni.size() - unreached.size(), "unreached": unreached}


## Per event and per group: races, best finish, stuck recoveries, teleports (the 6 m metric), script errors, blocked and unreached.
func _report() -> Dictionary:
	var events: Dictionary = {}
	for id: String in _universe():
		events[id] = {"district": district_label(id), "races": 0, "finished": 0, "best_position": 0, "best_stars": 0, "stuck": 0, "teleports": 0,
			"errors": 0, "busted": 0, "not_finished": 0, "passed": false, "blocked": _blocked.has(id), "status": "unreached"}
	for r: Dictionary in _rows:
		var id: String = str(r.get("event", ""))
		if not events.has(id):
			events[id] = {"district": district_label(id), "races": 0, "finished": 0, "best_position": 0, "best_stars": 0, "stuck": 0, "teleports": 0,
				"errors": 0, "busted": 0, "not_finished": 0, "passed": false, "blocked": _blocked.has(id), "status": "unreached"}
		var e: Dictionary = events[id]
		e["races"] = int(e["races"]) + 1
		e["finished"] = int(e["finished"]) + (1 if bool(r.get("finished", false)) else 0)
		e["busted"] = int(e["busted"]) + (1 if bool(r.get("busted", false)) else 0)
		e["not_finished"] = int(e["not_finished"]) + (0 if bool(r.get("finished", false)) or bool(r.get("busted", false)) else 1)
		e["stuck"] = int(e["stuck"]) + int(r.get("stuck", 0))
		e["teleports"] = int(e["teleports"]) + int(r.get("teleports", 0))
		e["errors"] = int(e["errors"]) + int(r.get("script_errors", 0)) + (1 if r.has("error") else 0)
		var pos: int = int(r.get("position", 0))
		if pos > 0 and (int(e["best_position"]) == 0 or pos < int(e["best_position"])):
			e["best_position"] = pos
		e["best_stars"] = maxi(int(e["best_stars"]), int(r.get("stars", 0)))
	var groups: Dictionary = {}
	for id: String in events:
		var e: Dictionary = events[id]
		e["passed"] = passed(id)
		e["status"] = "blocked" if bool(e["blocked"]) else ("played" if int(e["races"]) > 0 else "unreached")
		var lab: String = str(e["district"])
		if not groups.has(lab):
			groups[lab] = {"events": 0, "covered": 0, "races": 0, "stuck": 0, "teleports": 0, "errors": 0, "blocked": [], "unreached": [], "stuck_events": [], "teleport_events": [], "error_events": []}
		var g: Dictionary = groups[lab]
		g["events"] = int(g["events"]) + 1
		g["covered"] = int(g["covered"]) + (1 if int(e["races"]) > 0 else 0)
		g["races"] = int(g["races"]) + int(e["races"])
		g["stuck"] = int(g["stuck"]) + int(e["stuck"])
		g["teleports"] = int(g["teleports"]) + int(e["teleports"])
		g["errors"] = int(g["errors"]) + int(e["errors"])
		if bool(e["blocked"]):
			(g["blocked"] as Array).append(id)
		if int(e["races"]) == 0:
			(g["unreached"] as Array).append(id)
		if int(e["stuck"]) > 0:
			(g["stuck_events"] as Array).append(id)
		if int(e["teleports"]) > 0:
			(g["teleport_events"] as Array).append(id)
		if int(e["errors"]) > 0:
			(g["error_events"] as Array).append(id)
	for lab: String in groups:
		if lab.begins_with("d"):
			var did: int = int(lab.trim_prefix("d"))
			(groups[lab] as Dictionary)["owned"] = GameState.owns_district(did)
	var cov: Dictionary = coverage()
	cov["cities"] = {}
	for cid: String in CityCatalog.ids():
		if cid != CityCatalog.default_city():
			cov["cities"][cid] = {"availability": CityCatalog.availability(cid), "played_via": ("dev_override" if CityCatalog.dev_override else ("debug_build" if CityCatalog.is_playable(cid) else "not playable")), "purchasable": CityCatalog.is_purchasable(cid),
				"owned_by_purchase": CityCatalog.owns(cid) and not CityCatalog.is_free(cid)}
	cov["max_races_reached"] = _max_races > 0 and _rows.size() >= _max_races
	return {"coverage": cov, "events": events, "districts": groups}


func _write(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("career_bot: cannot write %s (error %d)" % [path, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify({"skill": _skill, "rows": _rows, "blocked": _blocked, "tries": _tries, "defences": _defences, "errors": _err.count,
		"cash": GameState.get_cash(), "rep": GameState.get_rep(), "level": GameState.get_level(), "districts": GameState.owned_districts(),
		"stars": GameState.total_stars(), "cars_owned": (GameState.profile.get("owned_cars", []) as Array).size(), "report": _report(),
		"cities": {"barcelona": {"availability": CityCatalog.availability("barcelona"), "purchasable": CityCatalog.is_purchasable("barcelona"),
			"release_playable": CityCatalog.availability("barcelona") == CityCatalog.AVAILABLE and CityCatalog.owns("barcelona")}}}, " "))  # CI: the dev path never unlocks a release build
	f.close()


## The car for a drift event: a driver picks the agile one, not the fastest. Among the owned cars within DRIFT_CAR_SPEED_SHARE of the
## fastest top speed, the shortest wheelbase. Measured on drift_bogaz, six techniques each (evidence/playthrough/career_bot_s20_drift_*.json):
## Vampa 691 to 958 (4 of 6 at 800+), Vortice 736 to 1057 (3 of 6), Rombo 500 to 911 (2 of 6): a heuristic with a small edge.
func _drift_car() -> String:
	var top: float = 0.0
	for id: String in CarCatalog.available_ids():
		if GameState.has_car(id):
			top = maxf(top, _top(id))
	var best: String = GameState.get_selected_car()
	var best_wb: float = 1.0e9
	var best_pw: float = 1.0e9
	for id: String in CarCatalog.available_ids():
		if GameState.has_car(id) and _top(id) >= top * DRIFT_CAR_SPEED_SHARE:
			var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
			# Equal wheelbase: the gentler car (drive force per kg). Kestrel Vanta vs maxed Ardore Vampa, both 2.64 m, five drift events x six
			# techniques (2026-12-02): Vanta stuck in 5 of 30 sessions, Vampa in 17 of 30 (spins into the guard rail, recovered without a reset).
			var pw: float = spec.engine_force / spec.mass_kg if spec != null else 0.0
			if spec != null and (spec.wheelbase < best_wb - 0.001 or (absf(spec.wheelbase - best_wb) <= 0.001 and pw < best_pw)):
				best_wb = spec.wheelbase
				best_pw = pw
				best = id
	return best
