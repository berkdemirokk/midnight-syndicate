extends "res://devtools/capture_scenario.gd"
## Actual loopback room and second client. The last two frames simulate router answers, never a real WAN request.

func run() -> void:
	var phone := OS.get_cmdline_user_args().has("--phone-profile")
	var old_lang := Settings.language
	var old_phone := MSTheme.phone
	var old_safe := MSTheme.safe_override
	MSTheme.set_phone(phone)
	MSTheme.safe_override = Vector4(177, 0, 177, 63) if phone else Vector4.ZERO
	var size := Vector2i(2556, 1179) if phone else Vector2i(1920, 1080)
	cap.set_size(size.x, size.y)
	var languages := ["tr", "en", "es", "ca"]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lang="):
			languages = [arg.trim_prefix("--lang=")]
	for lang: String in languages:
		Settings.set_language(lang)
		var suffix := "_%s_%d" % [lang, size.x]
		var host := NetLobbyMenu.new()
		tree.root.add_child(host)
		host._name.text = "Deniz"
		host._port.text = "24855" if phone else "24856"
		await _shot("entry" + suffix)
		host._show_page(NetLobbyMenu.Page.HOST)
		await _shot("create" + suffix)
		host._show_page(NetLobbyMenu.Page.JOIN)
		await _shot("join" + suffix)
		host._show_page(NetLobbyMenu.Page.LAN)
		await _shot("lan" + suffix)
		host._advanced()
		await _shot("advanced" + suffix)
		host._on_back()
		host._change_rules(1, true)
		host._change_rules(1, false)
		host._on_host()
		await cap.wait_frames(15)
		var guest := NetSession.new()
		tree.root.add_child(guest)
		var room := NetInvite.decode(host._share.text)
		if room["error"] != "" or room["address"] != NetConfig.DEFAULT_BIND:
			cap.fail("no loopback invite")
			return
		var err := guest.connect_to_server(room["address"], room["port"], "Mert", room["code"], "arden_havoc")
		if not err.is_empty():
			cap.fail(err)
			return
		await cap.wait_frames(15)
		guest.send_ready(true)
		await cap.wait_frames(8)
		if host._players.get_child_count() != 2 or host._session.rtt_last_ms < 0.0:
			cap.fail("no second player or measured ping")
		await _shot("host" + suffix)
		guest.close()
		guest.queue_free()
		if lang == "tr":
			for answer: Dictionary in [{"ok": true, "address": "203.0.113.7", "reason": ""}, {"ok": false, "address": "", "reason": NetUpnp.NO_GATEWAY}]:
				host._server().internet_state = NetSession.INTERNET_OPENING
				host._server().apply_internet_result(answer)
				await _shot("router_fixture_%s%s" % ["open" if answer["ok"] else "failed", suffix])
		host._on_back()
		host.queue_free()
		await tree.process_frame
	Settings.set_language(old_lang)
	MSTheme.safe_override = old_safe
	MSTheme.set_phone(old_phone)


func _shot(tag: String) -> void:
	await cap.wait_frames(7)
	await cap.shot(tag)
