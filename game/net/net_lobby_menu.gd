class_name NetLobbyMenu
extends Control
## Online (experimental) lobby overlay, opened from the main menu when NetConfig.is_enabled().
## Host a server on this PC (127.0.0.1 by default) or join one, set ready, and the race starts once
## NetConfig.MIN_START_READY players are ready. Built in code, plain controls, text through I18n.
## Internet: "Host on internet" asks the router for the port (NetSession.host_internet) and shows an invite code;
## a pasted or typed invite in the Invite field joins by it. No account, no server (docs/design/ONLINE_INTERNET.md).

const RACE_SCENE: String = "res://race/race_scene.tscn"
const DEFAULT_NAME: String = "Player"

var _address: LineEdit
var _port: LineEdit
var _name: LineEdit
var _code: LineEdit
var _invite: LineEdit  ## host: the invite to give away; joiner: the invite received
var _make_code_btn: Button  ## manual path, shown when the router did not open the port
var _ready_btn: Button
var _connect_buttons: Array[Button] = []
var _players: Label
var _status: Label
var _ready_on: bool = false
var _session: NetSession


func _ready() -> void:
	_session = NetSession.get_or_create(get_tree())
	theme = MSTheme.build()
	var shade := ColorRect.new()
	shade.color = Color(MSTheme.GRAPHITE.r, MSTheme.GRAPHITE.g, MSTheme.GRAPHITE.b, 0.96)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var card := PanelContainer.new()  # one graphite card, like every other STREET EMPIRE screen
	var csb: StyleBoxFlat = MSTheme.box(MSTheme.tint(MSTheme.GRAPHITE_2, 0.96), MSTheme.BORDER)
	csb.set_border_width_all(0)
	csb.border_width_top = 4
	csb.border_color = MSTheme.RED
	csb.content_margin_left = MSTheme.px(40)
	csb.content_margin_right = MSTheme.px(40)
	csb.content_margin_top = MSTheme.px(30)
	csb.content_margin_bottom = MSTheme.px(34)
	card.add_theme_stylebox_override("panel", csb)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(card)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", MSTheme.px(12))
	scroll.add_child(box)
	box.add_child(MSTheme.make_label(I18n.t("net.title"), "display", MSTheme.px(48), MSTheme.TEXT))
	box.add_child(_label(I18n.t("net.local_only"), 18, MSTheme.TITANIUM))
	box.add_child(_label(I18n.t("net.internet_note"), 18, MSTheme.TITANIUM))
	_address = _field(box, I18n.t("net.address"), NetConfig.cmdline_value("address", NetConfig.DEFAULT_BIND))
	_port = _field(box, I18n.t("net.port"), str(NetConfig.DEFAULT_PORT))
	_name = _field(box, I18n.t("net.name"), DEFAULT_NAME)
	_name.max_length = NetConfig.MAX_NAME_LEN
	_code = _field(box, I18n.t("net.code"), NetConfig.cmdline_value("code", ""))
	_invite = _field(box, I18n.t("net.invite"), NetConfig.cmdline_value("invite", ""))
	_invite.placeholder_text = I18n.t("net.invite_hint")
	var row := HFlowContainer.new()
	row.add_theme_constant_override("separation", MSTheme.px(12))
	_connect_buttons = [_button(I18n.t("net.host"), _on_host), _button(I18n.t("net.host_internet"), _on_host_internet), _button(I18n.t("net.join"), _on_join)]
	for button in _connect_buttons:
		row.add_child(button)
	_ready_btn = _button(I18n.t("net.ready"), _on_ready)
	_ready_btn.theme_type_variation = &"PrimaryButton"  # the one primary action on this panel
	row.add_child(_ready_btn)
	row.add_child(_button(I18n.t("net.back"), _on_back))
	box.add_child(row)
	_make_code_btn = _button(I18n.t("net.make_code"), _on_make_code)
	box.add_child(_make_code_btn)
	_players = _label(I18n.t("net.no_lobby"), 20, MSTheme.PEARL)
	box.add_child(_players)
	_status = _label("", 18, MSTheme.TITANIUM)
	box.add_child(_status)
	box.move_child(_status, 1)
	box.move_child(row, 2)
	_session.lobby_changed.connect(_on_lobby)
	_session.welcomed.connect(_on_welcomed)
	_session.rejected.connect(_on_rejected)
	_session.connection_lost.connect(_on_lost)
	_session.race_starting.connect(_on_race_starting)
	_session.server_results.connect(_on_server_results)
	_session.internet_changed.connect(_on_internet)
	if _session.role == NetSession.ROLE_SERVER:
		_status.text = I18n.t("net.hosting_here")
	_refresh_buttons()


func _label(text: String, px: int, col: Color = MSTheme.PEARL) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(px)))
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _field(parent: Container, caption: String, value: String) -> LineEdit:
	var row := HBoxContainer.new()
	var cap := _label(caption, 18, MSTheme.TITANIUM)
	cap.custom_minimum_size = Vector2(MSTheme.px(150), 0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	var e := LineEdit.new()
	e.custom_minimum_size = Vector2(0, maxf(56.0, MSTheme.button_h() * 0.7))
	e.add_theme_font_override("font", MSTheme.font("bold"))
	e.add_theme_font_size_override("font_size", MSTheme.font_px(MSTheme.px(22)))
	var fsb: StyleBoxFlat = MSTheme.box(MSTheme.tint(MSTheme.GRAPHITE, 0.9), MSTheme.tint(MSTheme.TITANIUM, 0.22))
	var fsb_focus: StyleBoxFlat = MSTheme.box(MSTheme.tint(MSTheme.GRAPHITE, 0.9), MSTheme.RED, 2)
	e.add_theme_stylebox_override("normal", fsb)
	e.add_theme_stylebox_override("focus", fsb_focus)
	e.text = value
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(e)
	parent.add_child(row)
	return e


func _button(text: String, handler: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, MSTheme.button_h())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(handler)
	return b


func _server() -> NetSession:
	return _session.hosted_server if _session.hosted_server != null else _session


func _valid_port() -> bool:
	if _port.text.is_valid_int() and int(_port.text) > 0 and int(_port.text) <= 65535:
		return true
	_status.text = I18n.t("net.invalid_port")
	return false


func _refresh_buttons() -> void:
	var connected := _session.role != NetSession.ROLE_NONE
	_name.editable = not connected
	_code.editable = not connected
	_port.editable = not connected
	_address.editable = not connected or _server().internet_state == NetSession.INTERNET_FAILED
	_invite.editable = not connected
	for button in _connect_buttons:
		button.visible = not connected
	_ready_btn.visible = _session.role == NetSession.ROLE_CLIENT and _session.my_pid > 0
	_ready_btn.text = I18n.t("net.not_ready") if _ready_on else I18n.t("net.ready")
	_make_code_btn.visible = _server().internet_state == NetSession.INTERNET_FAILED


func _lan_address() -> String:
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


func _start_host(internet: bool) -> void:
	if _session.role != NetSession.ROLE_NONE:
		return
	if not _valid_port():
		return
	var server := NetSession.new()
	_session.add_child(server)
	_session.hosted_server = server
	server.internet_changed.connect(_on_internet)
	var laps: int = int(NetConfig.cmdline_value("laps", "1"))
	var address: String = _lan_address()
	if not internet and address == NetConfig.DEFAULT_BIND and OS.has_feature("ios"):
		_session.close()
		_status.text = I18n.t("net.wifi_required")
		return
	var err: String = server.host_internet(int(_port.text), laps, NetConfig.TRACK_SCENE, NetConfig.cmdline_value("code", "")) if internet else server.start_server(address, int(_port.text), laps, NetConfig.TRACK_SCENE, NetConfig.cmdline_value("code", ""), true)
	if err == "":
		err = _session.connect_to_server("127.0.0.1" if internet else address, int(_port.text), _name.text, server.join_code())
	if err != "":
		_session.close()
		_status.text = err
		return
	_address.text = address
	_code.text = server.join_code()
	if not internet:
		_status.text = I18n.t("net.hosting") % [address, _port.text, laps] + "\n" + I18n.t("net.join_code") % server.join_code()
	_refresh_buttons()


func _on_internet(state: String) -> void:
	match state:
		NetSession.INTERNET_OPENING:
			_status.text = I18n.t("net.internet_opening")
		NetSession.INTERNET_OPEN:
			_invite.text = NetInvite.grouped(_server().invite)
			_status.text = I18n.t("net.internet_open") % _invite.text
			if not NetInvite.is_public_ipv4(str(NetInvite.decode(_server().invite).get("address", ""))):
				_status.text += "\n" + I18n.t("net.invite_private")
		NetSession.INTERNET_FAILED:
			_invite.text = ""  # no invite exists: an older one must not stay in the field
			_status.text = I18n.t("net.internet_fail_" + _server().internet_reason) + "\n" + I18n.t("net.internet_manual") % _port.text
	if state != NetSession.INTERNET_OPENING:  # players on the host's own network (and its second window) join with the plain code
		_status.text += "\n" + I18n.t("net.join_code") % _server().join_code()
	_refresh_buttons()


## Manual path: the host forwarded the port in the router and typed the router's public address in the Address field.
func _on_make_code() -> void:
	if not _server().make_invite(_address.text.strip_edges()):
		_status.text = I18n.t("net.address_bad")


func _on_join() -> void:
	if _session.role != NetSession.ROLE_NONE:
		return
	if NetInvite.normalize(_invite.text) != "":
		_join_by_invite()
		return
	if not _valid_port():
		return
	if NetInvite.ipv4_bytes(_address.text.strip_edges()).is_empty():
		_status.text = I18n.t("net.address_bad")
		return
	var code: String = NetProtocol.normalize_code(_code.text)
	if not NetProtocol.code_valid(code):
		_status.text = I18n.t("net.code_needed")
		return
	var err: String = _session.connect_to_server(_address.text.strip_edges(), int(_port.text), _name.text, code)
	if err != "":
		_status.text = err
		return
	_status.text = I18n.t("net.connecting") % [_address.text, _port.text]
	_refresh_buttons()


## Joins the host an invite names. A mistyped invite is refused here, before any connection is tried.
func _join_by_invite() -> void:
	var d: Dictionary = NetInvite.decode(_invite.text)
	if str(d["error"]) != "":
		_status.text = I18n.t("net.invite_bad_" + str(d["error"]))
		return
	var err: String = _session.connect_to_server(str(d["address"]), int(d["port"]), _name.text, str(d["code"]))
	if err != "":
		_status.text = err
		return
	_status.text = I18n.t("net.connecting_invite")
	_refresh_buttons()


func _on_ready() -> void:
	_ready_on = not _ready_on
	_session.send_ready(_ready_on)
	_refresh_buttons()


func _on_back() -> void:
	_session.close()
	queue_free()


func _on_lobby(players: Array) -> void:
	var lines: PackedStringArray = PackedStringArray()
	for p: Variant in players:
		var d: Dictionary = p
		lines.append("%s %s" % [I18n.t("net.tag_ready") if bool(d.get("ready", false)) else I18n.t("net.tag_wait"), str(d.get("name", ""))])
	_players.text = I18n.t("net.players") % [players.size(), NetConfig.MAX_PLAYERS, NetConfig.MIN_START_READY] + "\n" + "\n".join(lines)


func _on_welcomed(pid: int) -> void:
	if _session.hosted_server == null:
		_status.text = I18n.t("net.joined") % pid
	_refresh_buttons()


func _on_rejected(reason: String) -> void:
	var shown: String = reason
	if _session.last_reject_key == NetProtocol.REJECT_CODE:
		shown = I18n.t("net.reject_code")
	elif _session.last_reject_key == NetProtocol.REJECT_RATE:
		shown = I18n.t("net.reject_rate")
	elif _session.last_reject_key == NetProtocol.REJECT_VERSION:
		shown = I18n.t("net.reject_version")
	_status.text = I18n.t("net.rejected") % shown
	_ready_on = false
	_refresh_buttons.call_deferred()


func _on_lost(reason: String) -> void:
	_status.text = I18n.t("net.lost") if reason == NetSession.LOST_MESSAGE else (I18n.t("net.unreachable") if reason == NetSession.UNREACHABLE_MESSAGE else reason)
	_ready_on = false
	_refresh_buttons.call_deferred()


func _on_server_results(_rows: Array) -> void:
	_status.text = I18n.t("net.race_done")


func _on_race_starting(info: Dictionary) -> void:
	## shortcut: a rejoin into a running race is unit tested only (no live kill-and-rejoin run with this client yet),
	## so this client refuses it and leaves the race; the server then holds the seat as a dropout (ONLINE_LAN.md)
	if bool(info.get("resume", false)):
		_session.call_deferred("close")
		_status.text = I18n.t("net.not_in_race")
		_ready_on = false
		_refresh_buttons.call_deferred()
		return
	var track: String = str(info.get("track", ""))
	if not NetConfig.track_usable(track):
		_session.call_deferred("close")  ## leaves the race (bye) instead of racing another road
		_status.text = I18n.t("net.track_missing") % track
		_ready_on = false
		_refresh_buttons.call_deferred()
		return
	var cfg := RaceConfig.new()
	cfg.net_hold_grid = true
	cfg.opponent_count = 0
	cfg.laps = int(info.get("laps", 1))
	cfg.track_scene = NetConfig.track_for(str(info.get("track", "")))  ## "" = development circuit, the same on every machine
	cfg.autopilot = false
	cfg.traffic_enabled = false
	cfg.event_id = "online_lan"
	call_deferred("_enter_race", cfg)


func _enter_race(cfg: RaceConfig) -> void:
	if _session.role != NetSession.ROLE_CLIENT or _session.race_info.is_empty():
		return  # Disconnect and START can arrive in the same poll.
	Router.goto(RACE_SCENE, {"config": cfg})
