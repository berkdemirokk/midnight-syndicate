class_name NetProtocol
extends RefCounted
## Message shapes and the server-side checks on client input. Pure static functions, unit tested
## (game/tests/test_net_protocol.gd). Messages are Dictionaries with a "t" string key, sent with var_to_bytes.

const MSG_HELLO: String = "hello"
const MSG_WELCOME: String = "welcome"
const MSG_REJECT: String = "reject"
const MSG_LOBBY: String = "lobby"
const MSG_READY: String = "ready"
const MSG_START: String = "start"
const MSG_ON_GRID: String = "on_grid"
const MSG_COUNTDOWN: String = "countdown"
const MSG_STATE: String = "state"
const MSG_SNAP: String = "snap"
const MSG_PEER_LEFT: String = "peer_left"
const MSG_RESULTS: String = "results"
const MSG_RESULTS_ACK: String = "results_ack"
const MSG_HOST_CLOSED: String = "host_closed"
const MSG_BYE: String = "bye"
const MSG_PING: String = "ping"
const MSG_PONG: String = "pong"
const MSG_ORDER: String = "order"
const REJECT_CODE: String = "code"  ## reject key: wrong join code (the client shows its own TR/EN text)
const REJECT_RATE: String = "rate"  ## reject key: too many hello attempts from this address
const REJECT_VERSION: String = "version"  ## reject key: the two games speak different protocol versions
const REJECT_CAR: String = "car"
const REJECT_NAME: String = "name"


## Live order rows from the server, validated on the client: integer pid, place 1..MAX_PLAYERS, lap 0..laps and
## finite metres. Bad rows are skipped, never trusted. Each row: {pid, place, lap, dist}.
static func clean_order(raw: Variant, laps: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not raw is Array:
		return out
	for v: Variant in raw:
		if not v is Dictionary:
			continue
		var d: Dictionary = v
		var pid: Variant = d.get("pid")
		var place: Variant = d.get("place")
		var lap: Variant = d.get("lap")
		var dist: Variant = d.get("dist")
		if not (pid is int and place is int and lap is int and dist is float):
			continue
		if int(place) < 1 or int(place) > NetConfig.MAX_PLAYERS or int(lap) < 0 or int(lap) > laps:
			continue
		if not is_finite(float(dist)):
			continue
		out.append({"pid": int(pid), "place": int(place), "lap": int(lap), "dist": float(dist)})
	return out


## "" when the hello is accepted, else the reason sent back to the client.
static func check_hello(version: int, player_name: String) -> String:
	if version != NetConfig.PROTOCOL_VERSION:
		return "version mismatch: server %d, client %d" % [NetConfig.PROTOCOL_VERSION, version]
	var clean: String = player_name.strip_edges()
	if clean.is_empty() or clean.length() > NetConfig.MAX_NAME_LEN:
		return "name must be 1 to %d characters" % NetConfig.MAX_NAME_LEN
	for i: int in clean.length():
		var ch: int = clean.unicode_at(i)
		if ch < 32 or (ch >= 127 and ch <= 159) or (ch >= 0x2028 and ch <= 0x202E) or (ch >= 0x2066 and ch <= 0x2069):
			return "invalid character in name"
	return ""


## A server cannot send arbitrary scenes, local upgrades, mismatched cars or a partial starting grid.
static func valid_start(d: Dictionary, my_pid: int, my_car_id: String, my_name: String) -> bool:
	if not NetConfig.rules_usable(d.get("track"), d.get("laps")) or not d.get("stock") is bool or not d["stock"]:
		return false
	if not (d.get("grid") is Dictionary and d.get("cars") is Dictionary and d.get("names") is Dictionary):
		return false
	var grid: Dictionary = d["grid"]
	var names: Dictionary = d["names"]
	var cars: Dictionary = d["cars"]
	if grid.size() < NetConfig.MIN_START_READY or grid.size() > NetConfig.MAX_PLAYERS or not grid.has(my_pid):
		return false
	if names.size() != grid.size() or cars.size() != grid.size() or not cars.get(my_pid) is String or not names.get(my_pid) is String:
		return false
	if cars[my_pid] != my_car_id or names[my_pid] != my_name:
		return false
	var used: Dictionary = {}
	var drivers := NetLobby.new()
	for pid: Variant in grid:
		var slot: Variant = grid[pid]
		if not pid is int or pid <= 0 or not slot is int or slot < 0 or slot >= grid.size() or used.has(slot):
			return false
		if not names.get(pid) is String or not cars.get(pid) is String or drivers.join(pid, names[pid], cars[pid]) != "":
			return false
		used[slot] = true
	var returning: Variant = d.get("resume", false)
	return returning is bool and d.get("countdown") is float and d["countdown"] == (0.0 if returning else NetConfig.COUNTDOWN_S)


## Reliable results are one complete order, including dropouts. Never display a partial, duplicate or
## non-finite score sheet, or accept a display name other than the one negotiated at the start.
static func valid_results(rows: Variant, names: Dictionary) -> bool:
	if not rows is Array or names.is_empty() or rows.size() != names.size() or rows.size() > NetConfig.MAX_PLAYERS:
		return false
	var seen: Dictionary = {}
	var last_time := 0.0
	var has_dnf := false
	for row: Variant in rows:
		if not row is Dictionary or not row.get("pid") is int or not row.get("position") is int:
			return false
		var pid: int = row["pid"]
		if seen.has(pid) or not names.has(pid) or row["position"] != seen.size() + 1 or not row.get("name") is String or row["name"] != names[pid]:
			return false
		if not row.get("finished") is bool or not row.get("dnf") is bool or row["finished"] == row["dnf"]:
			return false
		if not row.get("time") is float or not is_finite(row["time"]):
			return false
		if row["finished"]:
			if has_dnf or row["time"] < last_time:
				return false
			last_time = row["time"]
		else:
			if row["time"] != -1.0:
				return false
			has_dnf = true
		seen[pid] = true
	return true


static func valid_resume(seat: Variant) -> bool:
	if not seat is Dictionary or validate_state({}, seat, 0.0) != "" or seat["seq"] < 0:
		return false
	for key: String in ["distance", "elapsed", "lap_start", "nitro"]:
		if not seat.get(key) is float or not is_finite(seat[key]):
			return false
	if not seat.get("gear") is int or seat["gear"] < 0 or seat["gear"] > 12 or seat["nitro"] < 0.0 or seat["nitro"] > 1.0:
		return false
	return seat["lap_start"] >= 0.0 and seat["lap_start"] <= seat["elapsed"]


## A new random join code from NetConfig.CODE_ALPHABET.
static func make_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var out: String = ""
	for i: int in NetConfig.CODE_LEN:
		out += NetConfig.CODE_ALPHABET.substr(rng.randi_range(0, NetConfig.CODE_ALPHABET.length() - 1), 1)
	return out


## Trimmed and upper-cased, so a typed code matches whatever case it was typed in.
static func normalize_code(raw: Variant) -> String:
	return str(raw).strip_edges().to_upper()


static func code_valid(code: String) -> bool:
	if code.length() != NetConfig.CODE_LEN:
		return false
	for i: int in code.length():
		if NetConfig.CODE_ALPHABET.find(code.substr(i, 1)) < 0:
			return false
	return true


## True when the given code (as typed by the client) is the host's code. Empty or malformed host codes match nothing.
static func code_matches(expected: String, given: Variant) -> bool:
	return given is String and code_valid(expected) and normalize_code(given) == expected


static func vec_finite(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)


static func xf_finite(xf: Transform3D) -> bool:
	return vec_finite(xf.origin) and vec_finite(xf.basis.x) and vec_finite(xf.basis.y) and vec_finite(xf.basis.z)


## Cosmetic and optional so older peers still drive. Ignore invalid pedal samples.
static func brake_input(value: Variant) -> float:
	return clampf(value, 0.0, 1.0) if value is float and is_finite(value) else 0.0


## Car state as sent by a client: sequence number, world transform, velocity (m/s), steer (-1..1).
static func make_state(seq: int, xf: Transform3D, vel: Vector3, steer: float) -> Dictionary:
	return {"seq": seq, "xf": xf, "vel": vel, "steer": steer}


## "" when the new state may follow prev (the last accepted state of this car, empty for the first one).
## dt is the server-side time since prev was accepted. Rejects malformed, non-finite, too fast,
## out-of-order and teleporting states. A flagged reset (R key, respawn) waives only the teleport limit.
static func validate_state(prev: Dictionary, st: Dictionary, dt: float, reset: bool = false) -> String:
	if not (st.get("seq") is int and st.get("xf") is Transform3D and st.get("vel") is Vector3 and st.get("steer") is float):
		return "malformed state"
	var xf: Transform3D = st["xf"]
	var vel: Vector3 = st["vel"]
	var steer: float = st["steer"]
	if not (xf_finite(xf) and vec_finite(vel) and is_finite(steer)):
		return "non-finite state"
	if absf(steer) > 1.01:
		return "steer out of range"
	var speed: float = vel.length()
	if speed > NetConfig.MAX_SPEED_MS:
		return "speed %.1f m/s over the limit" % speed
	if prev.is_empty():
		return ""
	var prev_seq: int = prev["seq"]
	if int(st["seq"]) <= prev_seq:
		return "sequence not increasing"
	var prev_speed: float = (prev["vel"] as Vector3).length()
	var prev_xf: Transform3D = prev["xf"]
	var allowed: float = maxf(speed, prev_speed) * maxf(dt, 0.05) * NetConfig.JUMP_FACTOR + NetConfig.JUMP_SLACK_M
	var jump: float = prev_xf.origin.distance_to(xf.origin)
	if not reset and jump > allowed:
		return "teleport %.1f m in %.3f s (limit %.1f m)" % [jump, dt, allowed]
	return ""
