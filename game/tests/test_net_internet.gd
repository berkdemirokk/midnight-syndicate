extends "res://tests/test_case.gd"
## Internet play without an account or a server (game/net/net_invite.gd, net_upnp.gd, NetSession.host_internet, the
## lobby overlay): the invite code, the router exchange against a fake router, the host's state machine, the lobby texts
## and a join by invite over a real loopback socket. No test here talks to a real router or opens an outside interface.

const CODE: String = "K7QF2M"
const PUBLIC: String = "203.0.113.7"  ## TEST-NET-3: public by range, routed nowhere
const PORT_A: int = 24631
const PORT_B: int = 24632
const PORT_C: int = 24633
const WAIT_FRAMES: int = 240


class FakeGateway extends RefCounted:
	var valid: bool = true

	func is_valid_gateway() -> bool:
		return valid


## Stands in for Godot's UPNP: the same five calls NetUpnp.open and close make.
class FakeRouter extends RefCounted:
	var found: bool = true
	var gateway_valid: bool = true
	var lease_ok: bool = true
	var permanent_ok: bool = true
	var address: String = PUBLIC
	var mapped: Array = []
	var deleted: Array = []

	func discover(_timeout: int, _ttl: int, _filter: String) -> int:
		return UPNP.UPNP_RESULT_SUCCESS if found else UPNP.UPNP_RESULT_NO_GATEWAY

	func get_gateway() -> Object:
		var g := FakeGateway.new()
		g.valid = gateway_valid
		return g

	func add_port_mapping(port: int, port_internal: int, _desc: String, proto: String, duration: int) -> int:
		if (duration > 0 and not lease_ok) or (duration == 0 and not permanent_ok):
			return UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED if duration > 0 else UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING
		mapped.append([port, port_internal, proto, duration])
		return UPNP.UPNP_RESULT_SUCCESS

	func query_external_address() -> String:
		return address

	func delete_port_mapping(port: int, proto: String) -> int:
		deleted.append([port, proto])
		return UPNP.UPNP_RESULT_SUCCESS


func _session() -> NetSession:
	var s := NetSession.new()
	s.internet_bind = NetConfig.DEFAULT_BIND  # loopback: the test opens no outside interface
	add(s)
	return s


func _wait_internet(s: NetSession) -> void:
	var guard: int = 0
	while s.internet_state == NetSession.INTERNET_OPENING and guard < WAIT_FRAMES:
		await frames(1)
		guard += 1


# --- invite code -------------------------------------------------------------

func test_invite_round_trip() -> void:
	for row: Array in [[PUBLIC, 24580, CODE], ["1.2.3.4", 1, "ABCDEF"], ["255.255.255.255", 65535, "999999"], ["127.0.0.1", 24590, "ZZZZZZ"]]:
		var invite: String = NetInvite.encode(str(row[0]), int(row[1]), str(row[2]))
		check(invite.length() == NetInvite.LENGTH, "invite of %s has %d characters, got '%s'" % [row[0], NetInvite.LENGTH, invite])
		for i: int in invite.length():
			check(NetConfig.CODE_ALPHABET.find(invite.substr(i, 1)) >= 0, "invite '%s' uses only the join code alphabet" % invite)
		var d: Dictionary = NetInvite.decode(invite)
		check(str(d["error"]) == "" and str(d["address"]) == str(row[0]) and int(d["port"]) == int(row[1]) and str(d["code"]) == str(row[2]),
				"invite of %s:%d decodes to the same host, got %s" % [row[0], row[1], str(d)])
	var typed: String = NetInvite.grouped(NetInvite.encode(PUBLIC, 24580, CODE))
	check(typed.length() == 20 and typed.count("-") == 2, "the lobby shows three groups of six, got '%s'" % typed)
	check(str(NetInvite.decode("  " + typed.to_lower().replace("-", " - ") + " ")["error"]) == "", "lower case, spaces and dashes are accepted")


func test_invite_refuses_bad_input() -> void:
	check(NetInvite.encode("example.com", 24580, CODE) == "", "a host name is not encoded")
	check(NetInvite.encode("::1", 24580, CODE) == "", "IPv6 is not encoded")
	check(NetInvite.encode(PUBLIC, 0, CODE) == "" and NetInvite.encode(PUBLIC, 65536, CODE) == "", "a port outside 1..65535 is not encoded")
	check(NetInvite.encode(PUBLIC, 24580, "ABC") == "" and NetInvite.encode(PUBLIC, 24580, "ABCDE0") == "", "a malformed join code is not encoded")
	for bad: String in ["", "ABC", "K7QF2M", "ABCDEF-ABCDEF-ABCDE", "ABCDEF-ABCDEF-ABCDEFG", "ABCDEF-ABCDE0-ABCDEF", "ABCDEF ABCDEF ABCDE!"]:
		check(str(NetInvite.decode(bad)["error"]) == NetInvite.ERR_FORMAT, "'%s' is a format error, got %s" % [bad, str(NetInvite.decode(bad))])
	check(str(NetInvite.decode(123456)["error"]) == NetInvite.ERR_FORMAT, "a non-text invite is a format error")
	for a: String in ["1.2.3", "1.2.3.4.5", "256.1.1.1", "1.2.3.-4", "1.2.3.+4", "a.b.c.d", "1..3.4", "1.2.3.4444"]:
		check(NetInvite.ipv4_bytes(a).is_empty(), "'%s' is not an IPv4 address" % a)


## Every single wrong character and every swap of two neighbours must be refused: that is what the two check
## characters are for (a friend types the invite from a voice call).
func test_invite_catches_every_typo() -> void:
	var invite: String = NetInvite.encode(PUBLIC, 24580, CODE)
	var missed: int = 0
	for i: int in invite.length():
		for j: int in NetConfig.CODE_ALPHABET.length():
			var ch: String = NetConfig.CODE_ALPHABET.substr(j, 1)
			if ch == invite.substr(i, 1):
				continue
			if str(NetInvite.decode(invite.left(i) + ch + invite.substr(i + 1))["error"]) == "":
				missed += 1
	check(missed == 0, "%d single wrong characters were accepted" % missed)
	var swaps_missed: int = 0
	for i: int in invite.length() - 1:
		if invite.substr(i, 1) == invite.substr(i + 1, 1):
			continue
		if str(NetInvite.decode(invite.left(i) + invite.substr(i + 1, 1) + invite.substr(i, 1) + invite.substr(i + 2))["error"]) == "":
			swaps_missed += 1
	check(swaps_missed == 0, "%d swapped neighbours were accepted" % swaps_missed)
	var wrong: String = invite.left(3) + ("A" if invite.substr(3, 1) != "A" else "B") + invite.substr(4)
	check(str(NetInvite.decode(wrong)["error"]) == NetInvite.ERR_CHECKSUM, "a mistyped invite is reported as mistyped, got %s" % str(NetInvite.decode(wrong)))


func test_public_address_ranges() -> void:
	for a: String in ["8.8.8.8", PUBLIC, "100.63.255.255", "100.128.0.1", "172.15.0.1", "172.32.0.1", "192.167.1.1", "223.255.255.254"]:
		check(NetInvite.is_public_ipv4(a), "%s is a public address" % a)
	for a: String in ["10.0.0.1", "192.168.1.1", "172.16.0.1", "172.31.255.255", "100.64.0.1", "100.127.255.255", "127.0.0.1", "169.254.1.1", "0.1.2.3", "224.0.0.1", "255.255.255.255", "not an address"]:
		check(not NetInvite.is_public_ipv4(a), "%s is not reachable from the internet" % a)


# --- router exchange (fake router) -------------------------------------------

func test_router_opens_the_port() -> void:
	var r := FakeRouter.new()
	var out: Dictionary = NetUpnp.open(r, PORT_A)
	check(bool(out["ok"]) and str(out["reason"]) == "" and str(out["address"]) == PUBLIC, "a working router gives its address, got %s" % str(out))
	check(r.mapped == [[PORT_A, PORT_A, "UDP", NetUpnp.LEASE_S]], "the game's UDP port is mapped to the same port with a lease, got %s" % str(r.mapped))
	check(r.deleted.is_empty(), "a mapping in use is not removed")
	var permanent := FakeRouter.new()
	permanent.lease_ok = false
	out = NetUpnp.open(permanent, PORT_A)
	check(bool(out["ok"]) and permanent.mapped == [[PORT_A, PORT_A, "UDP", 0]], "a router that refuses a lease gets a permanent mapping, got %s" % str(permanent.mapped))


func test_router_failures_are_named() -> void:
	var none := FakeRouter.new()
	none.found = false
	check(NetUpnp.open(none, PORT_A) == {"ok": false, "reason": NetUpnp.NO_GATEWAY, "address": ""}, "no router answer is no_gateway")
	var invalid := FakeRouter.new()
	invalid.gateway_valid = false
	check(str(NetUpnp.open(invalid, PORT_A)["reason"]) == NetUpnp.NO_GATEWAY, "an invalid gateway is no_gateway")
	check(none.mapped.is_empty() and invalid.mapped.is_empty(), "nothing is mapped without a gateway")
	var refused := FakeRouter.new()
	refused.lease_ok = false
	refused.permanent_ok = false
	check(str(NetUpnp.open(refused, PORT_A)["reason"]) == NetUpnp.MAP_REFUSED, "a refused mapping is map_refused")
	var silent := FakeRouter.new()
	silent.address = ""
	check(str(NetUpnp.open(silent, PORT_A)["reason"]) == NetUpnp.NO_ADDRESS, "no external address is no_address")
	check(silent.deleted == [[PORT_A, "UDP"]], "a mapping that cannot be used is removed again, got %s" % str(silent.deleted))
	for inner: String in ["192.168.1.5", "10.20.30.40", "100.70.1.2"]:
		var nat := FakeRouter.new()
		nat.address = inner
		check(str(NetUpnp.open(nat, PORT_A)["reason"]) == NetUpnp.DOUBLE_NAT, "a router whose own address is %s is behind another NAT" % inner)
		check(nat.deleted == [[PORT_A, "UDP"]], "the useless mapping behind a second NAT is removed")


# --- host state machine ------------------------------------------------------

func test_host_internet_opens_and_closes() -> void:
	var s: NetSession = _session()
	var r := FakeRouter.new()
	var states: Array = []
	s.internet_changed.connect(func(state: String) -> void: states.append(state))
	check(s.host_internet(PORT_A, 1, "", CODE, r) == "", "internet hosting starts")
	check(s.role == NetSession.ROLE_SERVER and s.internet_state == NetSession.INTERNET_OPENING and s.invite == "", "the server is up and waits for the router")
	await _wait_internet(s)
	check(states == [NetSession.INTERNET_OPENING, NetSession.INTERNET_OPEN], "states go opening then open, got %s" % str(states))
	var d: Dictionary = NetInvite.decode(s.invite)
	check(str(d["error"]) == "" and str(d["address"]) == PUBLIC and int(d["port"]) == PORT_A and str(d["code"]) == CODE,
			"the invite names the router's address, the port and the join code, got %s" % str(d))
	check(s.host_internet(PORT_B, 1, "", CODE, r) != "", "a second host on a running server is refused")
	s.close()
	check(r.deleted == [[PORT_A, "UDP"]], "closing the server removes the router mapping, got %s" % str(r.deleted))
	check(s.role == NetSession.ROLE_NONE and s.internet_state == "" and s.invite == "", "closing clears the internet state and the invite")
	await cleanup([s])


func test_host_internet_failure_and_manual_invite() -> void:
	var s: NetSession = _session()
	var r := FakeRouter.new()
	r.found = false
	check(s.host_internet(PORT_B, 1, "", CODE, r) == "", "internet hosting starts")
	await _wait_internet(s)
	check(s.internet_state == NetSession.INTERNET_FAILED and s.internet_reason == NetUpnp.NO_GATEWAY and s.invite == "",
			"no router: failed with the reason and no invite, got %s / %s" % [s.internet_state, s.internet_reason])
	check(s.role == NetSession.ROLE_SERVER, "the server keeps running for the local network")
	check(not s.make_invite("my router") and not s.make_invite("") and s.internet_state == NetSession.INTERNET_FAILED, "a typed text that is not IPv4 makes no invite")
	check(s.make_invite(" 198.51.100.20 "), "a typed public address makes the invite")
	var d: Dictionary = NetInvite.decode(s.invite)
	check(s.internet_state == NetSession.INTERNET_OPEN and str(d["address"]) == "198.51.100.20" and int(d["port"]) == PORT_B and str(d["code"]) == CODE,
			"the manual invite names the typed address, got %s" % str(d))
	s.close()
	check(r.deleted.is_empty(), "nothing was mapped, so nothing is removed")
	await cleanup([s])


func test_lan_host_is_unchanged() -> void:
	var s: NetSession = _session()
	check(s.start_server("0.0.0.0", PORT_C, 1, "", CODE) != "" and s.role == NetSession.ROLE_NONE, "a plain host on 0.0.0.0 is still refused")
	check(s.start_server(NetConfig.DEFAULT_BIND, PORT_C, 1, "", CODE) == "", "a loopback host starts as before")
	check(s.internet_state == "" and s.invite == "", "a LAN host has no internet state")
	check(not s.make_invite(PUBLIC) and s.invite == "", "a LAN host makes no invite: it does not listen for the internet")
	s.apply_internet_result({"ok": true, "reason": "", "address": PUBLIC})
	check(s.internet_state == "" and s.invite == "", "a stray router answer changes nothing on a LAN host")
	s.close()
	await cleanup([s])


# --- joining -----------------------------------------------------------------

## Host and joiner as two sessions over a real loopback socket; the joiner knows nothing but the invite.
func test_join_by_invite_over_loopback() -> void:
	var host: NetSession = _session()
	var r := FakeRouter.new()
	r.found = false
	check(host.host_internet(PORT_C, 1, "", "", r) == "", "the host starts with a random join code")
	await _wait_internet(host)
	check(host.make_invite(NetConfig.DEFAULT_BIND), "the host makes an invite for 127.0.0.1")
	var d: Dictionary = NetInvite.decode(NetInvite.grouped(host.invite).to_lower())
	check(str(d["error"]) == "", "the invite decodes")
	var joiner: NetSession = _session()
	var pids: Array = []
	joiner.welcomed.connect(func(pid: int) -> void: pids.append(pid))
	check(joiner.connect_to_server(str(d["address"]), int(d["port"]), "Ada", str(d["code"])) == "", "the joiner connects with what the invite holds")
	var guard: int = 0
	while pids.is_empty() and guard < WAIT_FRAMES:
		await frames(1)
		guard += 1
	check(pids.size() == 1 and int(pids[0]) >= 1, "the host welcomes the joiner, got %s" % str(pids))
	var names: Array = []
	for p: Variant in host.lobby_players():
		names.append(str((p as Dictionary)["name"]))
	check(names == ["Ada"], "the joiner is in the host's lobby, got %s" % str(names))
	joiner.close()
	host.close()
	await cleanup([joiner, host])


func test_unreachable_host_is_named() -> void:
	var s: NetSession = _session()
	var lost: Array = []
	s.connection_lost.connect(func(reason: String) -> void: lost.append(reason))
	check(s.connect_to_server(NetConfig.DEFAULT_BIND, PORT_A, "Ada", CODE) == "", "the connect starts (nothing listens there)")
	s._process(NetConfig.CONNECT_TIMEOUT_S * 0.5)
	check(lost.is_empty() and s.role == NetSession.ROLE_CLIENT, "half the timeout: still trying")
	s._process(NetConfig.CONNECT_TIMEOUT_S * 0.5 + 0.1)
	check(lost == [NetSession.UNREACHABLE_MESSAGE] and s.last_message == NetSession.UNREACHABLE_MESSAGE, "past the timeout the host is reported as not answering, got %s" % str(lost))
	check(s.role == NetSession.ROLE_NONE, "the client is free to try again")
	await cleanup([s])


# --- lobby overlay -----------------------------------------------------------

func _lobby() -> NetLobbyMenu:
	var session: NetSession = NetSession.get_or_create(tree)
	session.internet_bind = NetConfig.DEFAULT_BIND
	var menu := NetLobbyMenu.new()
	add(menu)
	return menu


func _free_lobby(menu: NetLobbyMenu) -> void:
	var session: NetSession = menu._session
	session.close()
	session.internet_bind = NetConfig.INTERNET_BIND
	await cleanup([menu, session])


func test_refused_grid_reopens_lobby_controls() -> void:
	var menu: NetLobbyMenu = _lobby()
	for info: Dictionary in [{"resume": true}, {"track": "missing_test_track"}]:
		menu._session.role = NetSession.ROLE_CLIENT
		menu._session.my_pid = 1
		menu._refresh_buttons()
		menu._session._client_message(NetProtocol.MSG_START, info)
		await frames(2)
		check(menu._session.role == NetSession.ROLE_NONE, "refused start frees the session")
		check(menu._address.editable and not menu._ready_btn.visible, "refused start restores join controls")
	await _free_lobby(menu)


func test_lobby_rejects_invalid_endpoints_before_opening_sockets() -> void:
	var menu: NetLobbyMenu = _lobby()
	menu._port.text = "65536"
	menu._on_host()
	check(menu._session.hosted_server == null and menu._status.text == I18n.t("net.invalid_port"), "invalid host port")
	menu._port.text = "24580"
	menu._address.text = "not an address"
	menu._on_join()
	check(menu._session.role == NetSession.ROLE_NONE and menu._status.text == I18n.t("net.address_bad"), "invalid join address")
	await _free_lobby(menu)


func test_lobby_shows_invite_and_failure() -> void:
	var menu: NetLobbyMenu = _lobby()
	await frames(1)
	check(not menu._make_code_btn.visible, "the manual button is hidden before any hosting")
	var ok := FakeRouter.new()
	check(menu._session.host_internet(PORT_A, 1, "", CODE, ok) == "", "hosting starts")
	check(menu._status.text == I18n.t("net.internet_opening"), "the lobby says the router is being asked, got '%s'" % menu._status.text)
	await _wait_internet(menu._session)
	var shown: String = NetInvite.grouped(NetInvite.encode(PUBLIC, PORT_A, CODE))
	check(menu._invite.text == shown and menu._status.text.contains(shown), "the invite is in the field and in the status line, got '%s'" % menu._invite.text)
	check(not menu._status.text.contains(I18n.t("net.invite_private")) and not menu._make_code_btn.visible, "a public address gets no warning and no manual button")
	menu._session.close()
	var none := FakeRouter.new()
	none.found = false
	check(menu._session.host_internet(PORT_A, 1, "", CODE, none) == "", "hosting starts again")
	await _wait_internet(menu._session)
	check(menu._status.text.contains(I18n.t("net.internet_fail_no_gateway")) and menu._details.text.contains(I18n.t("net.internet_manual") % menu._port.text) and not menu._status.text.contains(menu._port.text),
			"a failed router request is said plainly with the manual way, got '%s'" % menu._status.text)
	check(not menu._status.text.contains(shown) and menu._make_code_btn.visible, "no invite is shown and the manual button appears")
	menu._address.text = "router"
	menu._on_make_code()
	check(menu._status.text == I18n.t("net.address_bad") and menu._session.invite == "", "a typed text that is not an address is refused")
	menu._address.text = "192.168.1.20"
	menu._on_make_code()
	check(menu._session.internet_state == NetSession.INTERNET_OPEN and not menu._make_code_btn.visible, "a typed address makes the invite")
	check(menu._status.text.contains(I18n.t("net.invite_private")), "a private address is flagged as same-network only, got '%s'" % menu._status.text)
	await _free_lobby(menu)


func test_lobby_refuses_a_bad_invite_before_connecting() -> void:
	var menu: NetLobbyMenu = _lobby()
	await frames(1)
	menu._invite.text = "ABCDEF-ABCDEF"
	menu._on_join()
	check(menu._status.text == I18n.t("net.invite_bad_format") and menu._session.role == NetSession.ROLE_NONE, "a short invite is refused without connecting, got '%s'" % menu._status.text)
	var invite: String = NetInvite.encode(NetConfig.DEFAULT_BIND, PORT_B, CODE)
	menu._invite.text = invite.left(5) + ("A" if invite.substr(5, 1) != "A" else "B") + invite.substr(6)
	menu._on_join()
	check(menu._status.text == I18n.t("net.invite_bad_checksum") and menu._session.role == NetSession.ROLE_NONE, "a mistyped invite is refused without connecting, got '%s'" % menu._status.text)
	menu._invite.text = NetInvite.grouped(invite)
	menu._on_join()
	check(menu._status.text == I18n.t("net.connecting_invite") and menu._session.role == NetSession.ROLE_CLIENT, "a good invite starts the connection, got '%s'" % menu._status.text)
	menu._on_lost(NetSession.UNREACHABLE_MESSAGE)
	check(menu._status.text == I18n.t("net.unreachable"), "a host that does not answer is reported in the player's language")
	menu._session.last_reject_key = NetProtocol.REJECT_VERSION
	menu._on_rejected("version mismatch: server 1, client 2")
	check(menu._status.text == I18n.t("net.rejected") % I18n.t("net.reject_version"), "a version mismatch is reported in the player's language, got '%s'" % menu._status.text)
	await _free_lobby(menu)


func test_menu_room_uses_the_selected_car_and_actual_ping() -> void:
	var menu := _lobby()
	await frames(2)
	check(not menu._address.is_visible_in_tree() and not menu._port.is_visible_in_tree(), "manual endpoint is not on the landing screen")
	menu._advanced()
	check(menu._address.is_visible_in_tree() and menu._port.is_visible_in_tree(), "manual endpoints available in Advanced")
	menu._port.text = str(PORT_C)
	menu._on_back()
	menu._show_page(NetLobbyMenu.Page.LAN)
	menu._change_rules(1, true)
	menu._change_rules(1, false)
	menu._on_host()
	for i: int in WAIT_FRAMES:
		if menu._session.rtt_last_ms >= 0.0 and menu._players.get_child_count() == 1:
			break
		await frames(1)
	check(menu._page == NetLobbyMenu.Page.ROOM and menu._ready_btn.visible, "local host joins the same room")
	check(menu._session.my_car_id == CarCatalog.race_car_id(), "garage choice on the wire")
	check(menu._session.lobby_track == NetConfig.TRACK_ALLOW[1] and menu._session.lobby_laps == 2, "server honours the preview")
	check(menu._session.rtt_last_ms >= 0.0 and menu._ping.text.contains("ms"), "measured RTT")
	var decoded := NetInvite.decode(menu._share.text)
	check(decoded.get("port") == PORT_C and decoded.get("code") == menu._server().join_code(), "copied LAN code names this room")
	menu._on_ready()
	menu._change_rules(1, false)
	await frames(10)
	check(not menu._ready_on and menu._session.lobby_laps == 3, "changing laps clears readiness")
	menu._on_back()
	check(menu._session.role == NetSession.ROLE_NONE and menu._page == NetLobbyMenu.Page.HOME, "leave returns to room selection")
	await _free_lobby(menu)


func test_internet_strings_exist_in_both_languages() -> void:
	for reason: String in [NetUpnp.NO_GATEWAY, NetUpnp.MAP_REFUSED, NetUpnp.NO_ADDRESS, NetUpnp.DOUBLE_NAT]:
		check(I18n.has_key("net.internet_fail_" + reason), "the lobby has a text for router failure '%s'" % reason)
	for err: String in [NetInvite.ERR_FORMAT, NetInvite.ERR_CHECKSUM]:
		check(I18n.has_key("net.invite_bad_" + err), "the lobby has a text for invite error '%s'" % err)
	for key: String in ["net.internet_note", "net.host_internet", "net.make_code", "net.invite", "net.internet_opening", "net.internet_open",
			"net.internet_manual", "net.invite_private", "net.address_bad", "net.connecting_invite", "net.unreachable", "net.reject_version"]:
		var entry: Dictionary = I18n.DICT[key]
		check(str(entry.get("tr", "")) != "" and str(entry.get("en", "")) != "" and str(entry["tr"]) != str(entry["en"]), "%s has Turkish and English text" % key)
