class_name NetReconnect
extends RefCounted
## Grace seats for players who drop out of a running race (pure logic, unit tested in game/tests/test_net_reconnect.gd).
## A dropped car keeps its pid and last accepted state for RECONNECT_GRACE_S. The session checks the join code,
## original car, address and private seat token before claiming a seat. Names alone cannot take over another car.

const IDENTITY_FILE: String = "user://online_identity.bin"
const IDENTITY_SIZE: int = 32
static var _identity: PackedByteArray
static var _suffix: String = ""

var _seats: Dictionary = {}  ## pid -> {name: String, until: float} (sim clock seconds)


## A suggested public nickname suffix, independent of the private seat identity.
static func driver_suffix() -> String:
	if _suffix.is_empty():
		_suffix = NetProtocol.make_code().left(4)
	return _suffix


## Per-install random bytes stay in the local profile, separate from career saves. Only a room-scoped token
## travels in the private hello. A read-only profile can still reconnect until the process closes.
## ENet traffic is unencrypted: use trusted networks. This is not an account or proof of ownership.
static func seat_token(address: String, port: int, code: String, player_name: String, car_id: String) -> PackedByteArray:
	if _identity.size() != IDENTITY_SIZE:
		if FileAccess.file_exists(IDENTITY_FILE):
			var source := FileAccess.open(IDENTITY_FILE, FileAccess.READ)
			if source != null:
				_identity = source.get_buffer(IDENTITY_SIZE)
				source.close()
		if _identity.size() != IDENTITY_SIZE:
			_identity = Crypto.new().generate_random_bytes(IDENTITY_SIZE)
			var target := FileAccess.open(IDENTITY_FILE, FileAccess.WRITE)
			if target != null:
				target.store_buffer(_identity)
				target.close()
	var scope := var_to_bytes([address, port, code, player_name, car_id])
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _identity, scope)


## Keeps pid's seat for player_name until now_s + the grace period.
func reserve(pid: int, player_name: String, now_s: float) -> void:
	_seats[pid] = {"name": player_name, "until": now_s + NetConfig.RECONNECT_GRACE_S}


## The pid of the seat held for player_name at now_s, or -1. The seat is taken (removed) when it is claimed.
func claim(player_name: String, now_s: float) -> int:
	for pid: int in _seats:
		var seat: Dictionary = _seats[pid]
		if str(seat["name"]) == player_name and now_s <= float(seat["until"]):
			_seats.erase(pid)
			return pid
	return -1


## The pids whose grace ran out by now_s. They are removed from the table, so each is reported once.
func expire(now_s: float) -> Array[int]:
	var out: Array[int] = []
	for pid: int in _seats.keys():
		if now_s > float(_seats[pid]["until"]):
			out.append(pid)
			_seats.erase(pid)
	return out


## The pids that hold a seat now (the end of a race marks them disconnected before it clears the table).
func pids() -> Array[int]:
	var out: Array[int] = []
	for pid: int in _seats:
		out.append(pid)
	return out


func holds(pid: int) -> bool:
	return _seats.has(pid)


func count() -> int:
	return _seats.size()


func clear() -> void:
	_seats.clear()
