extends "res://tests/test_case.gd"
## Client reject and lost link (game/net/net_session.gd), and the server's hello deadline. The client handlers are
## driven directly, so no sockets are needed: the server's reject and the disconnect that follows it.


func test_rejected_connect_frees_the_client_role() -> void:
	var s := NetSession.new()
	var lost: Array = []
	s.connection_lost.connect(func(reason: String) -> void: lost.append(reason))
	check(s.connect_to_server("127.0.0.1", NetConfig.DEFAULT_PORT + 9, "Tester", "K7QF2M") == "", "first connect starts")
	s._client_message(NetProtocol.MSG_REJECT, {"reason": "wrong join code", "key": NetProtocol.REJECT_CODE})
	s._on_disconnect(null)
	check(s.role == NetSession.ROLE_NONE, "a rejected client leaves role NONE, got %d" % s.role)
	check(s.last_message == "wrong join code", "the reject text is kept, got '%s'" % s.last_message)
	check(s.last_reject_key == NetProtocol.REJECT_CODE, "the reject key is kept")
	check(lost.is_empty(), "a reject is not reported as a lost connection")
	check(s.connect_to_server("127.0.0.1", NetConfig.DEFAULT_PORT + 9, "Tester", "K7QF2M") == "", "a second connect is allowed after a reject")
	check(s.last_reject_key == "", "the reject key is cleared by the new connect")
	s.close()
	s.free()


func test_lost_link_is_still_reported() -> void:
	var s := NetSession.new()
	var lost: Array = []
	s.connection_lost.connect(func(reason: String) -> void: lost.append(reason))
	s.connect_to_server("127.0.0.1", NetConfig.DEFAULT_PORT + 9, "Tester", "K7QF2M")
	s._on_disconnect(null)
	check(lost.size() == 1, "a dropped link emits connection_lost once, got %d" % lost.size())
	check(s.last_message == NetSession.LOST_MESSAGE, "the lost message is set")
	check(s.role == NetSession.ROLE_NONE, "a dropped client leaves role NONE")
	s.free()


func test_link_lost_while_loading_releases_the_grid() -> void:
	var session := NetSession.get_or_create(tree)
	session.role = NetSession.ROLE_CLIENT
	session._on_disconnect(null)
	var scene := RaceScene.new()
	scene.config_used = RaceConfig.new()
	scene.config_used.net_hold_grid = true
	var world := Node3D.new()
	add(world)
	var glue := NetRaceGlue.attach(scene, world)
	check(glue._done and not glue._started, "a lost session cannot wait on a server countdown")
	check(session.last_message == NetSession.LOST_MESSAGE, "the menu keeps the cause of the disconnect")
	glue.free()  # Do not route the test runner to the main menu.
	scene.free()
	await cleanup([world, session])


func test_hello_deadline() -> void:
	check(not NetSession.hello_overdue(10.0, 10.0 + NetConfig.HELLO_DEADLINE_S), "a hello exactly at the deadline is in time")
	check(NetSession.hello_overdue(10.0, 10.0 + NetConfig.HELLO_DEADLINE_S + 0.1), "a hello past the deadline is overdue")
	check(not NetSession.hello_overdue(10.0, 11.0), "a fresh connection is not overdue")
	check(NetConfig.HELLO_DEADLINE_S == 5.0, "the hello deadline is 5 s")

func test_host_and_guest_join_loopback() -> void:
	var host := NetSession.new()
	add(host)
	var server := NetSession.new()
	host.add_child(server)
	host.hosted_server = server
	var guest := NetSession.new()
	add(guest)
	var err: String = server.start_server("127.0.0.1", 24983, 1, NetConfig.TRACK_SCENE, "K7QF2M")
	check(err == "", "server starts: " + err)
	if err == "":
		check(server._track.length > 100.0 and server._track.get_grid_transform(0).origin.is_finite(), "host has track progress and grid")
		check(server._track.find_children("*", "MeshInstance3D", true, false).is_empty(), "host builds no duplicate city")
		check(server._track.find_children("*", "CollisionObject3D", true, false).is_empty(), "no duplicate collisions")
		check(host.connect_to_server("127.0.0.1", 24983, "Host", server.join_code()) == "", "host connects")
		check(guest.connect_to_server("127.0.0.1", 24983, "Guest", server.join_code()) == "", "guest connects")
		for i: int in 150:
			OS.delay_msec(2)
			await frames(1)
			if host.my_pid > 0 and guest.my_pid > 0:
				break
		check(host.my_pid > 0 and guest.my_pid > 0, "host and guest both welcomed")
		host.send_ready(true)
		guest.send_ready(true)
		for i: int in 150:
			OS.delay_msec(2)
			await frames(1)
			if not host.race_info.is_empty() and not guest.race_info.is_empty():
				break
		check(not host.race_info.is_empty() and not guest.race_info.is_empty(), "both receive race start")
		host.send_on_grid()
		host.send_on_grid()
		await frames(8)
		server._tick_server(NetConfig.COUNTDOWN_S + 1.0)
		check(server._state == NetSession.STATE_LOADING, "one fast client cannot start the clock")
		guest.send_on_grid()
		for i: int in 120:
			OS.delay_msec(2)
			await frames(1)
			if server._state == NetSession.STATE_COUNTDOWN:
				break
		check(server._state == NetSession.STATE_COUNTDOWN, "countdown after both cars load")
		var glue := NetRaceGlue.new()
		glue._session = host
		add(glue)
		glue.queue_free()
		await frames(1)
	host.close()
	check(host.hosted_server == null and not is_instance_valid(server), "closing host frees server")
	guest.close()
	await cleanup([host, guest])
