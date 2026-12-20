class_name NetLobbyMenu
extends Control
## Friend rooms. Invites contain an address, port and join code, never a public matchmaking ID.

const RACE_SCENE := "res://race/race_scene.tscn"
const NAME_PATH := "user://online_name.txt"
enum Page { HOME, HOST, JOIN, LAN, ROOM, ADVANCED }

var _page := Page.HOME
var _previous := Page.HOME
var _pages: Array[VBoxContainer] = []
var _session: NetSession
var _name: LineEdit
var _invite: LineEdit
var _address: LineEdit
var _port: LineEdit
var _code: LineEdit
var _manual_join: Button
var _make_code_btn: Button
var _details: Label
var _status: Label
var _back: Button
var _settings: Button
var _title: Label
var _ping: Label
var _track_photo: TextureRect
var _track_name: Label
var _laps_label: Label
var _rules: Array[Button] = []
var _track := NetConfig.TRACK_SCENE
var _laps := 1
var _ready_btn: Button
var _ready_on := false
var _share: LineEdit
var _share_title: Label
var _local_invite := ""
var _copy: Button
var _players: VBoxContainer
var _count: Label
var _join_button: Button


func _ready() -> void:
	_session = NetSession.get_or_create(get_tree())
	theme = MSTheme.build()
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = MSTheme.GRAPHITE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ins := MSTheme.safe_insets()
	root.offset_left = ins.x + MSTheme.px(36)
	root.offset_right = -ins.z - MSTheme.px(36)
	root.offset_top = ins.y + MSTheme.px(12)
	root.offset_bottom = -ins.w - MSTheme.px(24)
	root.add_theme_constant_override("separation", MSTheme.px(16))
	add_child(root)
	var header := _row(root)
	_back = MSTheme.back_button(_on_back)
	header.add_child(_back)
	_title = _label(header, "", 36, MSTheme.TEXT, "display")
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_ping = _label(header, "", 20, MSTheme.GO, "bold")
	_settings = _button(header, "net.advanced", _advanced)
	_settings.theme_type_variation = &"GhostButton"
	var body := _row(root, 36)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	_build_preview(body)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", MSTheme.px(10))
	body.add_child(stack)
	for i: int in Page.size():
		var page := VBoxContainer.new()
		page.size_flags_vertical = SIZE_EXPAND_FILL
		page.alignment = BoxContainer.ALIGNMENT_CENTER
		page.add_theme_constant_override("separation", MSTheme.px(14))
		stack.add_child(page)
		_pages.append(page)
	_build_pages()
	_status = _label(stack, "", 19, MSTheme.TITANIUM)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_session.lobby_changed.connect(_on_lobby)
	_session.welcomed.connect(_on_welcomed)
	_session.rejected.connect(_on_rejected)
	_session.connection_lost.connect(_on_lost)
	_session.race_starting.connect(_on_race_starting)
	_session.server_results.connect(_on_server_results)
	_session.internet_changed.connect(_on_internet)
	_session.ping_updated.connect(_update_ping)
	_laps = clampi(int(NetConfig.cmdline_value("laps", "1")), 1, NetConfig.MAX_LAPS)
	_show_page(Page.HOME if _invite.text.is_empty() else Page.JOIN)
	if _session.role == NetSession.ROLE_SERVER:
		_status.text = I18n.t("net.hosting_here")


func _build_preview(body: Container) -> void:
	var preview := Control.new()
	preview.size_flags_horizontal = SIZE_EXPAND_FILL
	preview.size_flags_stretch_ratio = 1.12
	preview.clip_contents = true
	body.add_child(preview)
	var stage := ColorRect.new()
	stage.color = MSTheme.GRAPHITE_2
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.add_child(stage)
	_track_photo = TextureRect.new()
	_track_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_track_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_track_photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_track_photo.anchor_bottom = 0.60
	preview.add_child(_track_photo)
	preview.add_child(MSTheme.scrim("top", 0.65, 0.98))
	_track_photo.add_child(MSTheme.scrim("bottom", 0.52, 1.0, MSTheme.GRAPHITE_2))
	var floor_glow := TextureRect.new()
	floor_glow.texture = FxUtil.soft_sprite()
	floor_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor_glow.anchor_top = 0.58
	floor_glow.anchor_bottom = 0.94
	floor_glow.modulate = MSTheme.tint(MSTheme.TITANIUM, 0.25)
	preview.add_child(floor_glow)
	var car_id := CarCatalog.race_car_id()
	var car := _thumbnail(preview, car_id)
	car.anchor_left = 0.12
	car.anchor_right = 0.99
	car.anchor_top = 0.39
	car.anchor_bottom = 0.83
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = MSTheme.px(24)
	col.offset_right = -col.offset_left
	col.offset_top = MSTheme.px(16)
	col.offset_bottom = -col.offset_top
	preview.add_child(col)
	_label(col, "İSTANBUL", 19, MSTheme.ACCENT, "tracked")
	var track := _row(col)
	_rules.append(_arrow(track, -1, true))
	_track_name = _label(track, "", 38, MSTheme.TEXT, "display")
	_track_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_track_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_rules.append(_arrow(track, 1, true))
	var laps := _row(col)
	_rules.append(_arrow(laps, -1, false))
	_laps_label = _label(laps, "", 26, MSTheme.PEARL, "bold")
	_laps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_laps_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_rules.append(_arrow(laps, 1, false))
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(space)
	_label(col, CarBrands.display_name(car_id), 36, MSTheme.TEXT, "slant")
	_label(col, I18n.t("net.stock"), 20, MSTheme.ACCENT, "bold")


func _build_pages() -> void:
	var home := _pages[Page.HOME]
	_label(home, I18n.t("net.driver"), 20, MSTheme.TITANIUM, "bold")
	var driver := _session.my_name
	if driver.is_empty() and FileAccess.file_exists(NAME_PATH):
		driver = FileAccess.get_file_as_string(NAME_PATH).strip_edges().left(NetConfig.MAX_NAME_LEN)
	if driver.is_empty():
		driver = GameState.get_driver_name()
		if driver == GameState.DEFAULT_DRIVER_NAME:
			driver += " " + NetReconnect.driver_suffix()
	_name = _field(home, "", driver)
	_name.max_length = NetConfig.MAX_NAME_LEN
	_button(home, "net.create", _show_page.bind(Page.HOST), true)
	_button(home, "net.by_code", _show_page.bind(Page.JOIN))
	_button(home, "net.lan", _show_page.bind(Page.LAN))
	var host := _pages[Page.HOST]
	_note(host, "net.host_info")
	_button(host, "net.host_internet", _on_host_internet, true)
	var join := _pages[Page.JOIN]
	_note(join, "net.invite_info")
	_invite = _field(join, "", NetConfig.cmdline_value("invite", _session.last_invite))
	_invite.placeholder_text = "XXXXXX-XXXXXX-XXXXXX"
	_invite.text_submitted.connect(func(_s: String) -> void: _on_join())
	_join_button = _button(join, "net.join", _on_join, true)
	var lan := _pages[Page.LAN]
	_note(lan, "net.lan_info")
	_button(lan, "net.lan_host", _on_host, true)
	_button(lan, "net.by_code", _show_page.bind(Page.JOIN))
	var room := _pages[Page.ROOM]
	room.alignment = BoxContainer.ALIGNMENT_BEGIN
	var caption := _row(room)
	_share_title = _label(caption, "", 19, MSTheme.TITANIUM, "bold")
	_share_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_copy = _button(caption, "net.copy", _copy_code)
	_copy.theme_type_variation = &"GhostButton"
	_share = _field(room, "", "")
	_share.editable = false
	_share.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_share.add_theme_color_override("font_uneditable_color", MSTheme.ACCENT)
	_count = _label(room, "", 20, MSTheme.TEXT, "tracked")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	room.add_child(scroll)
	_players = VBoxContainer.new()
	_players.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_players)
	_ready_btn = _button(room, "net.ready", _on_ready, true)
	var advanced := _pages[Page.ADVANCED]
	_address = _field(advanced, I18n.t("net.address"), NetConfig.cmdline_value("address", NetConfig.DEFAULT_BIND))
	_port = _field(advanced, I18n.t("net.port"), str(NetConfig.DEFAULT_PORT))
	_code = _field(advanced, I18n.t("net.code"), NetConfig.cmdline_value("code", ""))
	_manual_join = _button(advanced, "net.join", _on_join, true)
	_make_code_btn = _button(advanced, "net.make_code", _on_make_code, true)
	_details = _label(advanced, "", 18, MSTheme.TITANIUM)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _row(parent: Node, gap := 14) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", MSTheme.px(gap))
	parent.add_child(row)
	return row


func _label(parent: Node, text: String, px: int, color := MSTheme.PEARL, kind := "bold") -> Label:
	var l := MSTheme.make_label(text, kind, MSTheme.px(px), color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _note(parent: Node, key: String) -> void:
	var note := _label(parent, I18n.t(key), 23, MSTheme.TITANIUM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _thumbnail(parent: Node, id: String) -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := GarageHud.THUMB_DIR + id + ".png"
	if NetConfig.car_usable(id) and ResourceLoader.exists(path):
		image.texture = GarageHud._thumb(id)
	parent.add_child(image)
	return image


func _field(parent: Container, caption: String, value: String) -> LineEdit:
	var row := _row(parent)
	if caption != "":
		var cap := _label(row, caption, 19, MSTheme.TITANIUM)
		cap.custom_minimum_size.x = MSTheme.px(180)
	var e := LineEdit.new()
	e.custom_minimum_size.y = MSTheme.button_h()
	e.add_theme_font_override("font", MSTheme.font("bold"))
	e.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(25)))
	e.add_theme_stylebox_override("normal", MSTheme.box(MSTheme.GRAPHITE_2, MSTheme.BORDER))
	e.add_theme_stylebox_override("focus", MSTheme.box(MSTheme.GRAPHITE_2, MSTheme.ACCENT, 2))
	e.text = value
	e.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(e)
	return e


func _button(parent: Node, key: String, handler: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = I18n.t(key) if not key.is_empty() else ""
	b.custom_minimum_size.y = MSTheme.button_h()
	b.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(25)))
	if primary:
		b.theme_type_variation = &"PrimaryButton"
	b.pressed.connect(UiSounds.click)
	b.pressed.connect(handler)
	MSTheme.press_feedback(b)
	parent.add_child(b)
	return b


func _arrow(parent: Node, step: int, track: bool) -> Button:
	var b := _button(parent, "", _change_rules.bind(step, track))
	b.custom_minimum_size.x = MSTheme.button_h()
	b.text = ("‹" if step < 0 else "›") if track else ("−" if step < 0 else "+")
	b.add_theme_font_size_override("font_size", MSTheme.px(36))
	b.add_theme_stylebox_override("normal", MSTheme.box(MSTheme.tint(MSTheme.GRAPHITE, 0.78), MSTheme.BORDER))
	return b


func _change_rules(step: int, track: bool) -> void:
	var next := _track
	var laps := _laps
	if track:
		next = NetConfig.TRACK_ALLOW[wrapi(NetConfig.TRACK_ALLOW.find(_track) + step, 0, NetConfig.TRACK_ALLOW.size())]
	else:
		laps = wrapi(_laps + step, 1, NetConfig.MAX_LAPS + 1)
	if not NetConfig.track_usable(next):
		_status.text = I18n.t("net.track_missing") % next.get_file().get_basename()
		return
	if _session.role == NetSession.ROLE_CLIENT:
		if _session.hosted_server == null or not _server().set_lobby_rules(next, laps):
			return
	_track = next
	_laps = laps
	_update_preview()


func _update_preview() -> void:
	var id := _track.get_file().get_basename().trim_prefix("istanbul_")
	if not id.is_empty() and NetConfig.TRACK_ALLOW.has(_track):
		# Keep the skyline above the actual selected vehicle, excluding the bake's camera car.
		var sky := AtlasTexture.new()
		sky.atlas = load("res://assets/ui/track_art/%s_night.jpg" % id)
		sky.region = Rect2(Vector2.ZERO, sky.atlas.get_size() * Vector2(1.0, 0.52))
		_track_photo.texture = sky
		_track_name.text = I18n.t("place." + id)
	else:
		_track_photo.texture = null
		_track_name.text = I18n.t("free.track")
	_laps_label.text = I18n.t("free.laps") % _laps
	for button: Button in _rules:
		button.visible = _page in [Page.HOME, Page.HOST, Page.LAN] or (_page == Page.ROOM and _session.hosted_server != null)


func _show_page(which: Page) -> void:
	_page = which
	for i: int in _pages.size():
		_pages[i].visible = i == which
	_title.text = I18n.t(["net.online", "net.create", "net.by_code", "net.lan", "net.online", "net.advanced"][which])
	_status.text = ""
	_update_preview()
	_refresh_buttons()
	if not MSTheme.phone:
		_back.grab_focus()


func _advanced() -> void:
	_previous = _page
	_show_page(Page.ADVANCED)


func _update_ping(ms: float) -> void:
	_ping.text = "" if _session.my_pid <= 0 else I18n.t("net.connected") + ("  ·  %d ms" % roundi(ms) if ms >= 0 else "")


func _refresh_buttons() -> void:
	var connected := _session.role != NetSession.ROLE_NONE
	var failed := _server().internet_state == NetSession.INTERNET_FAILED
	_name.editable = not connected
	_code.editable = not connected
	_port.editable = not connected
	_address.editable = not connected or failed
	_invite.editable = not connected
	_join_button.disabled = connected
	_manual_join.visible = not connected
	_make_code_btn.visible = failed
	_ready_btn.visible = _session.role == NetSession.ROLE_CLIENT and _session.my_pid > 0
	_ready_btn.text = I18n.t("net.not_ready") if _ready_on else I18n.t("net.ready")
	_settings.visible = _page != Page.ADVANCED and (not connected or _page == Page.ROOM)
	_back.text = I18n.t("net.leave") if connected and _page != Page.ADVANCED else I18n.t("net.back")
	_update_ping(_session.rtt_last_ms)


func _server() -> NetSession:
	return _session.hosted_server if _session.hosted_server != null else _session


func _valid_port() -> bool:
	if _port.text.is_valid_int() and int(_port.text) > 0 and int(_port.text) <= 65535:
		return true
	_status.text = I18n.t("net.invalid_port")
	return false


func _lan_address() -> String:
	if Router._is_capture_run() or DisplayServer.get_name() == "headless":
		return NetConfig.DEFAULT_BIND
	for address: String in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10."):
			return address
		if address.begins_with("172."):
			var parts: PackedStringArray = address.split(".")
			if parts.size() == 4 and int(parts[1]) >= 16 and int(parts[1]) <= 31:
				return address
	return NetConfig.DEFAULT_BIND


func _on_host() -> void:
	_start_host(false)


func _on_host_internet() -> void:
	_start_host(true)


func _valid_name() -> bool:
	if NetProtocol.check_hello(NetConfig.PROTOCOL_VERSION, _name.text) == "":
		return true
	_show_page(Page.HOME)
	_name.grab_focus()
	_status.text = I18n.t("net.name_needed")
	return false


func _start_host(internet: bool) -> void:
	if _session.role != NetSession.ROLE_NONE or not _valid_name() or not _valid_port():
		return
	var address := _lan_address()
	if not internet and address == NetConfig.DEFAULT_BIND and OS.has_feature("ios"):
		_status.text = I18n.t("net.wifi_required")
		return
	var server := NetSession.new()
	_session.add_child(server)
	_session.hosted_server = server
	server.internet_changed.connect(_on_internet)
	var port := int(_port.text)
	var code := NetConfig.cmdline_value("code", "")
	var err := server.host_internet(port, _laps, _track, code) if internet else server.start_server(address, port, _laps, _track, code, true)
	if err.is_empty():
		err = _session.connect_to_server("127.0.0.1" if internet else address, port, _name.text, server.join_code(), CarCatalog.race_car_id())
	if not err.is_empty():
		_session.close()
		_status.text = I18n.t("net.host_error")
		return
	_address.text = address
	_code.text = server.join_code()
	_local_invite = NetInvite.grouped(NetInvite.encode(address, port, _code.text))
	_refresh_buttons()


func _on_internet(state: String) -> void:
	_details.text = ""
	match state:
		NetSession.INTERNET_OPENING:
			_status.text = I18n.t("net.internet_opening")
		NetSession.INTERNET_OPEN:
			_invite.text = NetInvite.grouped(_server().invite)
			_status.text = I18n.t("net.internet_open") % _invite.text
			if not NetInvite.is_public_ipv4(str(NetInvite.decode(_server().invite).get("address", ""))):
				_status.text += "\n" + I18n.t("net.invite_private")
		NetSession.INTERNET_FAILED:
			_invite.text = ""
			_status.text = I18n.t("net.internet_fail_" + _server().internet_reason)
			_details.text = I18n.t("net.internet_manual") % _port.text
	_refresh_buttons()
	_update_share()


func _update_share() -> void:
	var host := _session.hosted_server != null
	var local := host and _server().invite.is_empty()
	_share.text = _local_invite if local else (NetInvite.grouped(_server().invite) if host else _session.last_invite)
	_share_title.text = I18n.t("net.local_code" if local else "net.room_code")
	_copy.disabled = _share.text.is_empty()
	_copy.text = I18n.t("net.copy")


func _copy_code() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(_share.text)
		_copy.text = I18n.t("net.copied")
	else:
		_share.grab_focus()
		_share.select_all()
		_status.text = I18n.t("net.copy_failed")


func _on_make_code() -> void:
	if not _server().make_invite(_address.text.strip_edges()):
		_status.text = I18n.t("net.address_bad")
		return
	_show_page(Page.ROOM)
	_on_internet(NetSession.INTERNET_OPEN)


func _on_join() -> void:
	if _session.role != NetSession.ROLE_NONE or not _valid_name():
		return
	var address := _address.text.strip_edges()
	var code := NetProtocol.normalize_code(_code.text)
	var port := int(_port.text)
	var by_invite := _page != Page.ADVANCED and (_page == Page.JOIN or not NetInvite.normalize(_invite.text).is_empty())
	if by_invite:
		var d := NetInvite.decode(_invite.text)
		if not str(d["error"]).is_empty():
			_status.text = I18n.t("net.invite_bad_" + str(d["error"]))
			return
		address = str(d["address"])
		code = str(d["code"])
		port = int(d["port"])
	else:
		if not _valid_port():
			return
		if NetInvite.ipv4_bytes(address).is_empty():
			_status.text = I18n.t("net.address_bad")
			return
		if not NetProtocol.code_valid(code):
			_status.text = I18n.t("net.code_needed")
			return
	var err := _session.connect_to_server(address, port, _name.text, code, CarCatalog.race_car_id())
	if not err.is_empty():
		_status.text = I18n.t("net.unreachable")
		return
	_address.text = address
	_port.text = str(port)
	_code.text = code
	_status.text = I18n.t("net.connecting_invite" if by_invite else "net.joining")
	_refresh_buttons()


func _on_ready() -> void:
	_ready_on = not _ready_on
	_session.send_ready(_ready_on)
	_refresh_buttons()


func _on_back() -> void:
	if _page == Page.ADVANCED and (_session.role == NetSession.ROLE_NONE or _previous == Page.ROOM):
		_show_page(_previous)
		if _page == Page.ROOM:
			_room_status()
	elif _session.role != NetSession.ROLE_NONE or _page != Page.HOME:
		_session.close()
		_session.last_invite = ""
		_invite.text = ""
		_local_invite = ""
		_ready_on = false
		_details.text = ""
		_show_page(Page.HOME)
	else:
		_session.close()
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


func _on_lobby(players: Array) -> void:
	_track = _session.lobby_track
	_laps = _session.lobby_laps
	_update_preview()
	_count.text = "%s   %d / %d" % [I18n.t("net.drivers"), players.size(), NetConfig.MAX_PLAYERS]
	for old: Node in _players.get_children():
		_players.remove_child(old)
		old.queue_free()
	for p: Dictionary in players:
		var mine := int(p["pid"]) == _session.my_pid
		var ready := bool(p["ready"])
		if mine:
			_ready_on = ready
		var id := str(p["car_id"])
		var row := _row(_players, 12)
		var image := _thumbnail(row, id)
		image.custom_minimum_size = Vector2(MSTheme.px(118), MSTheme.px(65))
		var who := VBoxContainer.new()
		who.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(who)
		var driver := _label(who, str(p["name"]), 22, MSTheme.ACCENT if mine else MSTheme.TEXT)
		driver.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var car := _label(who, CarBrands.display_name(id), 18, MSTheme.TITANIUM)
		car.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_label(row, I18n.t("net.ready_tag" if ready else "net.waiting"), 19, MSTheme.GO if ready else MSTheme.TITANIUM)
	_refresh_buttons()


func _room_status() -> void:
	_update_share()
	var server := _server()
	if not server.internet_state.is_empty():
		_on_internet(server.internet_state)
	elif _session.hosted_server != null and _address.text == NetConfig.DEFAULT_BIND:
		_status.text = I18n.t("net.local_device")
	else:
		_status.text = I18n.t("net.room_hint")


func _on_welcomed(_pid: int) -> void:
	if _session.hosted_server != null:
		_session.last_invite = ""
	if DisplayServer.get_name() != "headless" and not Router._is_capture_run():
		var file := FileAccess.open(NAME_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(_session.my_name)
	_show_page(Page.ROOM)
	_on_lobby(_session.lobby_players())
	_room_status()
	_ready_btn.grab_focus()


func _on_rejected(reason: String) -> void:
	var errors := {NetProtocol.REJECT_CODE: "net.reject_code", NetProtocol.REJECT_RATE: "net.reject_rate",
		NetProtocol.REJECT_VERSION: "net.reject_version", NetProtocol.REJECT_CAR: "net.reject_car", NetProtocol.REJECT_NAME: "net.reject_name"}
	var key := str(errors.get(_session.last_reject_key, ""))
	_reopen(I18n.t("net.rejected") % (I18n.t(key) if key != "" else reason))


static func disconnect_text(reason: String) -> String:
	match reason:
		NetSession.HOST_CLOSED_MESSAGE:
			return I18n.t("net.host_closed")
		NetSession.LOST_MESSAGE:
			return I18n.t("net.lost")
		NetSession.UNREACHABLE_MESSAGE:
			return I18n.t("net.unreachable")
	return reason


func _on_lost(reason: String) -> void:
	_reopen(disconnect_text(reason))


func _reopen(message: String) -> void:
	_ready_on = false
	if _page == Page.ROOM or _page == Page.ADVANCED and _previous == Page.ROOM:
		_invite.text = _session.last_invite
		_show_page(Page.JOIN if not _invite.text.is_empty() else Page.HOME)
	_status.text = message
	_refresh_buttons.call_deferred()


func _on_server_results(_rows: Array) -> void:
	_status.text = I18n.t("net.race_done")


func _on_race_starting(info: Dictionary) -> void:
	var path := str(info.get("track", ""))
	var car := _session.my_car_id
	if not NetConfig.rules_usable(path, info.get("laps")) or not NetConfig.car_usable(car):
		_session.call_deferred("close")
		_reopen(I18n.t("net.reject_car") if not NetConfig.car_usable(car) else I18n.t("net.track_missing") % path.get_file())
		return
	_status.text = I18n.t("net.grid")
	var cfg := RaceConfig.new()
	cfg.net_hold_grid = true
	cfg.opponent_count = 0
	cfg.laps = int(info["laps"])
	cfg.track_scene = NetConfig.track_for(path)
	cfg.car_scene = CarCatalog.scene_path(car)
	cfg.car_spec_path = CarCatalog.spec_path(car)
	cfg.player_name = _session.my_name
	cfg.autopilot = false
	cfg.traffic_enabled = false
	cfg.event_id = "online_lan"
	call_deferred("_enter_race", cfg)


func _enter_race(cfg: RaceConfig) -> void:
	if _session.role != NetSession.ROLE_CLIENT or _session.race_info.is_empty():
		return  # Disconnect and START can arrive in the same poll.
	Router.goto(RACE_SCENE, {"config": cfg})
