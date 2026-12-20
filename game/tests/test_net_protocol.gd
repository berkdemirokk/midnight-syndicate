extends "res://tests/test_case.gd"
## Online LAN protocol and lobby rules (game/net/net_protocol.gd, net_lobby.gd, net_config.gd). Pure logic, no sockets.


func _st(seq: int, origin: Vector3, vel: Vector3 = Vector3(0.0, 0.0, -20.0), steer: float = 0.0) -> Dictionary:
	return NetProtocol.make_state(seq, Transform3D(Basis.IDENTITY, origin), vel, steer)


func test_version_mismatch_rejected() -> void:
	var reason: String = NetProtocol.check_hello(NetConfig.PROTOCOL_VERSION + 1, "Tester")
	check(reason.begins_with("version mismatch"), "a different protocol version is rejected, got '%s'" % reason)
	check(NetProtocol.check_hello(NetConfig.PROTOCOL_VERSION, "Tester") == "", "the matching version is accepted")
	check(NetProtocol.check_hello(NetConfig.PROTOCOL_VERSION, "   ") != "", "an empty name is rejected")
	check(NetProtocol.check_hello(NetConfig.PROTOCOL_VERSION, "x".repeat(NetConfig.MAX_NAME_LEN + 1)) != "", "a long name is rejected")


func test_invalid_states_rejected() -> void:
	var ok: Dictionary = _st(1, Vector3.ZERO)
	check(NetProtocol.validate_state({}, ok, 0.05) == "", "a plain first state is accepted")
	var nan_state: Dictionary = _st(1, Vector3(NAN, 0.0, 0.0))
	check(NetProtocol.validate_state({}, nan_state, 0.05) == "non-finite state", "NaN position is rejected")
	var inf_vel: Dictionary = _st(1, Vector3.ZERO, Vector3(INF, 0.0, 0.0))
	check(NetProtocol.validate_state({}, inf_vel, 0.05) == "non-finite state", "infinite velocity is rejected")
	var fast: Dictionary = _st(1, Vector3.ZERO, Vector3(0.0, 0.0, -130.0))
	check(NetProtocol.validate_state({}, fast, 0.05).begins_with("speed"), "speed above 120 m/s is rejected")
	var wrong_type: Dictionary = {"seq": "1", "xf": Transform3D.IDENTITY, "vel": Vector3.ZERO, "steer": 0.0}
	check(NetProtocol.validate_state({}, wrong_type, 0.05) == "malformed state", "a string sequence number is rejected")
	var bad_steer: Dictionary = _st(1, Vector3.ZERO, Vector3.ZERO, 3.0)
	check(NetProtocol.validate_state({}, bad_steer, 0.05) == "steer out of range", "steer beyond 1 is rejected")


func test_sequence_and_teleport_rules() -> void:
	var prev: Dictionary = _st(5, Vector3.ZERO)
	check(NetProtocol.validate_state(prev, _st(5, Vector3(0.5, 0.0, 0.0)), 0.05) == "sequence not increasing", "a repeated sequence number is rejected")
	check(NetProtocol.validate_state(prev, _st(4, Vector3(0.5, 0.0, 0.0)), 0.05) == "sequence not increasing", "an older sequence number is rejected")
	# 20 m/s over 0.05 s: 1 m step is fine, a 500 m jump is a teleport.
	check(NetProtocol.validate_state(prev, _st(6, Vector3(0.0, 0.0, -1.0)), 0.05) == "", "a normal step is accepted")
	var jump: String = NetProtocol.validate_state(prev, _st(6, Vector3(0.0, 0.0, -500.0)), 0.05)
	check(jump.begins_with("teleport"), "a 500 m jump in one state is rejected, got '%s'" % jump)


func test_reset_waives_only_the_teleport_limit() -> void:
	var prev: Dictionary = _st(5, Vector3.ZERO)
	check(NetProtocol.validate_state(prev, _st(6, Vector3(0.0, 0.0, -500.0)), 0.05, true) == "", "a flagged reset may move the car")
	check(NetProtocol.validate_state(prev, _st(5, Vector3(0.0, 0.0, -500.0)), 0.05, true) == "sequence not increasing", "a flagged reset keeps the sequence check")
	check(NetProtocol.validate_state(prev, _st(6, Vector3(NAN, 0.0, 0.0)), 0.05, true) == "non-finite state", "a flagged reset keeps the finite check")


func test_bind_is_loopback_unless_lan_is_given() -> void:
	check(NetConfig.bind_allowed("127.0.0.1"), "loopback is allowed")
	check(not NetConfig.bind_allowed("0.0.0.0"), "a wildcard bind is refused")
	check(not NetConfig.bind_allowed("192.168.1.20"), "a LAN address needs --address on the command line")
	check(not NetConfig.bind_allowed(""), "an empty address is refused")


func test_lobby_ready_and_capacity() -> void:
	var lobby := NetLobby.new()
	check(lobby.join(1, "A") == "", "first player joins")
	check(lobby.join(1, "A again") != "", "the same pid cannot join twice")
	lobby.join(2, "B")
	check(not lobby.can_start(), "no start with nobody ready")
	lobby.set_ready(1, true)
	check(not lobby.can_start(), "one ready player is not enough")
	lobby.set_ready(2, true)
	check(lobby.can_start(), "two ready players start the race")
	check(lobby.racers().size() == 2 and lobby.racers()[0] == 1, "racers keep join order")
	for i: int in range(3, NetConfig.MAX_PLAYERS + 1):
		lobby.join(i, "P%d" % i)
	check(lobby.join(99, "overflow") != "", "a full lobby refuses another player")
	lobby.reset_ready()
	check(lobby.ready_count() == 0, "reset clears the ready flags")
	lobby.leave(2)
	check(not lobby.has(2), "a player who leaves is removed")
	check(NetConfig.is_enabled(), "online is enabled by default")


func test_grid_cap_matches_track() -> void:
	check(NetConfig.MAX_PLAYERS <= 8, "the online lobby never exceeds the 8 grid slots")
	check(NetConfig.MIN_START_READY >= 2, "a race needs at least two players")
	check(NetConfig.DEFAULT_BIND == "127.0.0.1", "the server binds loopback by default")


func test_stock_grid_requires_unique_ready_drivers_and_local_catalog_ids() -> void:
	var lobby := NetLobby.new()
	check(lobby.join(1, "Ada", "noctra_sable").is_empty(), "the starter is raceable")
	check(lobby.join(2, " ADA ", "arden_havoc") != "", "display names cannot collide after case and space normalization")
	check(lobby.join(2, "Eve\nReady") != "", "a control character cannot add a fake row")
	check(lobby.join(2, "Bo", "res://vehicles/noctra_sable/noctra_sable.tscn") != "", "a real local path is not a car ID")
	check(lobby.join(2, "Bo", "../noctra_sable") != "", "a path traversal is not an ID")
	check(lobby.join(2, "Bo", "arden_havoc") == "", "a second model joins")
	check(lobby.join(3, "Cy", "noctra_azure") == "", "a third model joins")
	lobby.set_ready(1, true)
	lobby.set_ready(2, true)
	check(not lobby.can_start(), "two ready players cannot lock the third out")
	lobby.set_ready(3, true)
	check(lobby.can_start() and lobby.racers() == [1, 2, 3], "all three ready in grid order")
	check(lobby.snapshot()[1]["car_id"] == "arden_havoc", "the lobby keeps the actual model")
	check(NetConfig.DEFAULT_CAR == CarCatalog.STARTER, "standalone network tools use the current starter")
	for id: String in CarCatalog.available_ids():
		check(NetConfig.car_usable(id), "a live catalog model is raceable: " + id)


func test_start_and_result_contracts_refuse_partial_or_untrusted_payloads() -> void:
	var start := {"grid": {7: 0, 2: 1}, "cars": {7: "noctra_sable", 2: "arden_havoc"}, "names": {7: "Ada", 2: "Bo"},
			"track": NetConfig.TRACK_SCENE, "laps": 2, "stock": true, "countdown": NetConfig.COUNTDOWN_S}
	check(NetProtocol.valid_start(start, 7, "noctra_sable", "Ada"), "a complete grid is accepted")
	check(not NetProtocol.valid_start(start, 7, "arden_havoc", "Ada"), "a host cannot change the local model")
	var bad_values := [
		["track", "res://world/city_01/city_01.tscn"], ["track", ["path"]], ["laps", 0], ["laps", NetConfig.MAX_LAPS + 1],
		["grid", {7: 0, 2: 0}], ["grid", {"7": 0, 2: 1}], ["grid", {7: 0, 2: 9}], ["names", {7: "Ada"}],
		["cars", {7: "noctra_sable", 2: "res://vehicles/specs/arden_havoc.tres"}], ["cars", {7: 8, 2: "arden_havoc"}],
		["stock", false], ["stock", "true"], ["countdown", NAN], ["resume", true],
	]
	for pair: Array in bad_values:
		var changed := start.duplicate(true)
		changed[pair[0]] = pair[1]
		check(not NetProtocol.valid_start(changed, 7, "noctra_sable", "Ada"), "bad start field " + pair[0])
	var rows := [
		{"pid": 2, "name": "Bo", "finished": true, "dnf": false, "position": 1, "time": 42.5},
		{"pid": 7, "name": "Ada", "finished": false, "dnf": true, "position": 2, "time": -1.0},
	]
	check(NetProtocol.valid_results(rows, start.names), "a finisher and a DNF form a complete result")
	check(not NetProtocol.valid_results([rows[0]], start.names), "a missing player is not a result")
	for pair: Array in [["pid", 2], ["time", INF], ["time", 52.3], ["position", 1], ["dnf", false], ["name", "Eve"]]:
		var changed := rows.duplicate(true)
		changed[1][pair[0]] = pair[1]
		check(not NetProtocol.valid_results(changed, start.names), "bad result field " + pair[0])


func test_every_allowed_istanbul_track_builds_eight_distinct_server_grid_slots() -> void:
	var server := NetSession.new()
	add(server)
	var loopback := NetConfig.DEFAULT_BIND
	check(server.start_server(loopback, 25284, 1, "res://project.godot") != "" and server.role == NetSession.ROLE_NONE,
			"a non-track path cannot start a server")
	var err := server.start_server(loopback, 25284, 1)
	check(err == "", "start loopback room " + err)
	if err.is_empty():
		var lengths := {}
		for path: String in NetConfig.TRACK_ALLOW:
			check(path.begins_with("res://world/istanbul_") and server.set_lobby_rules(path, NetConfig.MAX_LAPS), "usable city route " + path)
			var track := server._track
			check(server.lobby_track == path and not lengths.has(path), "distinct route " + path)
			check(track.length > 100.0 and track.find_children("*", "CollisionObject3D", true, false).is_empty(),
					"server has a real line but no duplicate city collisions " + path)
			var origins: Array[Vector3] = []
			for i: int in NetConfig.MAX_PLAYERS:
				var xf := track.get_grid_transform(i)
				check(xf.is_finite() and not origins.has(xf.origin), "grid slot %d on %s" % [i, path])
				origins.append(xf.origin)
			lengths[path] = roundi(track.length)
			await frames(1)
		check(lengths.size() == 7, "all seven Istanbul circuits are available")
		metric("server_track_lengths_m", lengths)
	server.close()
	await cleanup([server])
