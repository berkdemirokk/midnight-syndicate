class_name NetSession
extends Node
## LAN session (experimental, see docs/design/ONLINE_LAN.md). Raw ENet transport (ENetConnection, so the server can
## bind 127.0.0.1), a server lobby with ready flags, a shared countdown, relay of validated car states, and server
## race results. One instance lives under the scene root as "NetSession" so it survives scene changes.
## Clients never decide progress, laps or finish order: the server does (NetRaceAuthority).

signal lobby_changed(players: Array)
signal ping_updated(ms: float)
signal welcomed(pid: int)
signal rejected(reason: String)
signal countdown_started
signal race_starting(info: Dictionary)  ## client: start message (countdown, laps, grid, names)
signal snapshot_received(pid: int, st: Dictionary)
signal peer_left(pid: int)
signal results_received(rows: Array)
signal connection_lost(reason: String)
signal server_results(rows: Array)  ## server: results it sent to the clients
signal order_received(rows: Array)  ## client: live order of the racers (NetProtocol.clean_order checks it)
signal internet_changed(state: String)  ## server: internet hosting moved to INTERNET_OPENING, _OPEN or _FAILED

const NODE_NAME: String = "NetSession"
const ROLE_NONE: int = 0
const ROLE_SERVER: int = 1
const ROLE_CLIENT: int = 2
const STATE_LOBBY: String = "lobby"
const STATE_LOADING: String = "loading"
const STATE_COUNTDOWN: String = "countdown"
const STATE_RACING: String = "racing"
const STATE_RESULTS: String = "results"
const HOST_CLOSED_MESSAGE: String = "the host closed the room"
const DELIVERY_TIMEOUT_MS: int = 12000  ## wall time, below ENet's 15 s minimum silent-peer timeout
const LOST_MESSAGE: String = "lost the connection to the server"  ## English on the wire; menus show net.lost
const UNREACHABLE_MESSAGE: String = "the host did not answer"  ## client: the connect never got through; menus show net.unreachable
const INTERNET_OPENING: String = "opening"  ## the router is being asked for the port
const INTERNET_OPEN: String = "open"  ## an invite exists (router port open, or made from a typed public address)
const INTERNET_FAILED: String = "failed"  ## the router did not open the port; internet_reason says why

var role: int = ROLE_NONE
var my_pid: int = -1
var my_name: String = ""
var my_car_id: String = NetConfig.DEFAULT_CAR
var last_invite: String = ""  ## RAM only, for a guest returning from a dropped race. Never log or persist it.
var lobby_track: String = NetConfig.TRACK_SCENE
var lobby_laps: int = 1
var _rules_rev: int = 1  ## a delayed READY cannot consent to different rules
var _client_roster: Array = []
var _seat_tokens: Dictionary = {}  ## server only: pid -> private per-room token
var _result_acks: Dictionary = {}  ## keep the listen server alive while reliable results are in transit
var _result_deadline_ms: int = 0
var _server_bind: String = ""
var _retiring: Dictionary = {}  ## exact ENet peer object -> delivery deadline, never a reusable player ID
var _draining_only: bool = false  ## owns only the transport after a room closes
var final_rows: Array = []  ## results may arrive between the scene change and NetRaceGlue attaching
var last_message: String = ""  ## read by the main menu after a reject or a lost connection
var race_info: Dictionary = {}  ## client: the last start message
var stats: Dictionary = {"accepted": 0, "rejected": 0, "relayed": 0, "rate_limited": 0, "snapshots_seen": 0, "orders_seen": 0}  ## logs and smoke tests

var hosted_server: NetSession = null
var _host: ENetConnection = null
var _server_link: ENetPacketPeer = null  ## client: the connection to the server
var _lobby: NetLobby = NetLobby.new()
var _pid_of: Dictionary = {}  ## server: peer key (String) -> pid
var _peer_of: Dictionary = {}  ## server: pid -> ENetPacketPeer
var _next_pid: int = 1
var _rate: Dictionary = {}  ## server: pid -> [window start s of the sim clock, states in window]
var _sim_t: float = 0.0  ## server: summed frame time, so the rate cap follows game time, not the wall clock
var _accepted_by_pid: Dictionary = {}  ## server: pid -> accepted states, printed at the end of the race
var _state: String = STATE_LOBBY
var _countdown_t: float = 0.0
var _waiting_grid: Array[int] = []
var _order_t: float = 0.0  ## server: time since the last order message
var _track_path: String = ""  ## server: the allow-listed track scene the race uses, "" for the development circuit
var _race: NetRaceAuthority = null
var _track: Track = null
var _laps: int = 1
var rtt_last_ms: float = -1.0  ## client: round trip to the server, measured with ping and pong
var rtt_min_ms: float = -1.0
var _rtt_sum_ms: float = 0.0
var _rtt_n: int = 0
var _ping_t: float = 0.0
var _pings: Dictionary = {}
var resume: Dictionary = {}  ## client: the car's last accepted server state when this join resumes a dropped seat, else {}
var last_reject_key: String = ""  ## client: NetProtocol.REJECT_* key of the last reject, "" for other reasons
var _rejected: bool = false  ## client: the server refused this connect; the disconnect that follows is not a lost link
var _join_code: String = ""  ## server: the join code every hello must carry (never sent to clients or logged)
var _hello_code: String = ""  ## client: the join code sent in the hello
var _hello_limit: NetHelloLimiter = NetHelloLimiter.new()  ## server: hello attempts per remote address
var _unjoined: Dictionary = {}  ## server: peer key -> [connect time on the sim clock, peer], until its hello is accepted
var _seats: NetReconnect = NetReconnect.new()  ## server: seats held for players who dropped out of a race
var _start_msg: Dictionary = {}  ## server: the start message of this race, sent again to a player who resumes
var internet_state: String = ""  ## server: "" (LAN or loopback only) or one of the INTERNET_* states
var internet_reason: String = ""  ## server: NetUpnp reason key while internet_state is INTERNET_FAILED
var invite: String = ""  ## server: the internet invite (address, port and join code). Shown to the host, never logged
var internet_bind: String = NetConfig.INTERNET_BIND  ## tests set 127.0.0.1 so no outside interface is opened
var _server_port: int = 0
var _upnp: NetUpnp = null
var _connect_t: float = -1.0  ## client: seconds since connect_to_server while the link is not up yet, else -1


## The session node under the scene root, created on first use.
static func get_or_create(tree: SceneTree) -> NetSession:
	var s: NetSession = tree.root.get_node_or_null(NODE_NAME) as NetSession
	if s == null:
		s = NetSession.new()
		s.name = NODE_NAME
		tree.root.add_child(s)
	return s


func _process(delta: float) -> void:
	if _host == null:
		return
	if not _retiring.is_empty():
		var now := Time.get_ticks_msec()
		for old_peer: ENetPacketPeer in _retiring.keys():
			if now >= _retiring[old_peer]:
				old_peer.reset()
				_retiring.erase(old_peer)
	var guard: int = 0
	while guard < 512 and _host != null:
		guard += 1
		var ev: Array = _host.service(0)
		var kind: int = int(ev[0])
		if kind == ENetConnection.EVENT_NONE:
			break
		var peer: ENetPacketPeer = ev[1] as ENetPacketPeer
		if peer != null and (_draining_only or _retiring.has(peer)):
			_service_retiring(kind, peer)
			continue
		if kind == ENetConnection.EVENT_CONNECT and peer != null:
			peer.set_timeout(32, NetConfig.PEER_TIMEOUT_MIN_MS, NetConfig.PEER_TIMEOUT_MAX_MS)  # 32: ENet's default limit
		if kind == ENetConnection.EVENT_CONNECT and peer != null and role == ROLE_SERVER:
			_unjoined[_peer_key(peer)] = [_sim_t, peer]
		if kind == ENetConnection.EVENT_CONNECT and peer != null and role == ROLE_CLIENT:
			# The timeout includes the welcome, not just transport connection.
			var token := NetReconnect.seat_token(peer.get_remote_address(), peer.get_remote_port(), _hello_code, my_name, my_car_id)
			_send(peer, {"t": NetProtocol.MSG_HELLO, "v": NetConfig.PROTOCOL_VERSION, "name": my_name,
					"code": _hello_code, "car_id": my_car_id, "seat": token})
		if kind == ENetConnection.EVENT_RECEIVE and peer != null:
			_on_packet(peer)
		elif kind == ENetConnection.EVENT_DISCONNECT and peer != null:
			_on_disconnect(peer)
		elif kind == ENetConnection.EVENT_ERROR:
			push_warning("net transport error")
	if _draining_only and _retiring.is_empty():
		_release_transport()
		queue_free()
	elif role == ROLE_SERVER:
		_tick_server(delta)
		if _upnp != null and internet_state == INTERNET_OPENING:
			var answer: Dictionary = _upnp.poll()
			if not answer.is_empty():
				apply_internet_result(answer)
	elif role == ROLE_CLIENT and _connect_t >= 0.0:
		_connect_t += delta
		if _connect_t > NetConfig.CONNECT_TIMEOUT_S:
			# ENet itself gives up only after 15 to 30 s and then looks like a dropped link: say what happened.
			close()
			last_message = UNREACHABLE_MESSAGE
			connection_lost.emit(last_message)
	elif role == ROLE_CLIENT and my_pid > 0:
		_ping_t += delta
		if _ping_t >= NetConfig.PING_EVERY_S:
			send_ping()


## Server for players on other networks: listens on every interface, asks the router (UPnP) for the UDP port on a
## thread and, when that works, builds the invite. "" on success (the router answer comes later: internet_changed),
## else the start_server reason. `upnp`: a fake router in tests, else Godot's UPNP.
func host_internet(port: int, laps: int, track_scene: String = NetConfig.TRACK_SCENE, join_code: String = "", upnp: Object = null) -> String:
	var err: String = start_server(internet_bind, port, laps, track_scene, join_code, true)
	if err != "":
		return err
	_upnp = NetUpnp.new()
	_upnp.start(port, upnp)
	_set_internet(INTERNET_OPENING, "")
	return ""


## Server: takes the router's answer (NetUpnp.open). Public so tests can feed an answer without a router.
func apply_internet_result(answer: Dictionary) -> void:
	if role != ROLE_SERVER or internet_state == "":
		return
	var ok: bool = bool(answer.get("ok", false))
	invite = NetInvite.encode(str(answer.get("address", "")), _server_port, _join_code) if ok else ""
	if invite != "":
		_set_internet(INTERNET_OPEN, "")
	else:
		_set_internet(INTERNET_FAILED, NetUpnp.NO_ADDRESS if ok else str(answer.get("reason", NetUpnp.NO_GATEWAY)))


## Server, manual path: the host forwarded the port by hand and typed the router's public IPv4 address.
## False when this server is not hosting for the internet or the address is not IPv4.
func make_invite(address: String) -> bool:
	if role != ROLE_SERVER or internet_state == "":
		return false
	var made: String = NetInvite.encode(address, _server_port, _join_code)
	if made == "":
		return false
	invite = made
	_set_internet(INTERNET_OPEN, "")
	return true


func _set_internet(state: String, reason: String) -> void:
	internet_state = state
	internet_reason = reason
	print("[net] internet hosting: %s%s" % [state, (" (" + reason + ")") if reason != "" else ""])
	internet_changed.emit(state)


## Server: binds bind_address:port (127.0.0.1 unless a LAN address is given) and builds the dev circuit.
## internet: the caller is host_internet; any bind address is then allowed (the host asked for it in the lobby).
func start_server(bind_address: String, port: int, laps: int, track_scene: String = NetConfig.TRACK_SCENE, join_code: String = "", internet: bool = false) -> String:
	if role != ROLE_NONE:
		return "already running"
	if not internet and not NetConfig.bind_allowed(bind_address):
		return "refused: %s is not loopback; start with --address=<LAN IP> to host on the LAN" % bind_address
	if not NetConfig.rules_usable(track_scene, laps):
		return "invalid track or lap count"
	if port < 1 or port > 65535:
		return "invalid port"
	# An empty code means a random one; a given code must be well formed (the menu shows the code it ends up with).
	var code: String = NetProtocol.normalize_code(join_code)
	if code == "":
		code = NetProtocol.make_code()
	elif not NetProtocol.code_valid(code):
		return "refused: the join code is %d characters from %s" % [NetConfig.CODE_LEN, NetConfig.CODE_ALPHABET]
	_server_bind = bind_address
	_take_pending_transport(bind_address, port)
	if _host == null:
		_host = ENetConnection.new()
		# A new room can fill its grid while the previous grid is still acknowledging results.
		var err: int = _host.create_host_bound(bind_address, port, 2 * NetConfig.MAX_PLAYERS + 4)
		if err != OK:
			_host = null
			return "could not open %s:%d (error %d)" % [bind_address, port, err]
	role = ROLE_SERVER
	_join_code = code
	_server_port = port
	my_pid = 0
	if not set_lobby_rules(track_scene, laps):
		close()
		return "could not load the selected track"
	print("[net] server listening on %s:%d, %d lap(s), protocol %d" % [bind_address, port, _laps, NetConfig.PROTOCOL_VERSION])
	print("[net] track: %s" % (_track_path if _track_path != "" else "dev circuit"))
	return ""


## The host is the only writer. Changing either rule revokes the previous ready votes.
func set_lobby_rules(track_scene: String, laps: int) -> bool:
	if role != ROLE_SERVER or _state != STATE_LOBBY or not NetConfig.rules_usable(track_scene, laps):
		return false
	if _track != null and _track_path == track_scene and _laps == laps:
		return true
	if _track == null or _track_path != track_scene:
		var next: Track = DevTrack.build() if track_scene.is_empty() else NetTrack.instance(track_scene)
		if next == null:
			return false
		if "grid_only" in next:
			next.set("grid_only", true)
			# District dressing scripts build their own geometry when they enter the tree.
			for child in next.get_children():
				if child.get_script() != null:
					child.free()
		add_child(next)
		if _track != null:
			_track.queue_free()
		_track = next
		_track_path = track_scene
	_laps = laps
	lobby_laps = laps
	lobby_track = track_scene
	_rules_rev += 1
	_lobby.reset_ready()
	_broadcast_lobby()
	return true


## Client: connects to address:port; the hello is sent at once and the server answers with welcome or reject.
func connect_to_server(address: String, port: int, player_name: String, join_code: String = "", car_id: String = NetConfig.DEFAULT_CAR) -> String:
	if role != ROLE_NONE:
		return "already connected"
	if port < 1 or port > 65535 or not address.is_valid_ip_address():
		return "invalid host address or port"
	if not NetConfig.car_usable(car_id):
		return "unknown car"
	_host = ENetConnection.new()
	if _host.create_host(1) != OK:
		_host = null
		return "could not create a client socket"
	_server_link = _host.connect_to_host(address, port, 1, 0)
	if _server_link == null:
		close()
		return UNREACHABLE_MESSAGE
	role = ROLE_CLIENT
	_connect_t = 0.0
	_rejected = false
	last_reject_key = ""
	last_message = ""
	my_name = player_name.strip_edges()
	my_car_id = car_id
	_rtt_n = 0
	_rtt_sum_ms = 0.0
	rtt_last_ms = -1.0
	rtt_min_ms = -1.0
	_hello_code = NetProtocol.normalize_code(join_code)
	last_invite = NetInvite.grouped(NetInvite.encode(address, port, _hello_code))
	# The hello goes out on EVENT_CONNECT: ENet drops sends made before the link is up.
	return ""


func send_ping() -> void:
	if role != ROLE_CLIENT or my_pid < 1:
		return
	_ping_t = 0.0
	var stamp := Time.get_ticks_usec()
	if _pings.size() >= 8:
		_pings.erase(_pings.keys()[0])
	_pings[stamp] = true
	_send(_server_link, {"t": NetProtocol.MSG_PING, "ts": stamp}, false)


func rtt_avg_ms() -> float:
	return _rtt_sum_ms / float(_rtt_n) if _rtt_n > 0 else -1.0


func send_on_grid() -> void:
	_send(_server_link, {"t": NetProtocol.MSG_ON_GRID})


func send_ready(on: bool) -> void:
	_send(_server_link, {"t": NetProtocol.MSG_READY, "on": on, "rev": _rules_rev})


## Client: one car state (see NetProtocol.make_state). Unreliable: a late state is worthless.
func send_state(seq: int, xf: Transform3D, vel: Vector3, steer: float, reset: bool = false, brake: float = 0.0, nitro: float = 0.0, gear: int = 1) -> void:
	_send(_server_link, {"t": NetProtocol.MSG_STATE, "seq": seq, "xf": xf, "vel": vel, "steer": steer,
			"reset": reset, "brake": brake, "nitro": nitro, "gear": gear}, false)


## Leave the gameplay session immediately. ENet still needs service() to retry a lost reliable datagram.
## Keep only the closing peers and their socket under the persistent client, never the race or roster.
func _finish_delivery(local_pid: int) -> void:
	var until := Time.get_ticks_msec() + DELIVERY_TIMEOUT_MS
	for pid: int in _peer_of:
		var peer: ENetPacketPeer = _peer_of[pid]
		if peer.get_state() != ENetPacketPeer.STATE_CONNECTED:
			continue
		if pid == local_pid or (_state == STATE_RESULTS and not _result_acks.has(pid)):
			peer.reset()
			continue
		if _state != STATE_RESULTS:
			_send(peer, {"t": NetProtocol.MSG_HOST_CLOSED})
		_retiring[peer] = _result_deadline_ms if _state == STATE_RESULTS else until
	if _retiring.is_empty() or not is_inside_tree():
		return
	_host.flush()
	for entry: Array in _unjoined.values():
		(entry[1] as ENetPacketPeer).reset()
	var tail := NetSession.new()
	tail._draining_only = true
	tail._server_bind = _server_bind
	tail._server_port = _server_port
	tail._host = _host
	tail._upnp = _upnp
	tail._retiring = _retiring
	_host = null
	_upnp = null
	_retiring = {}
	_transport_owner().add_child(tail)


func _transport_owner() -> Node:
	return get_parent() if get_parent() is NetSession else self


## Reuse only an identical endpoint. Prior peers are isolated by ENet object identity and retain their original
## deadline. A late ACK, state, or BYE can never touch the next room's player with the same numeric ID.
func _take_pending_transport(address: String, port: int) -> void:
	for child: Node in _transport_owner().get_children():
		var tail := child as NetSession
		if tail == null or not tail._draining_only or tail._host == null or tail._server_port != port:
			continue
		if tail._server_bind == address:
			_host = tail._host
			_retiring = tail._retiring
			tail._host = null
			tail._retiring = {}
		# Never inherit an internet wildcard bind when opening a private LAN room. Remove any old router
		# lease before the new host attempts to map the same port.
		tail._release_transport()
		tail.queue_free()
		return


func _service_retiring(kind: int, peer: ENetPacketPeer) -> void:
	if kind == ENetConnection.EVENT_CONNECT:
		peer.peer_disconnect_now()  # no room to join
	elif kind == ENetConnection.EVENT_DISCONNECT:
		_retiring.erase(peer)
	elif kind == ENetConnection.EVENT_RECEIVE:
		var raw := peer.get_packet()
		if raw.size() > NetConfig.MAX_PACKET_BYTES:
			return
		var message: Variant = bytes_to_var(raw)
		if message is Dictionary and message.get("t") in [NetProtocol.MSG_RESULTS_ACK, NetProtocol.MSG_BYE]:
			peer.reset()
			_retiring.erase(peer)


func _release_transport() -> void:
	if _host != null:
		_host.destroy()
		_host = null
	if _upnp != null:
		_upnp.close()
		_upnp = null


func _exit_tree() -> void:
	if _draining_only:
		_release_transport()


## Leaves cleanly: the server drops this player from the lobby or the race.
func close(local_pid: int = -1) -> void:
	if hosted_server != null:
		hosted_server.close(my_pid)
		hosted_server.queue_free()
		hosted_server = null
	if _host != null and role == ROLE_SERVER:
		_finish_delivery(local_pid)
	if _host != null:
		if role == ROLE_CLIENT and _server_link != null and _server_link.get_state() == ENetPacketPeer.STATE_CONNECTED:
			_send(_server_link, {"t": NetProtocol.MSG_BYE})
			_server_link.peer_disconnect_later()
		_host.flush()
	_release_transport()
	_server_link = null
	internet_state = ""
	internet_reason = ""
	invite = ""
	_connect_t = -1.0
	role = ROLE_NONE
	my_pid = -1
	race_info = {}
	final_rows = []
	_client_roster = []
	_seat_tokens.clear()
	_result_acks.clear()
	_result_deadline_ms = 0
	_retiring.clear()
	_rules_rev = 1
	_pings.clear()
	_ping_t = 0.0
	_rate.clear()
	_accepted_by_pid.clear()
	_sim_t = 0.0
	_lobby = NetLobby.new()
	_pid_of.clear()
	_peer_of.clear()
	_next_pid = 1
	_state = STATE_LOBBY
	_waiting_grid.clear()
	_race = null
	_track_path = ""
	_join_code = ""
	_hello_code = ""
	_hello_limit = NetHelloLimiter.new()
	_unjoined.clear()
	_seats.clear()
	_start_msg = {}
	resume = {}
	if _track != null:
		_track.queue_free()
		_track = null


## Server: the join code players must enter (shown to the host in the lobby overlay, sent to no one).
func join_code() -> String:
	return _join_code


func lobby_players() -> Array:
	return _client_roster.duplicate(true) if role == ROLE_CLIENT else _lobby.snapshot()


## True when a connection that opened at connected_at_s has gone past NetConfig.HELLO_DEADLINE_S without a hello.
static func hello_overdue(connected_at_s: float, now_s: float) -> bool:
	return now_s - connected_at_s > NetConfig.HELLO_DEADLINE_S


func _tick_server(delta: float) -> void:
	_sim_t += delta
	for key: String in _unjoined.keys():
		var entry: Array = _unjoined[key]
		if hello_overdue(float(entry[0]), _sim_t):
			_unjoined.erase(key)
			(entry[1] as ENetPacketPeer).peer_disconnect_later()
	for seat: int in _seats.expire(_sim_t):
		if _race != null:
			_race.mark_dnf(seat, "disconnected")
		_seat_tokens.erase(seat)
		print("[net] pid %d did not come back within the grace period: DNF" % seat)
	if _state == STATE_RESULTS:
		if _result_acks.is_empty() or Time.get_ticks_msec() >= _result_deadline_ms:
			_result_acks.clear()
			_state = STATE_LOBBY
			_lobby.reset_ready()
			_broadcast_lobby()
	elif _state == STATE_LOADING:
		_countdown_t -= delta
		if _countdown_t <= 0.0:
			for pid in _waiting_grid:
				_race.mark_dnf(pid, "load_timeout")
			_waiting_grid.clear()
		if _waiting_grid.is_empty():
			_state = STATE_COUNTDOWN
			_countdown_t = NetConfig.COUNTDOWN_S
			_broadcast({"t": NetProtocol.MSG_COUNTDOWN})
	elif _state == STATE_COUNTDOWN:
		_countdown_t -= delta
		if _countdown_t <= 0.0:
			_state = STATE_RACING
			print("[net] GO, server race clock starts")
	elif _state == STATE_RACING and _race != null:
		_race.tick(delta)
		_order_t += delta
		if _order_t >= 1.0 / NetConfig.ORDER_HZ:
			_order_t -= 1.0 / NetConfig.ORDER_HZ
			_broadcast({"t": NetProtocol.MSG_ORDER, "rows": _race.order_rows()}, false)
		if _race.all_over():
			_end_race()


func _on_packet(peer: ENetPacketPeer) -> void:
	var raw: PackedByteArray = peer.get_packet()
	if raw.size() > NetConfig.MAX_PACKET_BYTES:
		return
	var msg: Variant = bytes_to_var(raw)
	if typeof(msg) != TYPE_DICTIONARY:
		return
	var d: Dictionary = msg
	var t: String = str(d.get("t", ""))
	if role == ROLE_SERVER:
		_server_message(peer, t, d)
	else:
		_client_message(t, d)


func _server_message(peer: ENetPacketPeer, t: String, d: Dictionary) -> void:
	var key: String = _peer_key(peer)
	if t == NetProtocol.MSG_HELLO:
		_on_hello(peer, key, d)
		return
	if not _pid_of.has(key) or _peer_of.get(_pid_of[key]) != peer:
		return
	var pid: int = _pid_of[key]
	match t:
		NetProtocol.MSG_PING:
			if d.get("ts") is int:
				_send(peer, {"t": NetProtocol.MSG_PONG, "ts": d["ts"]}, false)
		NetProtocol.MSG_RESULTS_ACK:
			_result_acks.erase(pid)
		NetProtocol.MSG_READY:
			if _state != STATE_LOBBY or not d.get("on") is bool or not d.get("rev") is int or d["rev"] != _rules_rev:
				return
			if _lobby.players[pid]["ready"] == d["on"]:
				return
			_lobby.set_ready(pid, d["on"])
			print("[net] ready pid %d: %s" % [pid, str(d["on"])])
			_broadcast_lobby()
			if _lobby.can_start():
				_prepare_grid()
		NetProtocol.MSG_ON_GRID:
			if _state == STATE_LOADING:
				_waiting_grid.erase(pid)
		NetProtocol.MSG_STATE:
			_on_state(pid, d)
		NetProtocol.MSG_BYE:
			_on_disconnect(peer)  # release immediately even when the closing client cannot receive ENet's reply
			peer.peer_disconnect_later()


func _on_hello(peer: ENetPacketPeer, key: String, d: Dictionary) -> void:
	_unjoined.erase(key)
	if _pid_of.has(key):
		return
	var player_name: String = d["name"].strip_edges() if d.get("name") is String else ""
	var version: int = d["v"] if d.get("v") is int else -1
	var car_id: String = d["car_id"] if d.get("car_id") is String else ""
	var token: PackedByteArray = d["seat"] if d.get("seat") is PackedByteArray else PackedByteArray()
	var reason: String = ""
	var reason_key: String = ""
	# Every attempt counts, right or wrong, before anything else is checked: this is what stops code guessing.
	if not _hello_limit.allow(peer.get_remote_address(), Time.get_ticks_msec() / 1000.0):
		reason = "too many attempts, wait a few seconds"
		reason_key = NetProtocol.REJECT_RATE
	else:
		reason = NetProtocol.check_hello(version, player_name)
		if version != NetConfig.PROTOCOL_VERSION:
			reason_key = NetProtocol.REJECT_VERSION
		elif reason != "":
			reason_key = NetProtocol.REJECT_NAME
	if reason == "" and not NetProtocol.code_matches(_join_code, d.get("code", "")):
		reason = "wrong join code"
		reason_key = NetProtocol.REJECT_CODE
	if reason == "" and not NetConfig.car_usable(car_id):
		reason = "unknown car"
		reason_key = NetProtocol.REJECT_CAR
	if reason == "" and token.size() != NetReconnect.IDENTITY_SIZE:
		reason = "invalid seat token"
	if reason == "" and _state != STATE_LOBBY:
		var seat: int = _resume_seat(player_name, peer.get_remote_address(), car_id, token)
		if seat >= 0:
			_resume(peer, key, seat)
			return
	if reason == "" and _state != STATE_LOBBY:
		reason = "a race is running, try again after the results"
	if reason == "" and _lobby.name_taken(player_name):
		reason = "that name is already in the room"
		reason_key = NetProtocol.REJECT_NAME
	var pid: int = _next_pid
	if reason == "":
		reason = _lobby.join(pid, player_name, car_id)
	if reason != "":
		print("[net] reject hello: %s" % reason)
		_send(peer, {"t": NetProtocol.MSG_REJECT, "reason": reason, "key": reason_key})
		peer.peer_disconnect_later()
		return
	_next_pid += 1
	_pid_of[key] = pid
	_peer_of[pid] = peer
	_seat_tokens[pid] = token
	print("[net] join pid %d name %s" % [pid, player_name])
	_send(peer, _welcome(pid))
	_broadcast_lobby()


func _welcome(pid: int) -> Dictionary:
	return {"t": NetProtocol.MSG_WELCOME, "pid": pid, "v": NetConfig.PROTOCOL_VERSION,
			"track": _track_path, "laps": _laps, "rev": _rules_rev, "stock": true}


## Server: an active takeover also requires the old address. Never consume a reserved seat until the original
## driver, model and private room token match. Finished cars and expired reservations cannot re-enter.
func _resume_seat(player_name: String, address: String, car_id: String, token: PackedByteArray) -> int:
	if _race == null or _state != STATE_RACING:
		return -1
	for pid: int in _seat_tokens:
		if not _race.is_racing(pid) or _race.driver(pid).display_name != player_name:
			continue
		if _start_msg["cars"].get(pid) != car_id or _seat_tokens[pid] != token:
			return -1
		if _seats.holds(pid):
			return _seats.claim(player_name, _sim_t)
		if _peer_of.has(pid) and _pid_has_address(pid, address):
			return pid
	return -1


## Server: true when a live connection of pid comes from address.
func _pid_has_address(pid: int, address: String) -> bool:
	for key: String in _pid_of:
		if _pid_of[key] == pid and address_of_key(key) == address:
			return true
	return false


## The remote address part of a peer key ("address:port"; IPv6 addresses contain colons, so cut at the last one).
static func address_of_key(key: String) -> String:
	return key.substr(0, key.rfind(":"))


## Server: the player gets its seat back: same pid, the car's last accepted state (the client resumes from it and
## continues the sequence after it) and the race's start message again with no countdown.
func _resume(peer: ENetPacketPeer, key: String, pid: int) -> void:
	var old: ENetPacketPeer = _peer_of.get(pid) as ENetPacketPeer
	if old != null and old != peer:
		_forget_pid_keys(pid)
		old.peer_disconnect_later()
	_pid_of[key] = pid
	_peer_of[pid] = peer
	var driver: NetRaceAuthority.NetDriver = _race.driver(pid)
	if not _lobby.has(pid):
		_lobby.join(pid, driver.display_name, _start_msg["cars"][pid])
		_lobby.set_ready(pid, true)
	var st: Dictionary = driver.last_state
	var seat_state: Dictionary = NetProtocol.make_state(0, _track.get_grid_transform(driver.grid), Vector3.ZERO, 0.0) if st.is_empty() else st.duplicate()
	seat_state["distance"] = driver.distance
	seat_state["elapsed"] = _race.race_t
	seat_state["lap_start"] = driver.lap_start
	if st.is_empty():
		seat_state["nitro"] = 1.0
		seat_state["gear"] = 1
	print("[net] resume pid %d name %s, last seq %d" % [pid, driver.display_name, int(seat_state.get("seq", 0))])
	var welcome := _welcome(pid)
	welcome["resume"] = seat_state
	_send(peer, welcome)
	var again: Dictionary = _start_msg.duplicate()
	again["countdown"] = 0.0
	again["resume"] = true
	_send(peer, again)
	_broadcast_lobby()


func _on_state(pid: int, d: Dictionary) -> void:
	# Cars that finished or dropped out send no more useful states: dropped silently, not logged as rejects.
	if _state != STATE_RACING or _race == null or not _race.is_racing(pid):
		return
	if _over_rate(pid):
		stats["rate_limited"] = int(stats["rate_limited"]) + 1
		return
	# Raw client values: NetRaceAuthority.submit type-checks them before they are used.
	var st: Dictionary = {"seq": d.get("seq"), "xf": d.get("xf"), "vel": d.get("vel"), "steer": d.get("steer")}
	st["nitro"] = NetProtocol.brake_input(d.get("nitro"))
	st["gear"] = clampi(d["gear"], 0, 12) if d.get("gear") is int else 1
	var reset: bool = d.get("reset") is bool and d["reset"]
	var reason: String = _race.submit(pid, st, reset)
	if reason != "":
		stats["rejected"] = int(stats["rejected"]) + 1
		print("[net] reject state pid %d: %s" % [pid, reason])
		return
	stats["accepted"] = int(stats["accepted"]) + 1
	_accepted_by_pid[pid] = int(_accepted_by_pid.get(pid, 0)) + 1
	for other: int in _peer_of:
		if other == pid:
			continue
		_send(_peer_of[other], {"t": NetProtocol.MSG_SNAP, "pid": pid, "seq": st["seq"], "xf": st["xf"], "vel": st["vel"], "steer": st["steer"], "reset": reset, "brake": NetProtocol.brake_input(d.get("brake"))}, false)
		stats["relayed"] = int(stats["relayed"]) + 1


## Caps the states accepted per car per second (NetConfig.MAX_STATES_PER_S); the excess is dropped unread.
func _over_rate(pid: int) -> bool:
	var now: float = _sim_t
	var w: Array = _rate.get(pid, [now, 0])
	if now - float(w[0]) >= 1.0:
		w = [now, 0]
	w[1] = int(w[1]) + 1
	_rate[pid] = w
	return int(w[1]) > NetConfig.MAX_STATES_PER_S


func _prepare_grid() -> void:
	var racers: Array[int] = _lobby.racers()
	var grid: Dictionary = {}
	var names: Dictionary = {}
	var cars: Dictionary = {}
	for i: int in racers.size():
		grid[racers[i]] = i
		names[racers[i]] = _lobby.players[racers[i]]["name"]
		cars[racers[i]] = _lobby.players[racers[i]]["car_id"]
	_race = NetRaceAuthority.new()
	_race.setup(_track, _laps, names, grid)
	# A fast client must not drive while another device is still building the city.
	_state = STATE_LOADING
	_waiting_grid.assign(racers)
	_countdown_t = NetConfig.GRID_LOAD_TIMEOUT_S
	_order_t = 0.0
	print("[net] start: %d racers, grid %s" % [racers.size(), str(grid)])
	_start_msg = {"t": NetProtocol.MSG_START, "countdown": NetConfig.COUNTDOWN_S, "laps": _laps, "grid": grid,
			"names": names, "cars": cars, "stock": true, "track": _track_path, "rev": _rules_rev}
	_broadcast(_start_msg)


func _end_race() -> void:
	# A seat still held at the end is a car that dropped and never came back: DNF with its reason, not a time limit.
	for seat: int in _seats.pids():
		_race.mark_dnf(seat, "disconnected")
	var rows: Array[Dictionary] = _race.results()
	print("[net] results: %s" % str(rows))
	print("[net] accepted states per pid: %s, rate limited: %d" % [str(_accepted_by_pid), int(stats["rate_limited"])])
	_state = STATE_RESULTS
	_result_deadline_ms = Time.get_ticks_msec() + DELIVERY_TIMEOUT_MS
	for pid: int in _peer_of:
		_result_acks[pid] = true
	_broadcast({"t": NetProtocol.MSG_RESULTS, "rows": rows})
	_race = null
	_seats.clear()
	server_results.emit(rows)


func _on_disconnect(peer: ENetPacketPeer) -> void:
	if role != ROLE_SERVER:
		# A rejected client leaves the server's lobby by disconnect too: free the role so Join works again, and keep
		# the reject text instead of replacing it with the lost-connection message.
		var was_rejected: bool = _rejected
		close()
		if not was_rejected:
			last_message = LOST_MESSAGE
			connection_lost.emit(last_message)
		return
	_forget_unjoined(peer)
	var pid: int = _pid_for_peer(peer)
	if pid < 0:
		return
	_forget_pid_keys(pid)
	_peer_of.erase(pid)
	_result_acks.erase(pid)
	_waiting_grid.erase(pid)
	_rate.erase(pid)
	_lobby.leave(pid)
	if _race != null and _race.is_racing(pid):
		# Mid-race drop: the seat is held (see NetReconnect); the car is DNF only if no one takes it back in time.
		_seats.reserve(pid, _race.driver(pid).display_name, _sim_t)
		print("[net] pid %d dropped in the race, seat held for %.0f s" % [pid, NetConfig.RECONNECT_GRACE_S])
	else:
		_seat_tokens.erase(pid)
	print("[net] leave pid %d" % pid)
	_broadcast({"t": NetProtocol.MSG_PEER_LEFT, "pid": pid})
	peer_left.emit(pid)
	_broadcast_lobby()
	if _state == STATE_LOBBY and _lobby.can_start():
		_prepare_grid()


## Server: the pid whose connection is this peer object, or -1. Compares objects, never asks a dead peer for its address.
func _pid_for_peer(peer: ENetPacketPeer) -> int:
	for pid: int in _peer_of:
		if _peer_of[pid] == peer:
			return pid
	return -1


## Server: removes every peer key that maps to pid (the key of a connection that has gone or been replaced).
func _forget_pid_keys(pid: int) -> void:
	for key: String in _pid_of.keys():
		if _pid_of[key] == pid:
			_pid_of.erase(key)


func _forget_unjoined(peer: ENetPacketPeer) -> void:
	for key: String in _unjoined.keys():
		if (_unjoined[key] as Array)[1] == peer:
			_unjoined.erase(key)


func _client_message(t: String, d: Dictionary) -> void:
	match t:
		NetProtocol.MSG_WELCOME:
			if not d.get("pid") is int or d["pid"] <= 0 or not d.get("v") is int or d["v"] != NetConfig.PROTOCOL_VERSION or not _read_rules(d):
				_disconnect_client(LOST_MESSAGE)
				return
			if d.has("resume") and not NetProtocol.valid_resume(d["resume"]):
				_disconnect_client(LOST_MESSAGE)
				return
			my_pid = d["pid"]
			_connect_t = -1.0
			resume = d.get("resume", {}) as Dictionary
			send_ping()
			welcomed.emit(my_pid)
		NetProtocol.MSG_REJECT:
			last_message = str(d.get("reason", "rejected"))
			last_reject_key = str(d.get("key", ""))
			_rejected = true
			rejected.emit(last_message)
		NetProtocol.MSG_HOST_CLOSED:
			last_invite = ""
			_disconnect_client(HOST_CLOSED_MESSAGE)
		NetProtocol.MSG_LOBBY:
			if not _read_rules(d) or not _read_roster(d.get("players")):
				_disconnect_client(LOST_MESSAGE)
				return
			lobby_changed.emit(lobby_players())
		NetProtocol.MSG_START:
			if not NetProtocol.valid_start(d, my_pid, my_car_id, my_name) or not d.get("rev") is int or d["rev"] != _rules_rev \
					or d["track"] != lobby_track or d["laps"] != lobby_laps or d.get("resume", false) != (not resume.is_empty()):
				_disconnect_client(LOST_MESSAGE)
				return
			race_info = d
			final_rows = []
			race_starting.emit(d)
		NetProtocol.MSG_COUNTDOWN:
			if not race_info.is_empty():
				countdown_started.emit()
		NetProtocol.MSG_SNAP:
			if not d.get("pid") is int or not d.get("seq") is int:
				return
			stats["snapshots_seen"] = int(stats["snapshots_seen"]) + 1
			snapshot_received.emit(d["pid"], d)
		NetProtocol.MSG_PEER_LEFT:
			if d.get("pid") is int:
				peer_left.emit(d["pid"])
		NetProtocol.MSG_PONG:
			if not d.get("ts") is int or not _pings.erase(d["ts"]):
				return
			var rtt: float = (Time.get_ticks_usec() - int(d["ts"])) / 1000.0
			rtt_last_ms = rtt
			rtt_min_ms = rtt if rtt_min_ms < 0.0 else minf(rtt_min_ms, rtt)
			_rtt_sum_ms += rtt
			_rtt_n += 1
			ping_updated.emit(rtt)
		NetProtocol.MSG_RESULTS:
			if not NetProtocol.valid_results(d.get("rows"), race_info.get("names", {})):
				_disconnect_client(LOST_MESSAGE)
				return
			_send(_server_link, {"t": NetProtocol.MSG_RESULTS_ACK})
			if _host != null:
				_host.flush()
			if final_rows.is_empty():
				last_invite = ""
				final_rows = d["rows"]
				results_received.emit(final_rows)
		NetProtocol.MSG_ORDER:
			if not d.get("rows") is Array:
				return
			stats["orders_seen"] = int(stats["orders_seen"]) + 1
			order_received.emit(d.get("rows", []))


func _disconnect_client(reason: String) -> void:
	close()
	last_message = reason
	connection_lost.emit(reason)


func _read_rules(d: Dictionary) -> bool:
	if not NetConfig.rules_usable(d.get("track"), d.get("laps")) or not d.get("rev") is int or d["rev"] < _rules_rev:
		return false
	if not d.get("stock") is bool or not d["stock"]:
		return false
	_rules_rev = d["rev"]
	lobby_track = d["track"]
	lobby_laps = d["laps"]
	return true


func _read_roster(raw: Variant) -> bool:
	if not raw is Array or raw.size() > NetConfig.MAX_PLAYERS:
		return false
	var roster := NetLobby.new()
	for p: Variant in raw:
		if not p is Dictionary or not p.get("pid") is int or p["pid"] <= 0 or not p.get("ready") is bool:
			return false
		if not p.get("name") is String or not p.get("car_id") is String or roster.join(p["pid"], p["name"], p["car_id"]) != "":
			return false
		roster.set_ready(p["pid"], p["ready"])
	if not roster.has(my_pid) or roster.players[my_pid]["car_id"] != my_car_id or roster.players[my_pid]["name"] != my_name:
		return false
	_client_roster = roster.snapshot()
	return true


func _broadcast_lobby() -> void:
	var players: Array = _lobby.snapshot()
	lobby_changed.emit(players)  ## the host sees its own lobby too
	_broadcast({"t": NetProtocol.MSG_LOBBY, "players": players, "track": _track_path, "laps": _laps,
			"stock": true, "rev": _rules_rev})


func _broadcast(msg: Dictionary, reliable: bool = true) -> void:
	for pid: int in _peer_of:
		_send(_peer_of[pid], msg, reliable)


func _send(peer: ENetPacketPeer, msg: Dictionary, reliable: bool = true) -> void:
	if peer == null or peer.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return
	var flags: int = ENetPacketPeer.FLAG_RELIABLE if reliable else ENetPacketPeer.FLAG_UNSEQUENCED
	peer.send(NetConfig.SERVER_CHANNEL, var_to_bytes(msg), flags)


func _peer_key(peer: ENetPacketPeer) -> String:
	return "%s:%d" % [peer.get_remote_address(), peer.get_remote_port()]
