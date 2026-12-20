class_name NetLobby
extends RefCounted
## Players in the server lobby with names and ready flags. Pure logic, unit tested.
## Dictionary order is join order, which is also the order of the grid.

var players: Dictionary = {}  ## pid (int) -> {name, car_id, ready}


## "" on success, else the reason (already joined, lobby full).
func join(pid: int, player_name: String, car_id: String = NetConfig.DEFAULT_CAR) -> String:
	if players.has(pid):
		return "already in the lobby"
	if players.size() >= NetConfig.MAX_PLAYERS:
		return "lobby is full (%d players)" % NetConfig.MAX_PLAYERS
	if not NetConfig.car_usable(car_id):
		return "unknown car"
	var clean := player_name.strip_edges()
	if NetProtocol.check_hello(NetConfig.PROTOCOL_VERSION, clean) != "" or name_taken(clean):
		return "invalid or duplicate name"
	players[pid] = {"name": clean, "car_id": car_id, "ready": false}
	return ""


func name_taken(player_name: String) -> bool:
	for pid: int in players:
		if str(players[pid]["name"]).nocasecmp_to(player_name) == 0:
			return true
	return false


func leave(pid: int) -> void:
	players.erase(pid)


func has(pid: int) -> bool:
	return players.has(pid)


func set_ready(pid: int, on: bool) -> bool:
	if not players.has(pid):
		return false
	players[pid]["ready"] = on
	return true


func ready_count() -> int:
	var n: int = 0
	for pid: int in players:
		if bool(players[pid]["ready"]):
			n += 1
	return n


func can_start() -> bool:
	return players.size() >= NetConfig.MIN_START_READY and ready_count() == players.size()


## Ready players in join order: the racers, and their grid order (index 0 = first grid slot).
func racers() -> Array[int]:
	var out: Array[int] = []
	for pid: int in players:
		if bool(players[pid]["ready"]):
			out.append(pid)
	return out


func reset_ready() -> void:
	for pid: int in players:
		players[pid]["ready"] = false


## Only the public roster goes to the room. Join codes and reconnect data stay private.
func snapshot() -> Array:
	var out: Array = []
	for pid: int in players:
		out.append({"pid": pid, "name": players[pid]["name"], "car_id": players[pid]["car_id"], "ready": players[pid]["ready"]})
	return out
