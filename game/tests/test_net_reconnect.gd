extends "res://tests/test_case.gd"
## Reconnect grace seats, duplicate and out-of-order states, and the state timeout (game/net/net_reconnect.gd,
## net_protocol.gd). Pure logic, no sockets. The real drop and rejoin over ENet is run by tools/net_impair_run.py.


func test_reconnect_within_grace_takes_the_seat() -> void:
	var seats := NetReconnect.new()
	seats.reserve(3, "Bo", 100.0)
	check(seats.holds(3), "a dropped car keeps its seat")
	check(seats.claim("Bo", 100.0 + NetConfig.RECONNECT_GRACE_S - 0.5) == 3, "the same name inside the grace gets pid 3 back")
	check(not seats.holds(3), "a claimed seat is taken, not kept for a second claim")
	check(seats.claim("Bo", 101.0) == -1, "a second claim of the same seat finds nothing")


func test_reconnect_wrong_name_or_late_is_refused() -> void:
	var seats := NetReconnect.new()
	seats.reserve(4, "Ada", 50.0)
	check(seats.claim("Eve", 51.0) == -1, "another name cannot take Ada's seat")
	check(seats.claim("ada", 51.0) == -1, "names are matched exactly")
	check(seats.claim("Ada", 50.0 + NetConfig.RECONNECT_GRACE_S + 1.0) == -1, "a claim after the grace is refused")
	check(seats.holds(4), "a refused claim leaves the seat for the expiry to handle")


func test_grace_expiry_reports_each_seat_once() -> void:
	var seats := NetReconnect.new()
	seats.reserve(1, "A", 0.0)
	seats.reserve(2, "B", 5.0)
	check(seats.expire(NetConfig.RECONNECT_GRACE_S).is_empty(), "nothing expires exactly at the grace end")
	var gone: Array[int] = seats.expire(NetConfig.RECONNECT_GRACE_S + 1.0)
	check(gone == [1], "only the seat whose grace ran out is reported (got %s)" % str(gone))
	var late: Array[int] = seats.expire(NetConfig.RECONNECT_GRACE_S + 100.0)
	check(late == [2], "the next seat expires on its own clock")
	check(seats.expire(1000.0).is_empty(), "an expired seat is not reported again")
	check(seats.count() == 0, "no seats left")


func test_duplicate_and_reordered_states_refused() -> void:
	var xf := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
	var first: Dictionary = NetProtocol.make_state(5, xf, Vector3.ZERO, 0.0)
	var again: Dictionary = NetProtocol.make_state(5, xf, Vector3.ZERO, 0.0)
	var older: Dictionary = NetProtocol.make_state(4, xf, Vector3.ZERO, 0.0)
	var newer: Dictionary = NetProtocol.make_state(6, xf, Vector3.ZERO, 0.0)
	check(NetProtocol.validate_state({}, first, 0.0) == "", "the first state is accepted")
	check(NetProtocol.validate_state(first, again, 0.05).begins_with("sequence"), "a duplicate sequence is refused")
	check(NetProtocol.validate_state(first, older, 0.05).begins_with("sequence"), "an older (reordered) state is refused")
	check(NetProtocol.validate_state(first, newer, 0.05) == "", "a later state is accepted")


func test_long_gap_allowance_is_not_a_teleport() -> void:
	## A state that arrives after a long gap (lost packets) is not a teleport by itself: the allowance grows with dt.
	var xf0 := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0))
	var xf1 := Transform3D(Basis.IDENTITY, Vector3(40.0, 0, 0))
	var prev: Dictionary = NetProtocol.make_state(1, xf0, Vector3(40.0, 0, 0), 0.0)
	var st: Dictionary = NetProtocol.make_state(2, xf1, Vector3(40.0, 0, 0), 0.0)
	check(NetProtocol.validate_state(prev, st, 1.0) == "", "40 m in 1 s at 40 m/s is allowed after a 1 s gap")
	check(NetProtocol.validate_state(prev, st, 0.05).begins_with("teleport"), "40 m in 50 ms is refused")


func test_held_seats_are_listed_for_the_end_of_race() -> void:
	var seats := NetReconnect.new()
	seats.reserve(2, "Bo", 0.0)
	seats.reserve(3, "Cy", 0.0)
	var held: Array[int] = seats.pids()
	held.sort()
	check(held == [2, 3], "both held seats are listed (got %s)" % str(held))
	seats.claim("Bo", 1.0)
	var left: Array[int] = seats.pids()
	check(left == [3], "a claimed seat is no longer listed (got %s)" % str(left))


func test_live_takeover_needs_the_same_address() -> void:
	check(NetSession.address_of_key("192.168.1.5:9999") == "192.168.1.5", "IPv4 key splits into address and port")
	check(NetSession.address_of_key("::1:4242") == "::1", "IPv6 key is cut at the last colon")
	check(NetSession.address_of_key("10.0.0.2:5") != NetSession.address_of_key("10.0.0.9:5"), "another address does not match the seat")


func _until(predicate: Callable) -> bool:
	for i: int in 150:
		if predicate.call():
			return true
		OS.delay_msec(2)
		await frames(1)
	return false


func test_private_seat_tokens_are_room_scoped() -> void:
	var token := NetReconnect.seat_token(NetConfig.DEFAULT_BIND, 25285, "K7QF2M", "Ada", "arden_havoc")
	check(token.size() == NetReconnect.IDENTITY_SIZE, "the opaque token is the expected size")
	check(token == NetReconnect.seat_token(NetConfig.DEFAULT_BIND, 25285, "K7QF2M", "Ada", "arden_havoc"), "same seat after reconnect")
	check(token != NetReconnect.seat_token(NetConfig.DEFAULT_BIND, 25285, "K7QF2N", "Ada", "arden_havoc"), "different room")
	check(token != NetReconnect.seat_token(NetConfig.DEFAULT_BIND, 25285, "K7QF2M", "Ada", "noctra_sable"), "different car")
	check(token != NetReconnect.seat_token(NetConfig.DEFAULT_BIND, 25285, "K7QF2M", "Bo", "arden_havoc"), "different player")
	check(token != NetReconnect._identity, "the local identity is not sent over the network")


func test_three_real_peers_share_rules_ping_ready_and_host_departure() -> void:
	var server := NetSession.new()
	var host := NetSession.new()
	var a := NetSession.new()
	var b := NetSession.new()
	add(host)
	host.add_child(server)
	host.hosted_server = server
	add(a)
	add(b)
	var ip := NetConfig.DEFAULT_BIND
	var port := 25286
	var err := server.start_server(ip, port, 1)
	check(err == "", err)
	if err == "":
		var code := server.join_code()
		check(host.connect_to_server(ip, port, "Host", code, "noctra_sable") == "", "host joins")
		check(a.connect_to_server(ip, port, "Ada", code, "arden_havoc") == "", "first guest joins")
		check(b.connect_to_server(ip, port, "Bo", code, "noctra_azure") == "", "second guest joins")
		check(await _until(func() -> bool: return a.lobby_players().size() == 3 and b.rtt_last_ms >= 0 and host.rtt_last_ms >= 0), "roster and measured pongs arrive")
		var measured := b.rtt_last_ms
		b._client_message(NetProtocol.MSG_PONG, {"ts": Time.get_ticks_usec() + 100000})
		check(b.rtt_last_ms == measured and measured >= 0.0, "unsolicited pongs cannot supply a ping")
		metric("guest_measured_rtt_ms", measured)
		var path: String = NetConfig.TRACK_ALLOW[1]
		host.send_ready(true)
		check(await _until(func() -> bool: return server._lobby.ready_count() == 1), "first ready vote")
		check(not a.set_lobby_rules(path, 3), "only the server can set room rules")
		check(server.set_lobby_rules(path, 3), "host selects a new track and lap count")
		a.send_ready(true)  # this client has not seen the revised track yet
		check(await _until(func() -> bool: return a.lobby_track == path and b.lobby_laps == 3 and host.lobby_track == path), "every client sees both changes")
		await frames(4)
		check(server._lobby.ready_count() == 0, "previous votes and stale ready packets cannot start changed rules")
		host.send_ready(true)
		a.send_ready(true)
		check(await _until(func() -> bool: return server._lobby.ready_count() == 2), "two clients are ready again")
		check(server._state == NetSession.STATE_LOBBY, "a third connected player cannot be locked out")
		b.send_ready(true)
		check(await _until(func() -> bool: return not a.race_info.is_empty() and not b.race_info.is_empty() and not host.race_info.is_empty()), "all three receive the start")
		if not host.race_info.is_empty():
			var start := host.race_info
			check(start == a.race_info and start == b.race_info and start["laps"] == 3 and start["track"] == path, "one canonical start")
			check(start["cars"][a.my_pid] == "arden_havoc" and start["cars"][b.my_pid] == "noctra_azure", "server negotiated both actual models")
			check(not str(start).contains(code) and not start.has("seat") and not a.lobby_players()[0].has("seat"), "public snapshots contain no secrets")
			check(not server.set_lobby_rules(path, 2), "a race in progress cannot change rules")
		host.close()
		check(await _until(func() -> bool: return a.role == NetSession.ROLE_NONE and b.role == NetSession.ROLE_NONE), "explicit host shutdown releases both clients")
		check(a.last_message == NetSession.HOST_CLOSED_MESSAGE and b.last_message == NetSession.HOST_CLOSED_MESSAGE, "room closure is distinguished from packet loss")
		check(a.last_invite.is_empty() and b.last_invite.is_empty(), "an explicitly closed room cannot be offered again")
	host.close()
	a.close()
	b.close()
	await cleanup([host, a, b])


func test_returning_driver_restores_real_race_scene_and_server_results() -> void:
	var session := NetSession.get_or_create(tree)
	var host := NetSession.new()
	var server := NetSession.new()
	add(host)
	host.add_child(server)
	host.hosted_server = server
	var ip := NetConfig.DEFAULT_BIND
	var port := 25287
	var path: String = NetConfig.TRACK_ALLOW[1]
	var err := server.start_server(ip, port, 2, path)
	check(err.is_empty(), err)
	if err.is_empty():
		await _race_round_trip(server, host, session, port, path)
	session.close()
	host.close()
	await cleanup([session, host])


func _race_round_trip(server: NetSession, host: NetSession, session: NetSession, port: int, path: String) -> void:
	var ip := NetConfig.DEFAULT_BIND
	var code := server.join_code()
	check(host.connect_to_server(ip, port, "Host", code, "noctra_sable") == "", "host joins")
	check(session.connect_to_server(ip, port, "Bo", code, "arden_havoc") == "", "guest joins")
	if not await _until(func() -> bool: return host.my_pid > 0 and session.my_pid > 0):
		check(false, "initial connections")
		return
	var my_pid := session.my_pid
	var other_pid := host.my_pid
	host.send_ready(true)
	session.send_ready(true)
	if not await _until(func() -> bool: return not session.race_info.is_empty() and not host.race_info.is_empty()):
		check(false, "the server did not send the start")
		return
	session.send_on_grid()
	host.send_on_grid()
	check(await _until(func() -> bool: return server._state == NetSession.STATE_COUNTDOWN), "all on grid")
	server._tick_server(NetConfig.COUNTDOWN_S + 0.05)
	var authority := server._race
	var driver := authority.driver(my_pid)
	var xf := server._track.get_grid_transform(driver.grid)
	var velocity := -xf.basis.z * 6.0
	session.send_state(41, xf, velocity, 0.0, false, 0.0, 0.35, 2)
	check(await _until(func() -> bool: return driver.has_state), "original driver's accepted state")
	var impostor := NetReconnect.seat_token(ip, port, code, "Other", "arden_havoc")
	check(server._resume_seat("Bo", ip, "arden_havoc", impostor) == -1, "matching address and display name cannot displace an active driver")
	session.close()
	check(session.last_invite == NetInvite.grouped(NetInvite.encode(ip, port, code)), "a guest can rejoin using the in-memory invite")
	check(await _until(func() -> bool: return server._seats.holds(my_pid)), "the disconnected slot is reserved")
	check(server._resume_seat("Bo", ip, "arden_havoc", impostor) == -1 and server._seats.holds(my_pid), "an impostor cannot consume the reservation")
	check(session.connect_to_server(ip, port, "Bo", code, "arden_havoc") == "", "same driver reconnects")
	if not await _until(func() -> bool: return session.race_info.get("resume", false)):
		check(false, "reconnect did not restore the seat")
		return
	check(session.my_pid == my_pid and session.resume.get("seq") == 41, "same driver and sequence")
	check(session.resume["xf"].is_equal_approx(xf) and session.resume["vel"].is_equal_approx(velocity), "accepted pose and motion round-trip")
	check(is_equal_approx(session.resume["nitro"], 0.35) and session.resume["gear"] == 2, "no free refill or gear reset")
	var cfg := RaceConfig.new()
	cfg.net_hold_grid = true
	cfg.track_scene = path
	cfg.laps = session.lobby_laps
	cfg.opponent_count = 0
	cfg.traffic_enabled = false
	cfg.event_id = "online_lan"
	cfg.car_scene = CarCatalog.scene_path(session.my_car_id)
	cfg.car_spec_path = CarCatalog.spec_path(session.my_car_id)
	var profile := GameState.profile.duplicate(true)
	var scene := (load("res://race/race_scene.tscn") as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	add(scene)
	await frames(2)
	var glue := scene.find_child("NetRaceGlue", true, false) as NetRaceGlue
	check(glue != null and scene.race.state == RaceManager.State.RACING, "the real race resumes without a second countdown")
	if glue != null and glue._cars.has(other_pid):
		var other: ArcadeCar = glue._cars[other_pid]
		check(other.spec.resource_path == CarCatalog.spec_path("noctra_sable") and not other.get_meta("dev_car"), "the remote uses its real catalog model")
		check(other.collision_layer == 0 and other.collision_mask == 0, "a frozen visual is not a wall")
		check(scene.player.spec.display_name == (load(cfg.car_spec_path) as CarSpec).display_name, "Bo keeps the negotiated stock model")
		check(scene.player.global_position.distance_to(xf.origin) < 1.0 and not scene.player.is_frozen_for_grid(), "continuation at last accepted pose")
		check(scene.player.nitro_amount < 0.5, "new scene did not refill the bottle")
		check(await _until(func() -> bool: return driver.last_state.get("seq", 0) > 41), "the real client resumes sending increasing sequence numbers")
		glue._on_peer_left(other_pid)
		check(not other.visible and glue._absent.has(other_pid), "dropped visual disappears from the road")
		glue._on_roster(session.lobby_players())
		glue._on_snapshot(other_pid, NetProtocol.make_state(1, xf, velocity, 0.0))
		check(other.visible and not glue._absent.has(other_pid), "the rejoined visual returns at the new snapshot")
	else:
		check(false, "the opponent model was not created")
	# End both test drives without manufacturing a lap or a prize.
	scene.pause_menu.pause()
	authority.mark_dnf(my_pid, "test stop")
	authority.mark_dnf(other_pid, "test stop")
	check(await _until(func() -> bool: return scene.results_screen.visible), "the reliable results reach an open pause menu")
	check(scene._results_up and not scene.hud.visible and not scene.pause_menu.visible, "the race hands control to its results screen")
	check(scene.last_results.size() == 2 and scene.last_results[0].get("dnf", false), "both stopped cars remain DNF")
	check(session.last_invite.is_empty(), "a completed race cannot be offered for rejoin")
	check(GameState.profile == profile, "online results cannot alter the career profile")
	await cleanup([scene])


## One guest's loopback-only UDP path. Dropping both directions also removes the transport ACK, so success
## requires ENet to keep servicing and retransmitting after the host has left its result screen.
class PausedLink extends Node:
	var socket := PacketPeerUDP.new()
	var server_port: int
	var guest_port: int = 0
	var blocked_until_ms: int = 0
	var dropped: int = 0

	func listen(port: int) -> int:
		server_port = port
		return socket.bind(port + 1, NetConfig.DEFAULT_BIND)

	func _process(_delta: float) -> void:
		while socket.get_available_packet_count() > 0:
			var data := socket.get_packet()
			var source := socket.get_packet_port()
			if Time.get_ticks_msec() < blocked_until_ms:
				dropped += 1
				continue
			if source != server_port:
				guest_port = source
			socket.set_dest_address(NetConfig.DEFAULT_BIND, guest_port if source == server_port else server_port)
			socket.put_packet(data)


func test_result_survives_guest_stall_and_immediate_host_replacement() -> void:
	var host := NetSession.new()
	var server := NetSession.new()
	var guest := NetSession.new()
	var link := PausedLink.new()
	add(host)
	add(guest)
	add(link)
	host.add_child(server)
	host.hosted_server = server
	var ip := NetConfig.DEFAULT_BIND
	var port := 25306
	check(link.listen(port) == OK, "start the guest's loopback link")
	check(server.start_server(ip, port, 1, "", "K7QF2M") == "", "start the original room")
	check(host.connect_to_server(ip, port, "Host", server.join_code()) == "", "host joins")
	check(guest.connect_to_server(ip, port + 1, "Guest", server.join_code()) == "", "guest joins")
	check(await _until(func() -> bool: return host.my_pid > 0 and guest.my_pid > 0), "both clients welcomed")
	host.send_ready(true)
	guest.send_ready(true)
	check(await _until(func() -> bool: return not guest.race_info.is_empty() and not host.race_info.is_empty()), "the grid reaches both clients")
	host.send_on_grid()
	guest.send_on_grid()
	if not await _until(func() -> bool: return server._state == NetSession.STATE_COUNTDOWN):
		check(false, "the original countdown did not start")
	else:
		server._tick_server(NetConfig.COUNTDOWN_S + 0.1)
		var received: Array = []
		guest.results_received.connect(func(rows: Array) -> void: received.append(rows))
		var started := Time.get_ticks_msec()
		link.blocked_until_ms = started + 3250
		server._race.mark_dnf(host.my_pid, "test stop")
		server._race.mark_dnf(guest.my_pid, "test stop")
		check(await _until(func() -> bool: return not host.final_rows.is_empty()), "the local host receives the results")
		var expected := host.final_rows.duplicate(true)
		host.close()
		var replacement := NetSession.new()
		host.add_child(replacement)
		host.hosted_server = replacement
		var err := replacement.start_server(ip, port, 2, "", "M2QF7K")
		check(err.is_empty(), "same port reopens immediately: " + err)
		if err.is_empty():
			check(host.connect_to_server(ip, port, "New host", replacement.join_code()) == "", "new host connects")
		while Time.get_ticks_msec() - started < 9500 and received.is_empty():
			OS.delay_msec(10)
			await frames(1)
		var delay := Time.get_ticks_msec() - started
		check(link.dropped > 0 and delay >= 3250, "a real blocked UDP interval precedes delivery")
		check(received.size() == 1 and received[0] == expected, "guest receives exactly one complete result after more than three seconds")
		check(guest.last_message.is_empty(), "the host's exit cannot overwrite the result with a disconnect")
		metric("dropped_datagrams", link.dropped)
		metric("wait_ms", delay)
		if err.is_empty():
			check(await _until(func() -> bool: return replacement._retiring.is_empty()), "the guest ACK retires its old peer before it leaves")
			check(host.my_pid == 1 and host.final_rows.is_empty() and host.lobby_laps == 2, "the new player inherits no result")
			check(replacement.lobby_players().size() == 1 and not replacement._lobby.can_start(), "the old client cannot enter a new room")
			guest.close()
			check(guest.connect_to_server(ip, port + 1, "Next guest", replacement.join_code()) == "", "new guest joins voluntarily")
			check(await _until(func() -> bool: return guest.my_pid > 0 and guest.lobby_players().size() == 2), "new lobby is independent")
			check(guest.final_rows.is_empty() and received.size() == 1, "the replacement guest cannot inherit the previous result")
			link.blocked_until_ms = Time.get_ticks_msec() + 180
			var lost_before := link.dropped
			host.close()
			var until := Time.get_ticks_msec() + 3000
			while Time.get_ticks_msec() < until and guest.role != NetSession.ROLE_NONE:
				OS.delay_msec(8)
				await frames(1)
			check(link.dropped > lost_before and guest.last_message == NetSession.HOST_CLOSED_MESSAGE,
					"a lost initial host-close message is retransmitted")
			metric("close_dropped_datagrams", link.dropped - lost_before)
			check(await _until(func() -> bool: return host.get_child_count() == 0), "the guest BYE releases the closing socket")
	host.close()
	guest.close()
	link.socket.close()
	await cleanup([host, guest, link])
