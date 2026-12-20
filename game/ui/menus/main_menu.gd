class_name MainMenu
extends Control
## STREET EMPIRE main screen. The player's selected car stands in the 3D showroom (ui/showroom/showroom_stage.gd)
## and is the centrepiece; the UI frames it:
## - top: wordmark, then REP with the next real car unlock, cash and stars (opens the profile card);
## - left: navigation (CAREER, QUICK RACE, GARAGE, POLICE PURSUIT, RECORDS, ONLINE when enabled, SETTINGS, QUIT on desktop);
## - bottom left: district progress from real event stars (desktop; the career screen has it on phones);
## - bottom right: the featured event (next unfinished career event) and PLAY, which starts it through the loading screen;
## - bottom centre: the car's name and class; drag anywhere on the car to orbit it.
## Without a GPU scene (headless tests) the graphite MenuBackdrop shows instead. set_backdrop() still swaps in any
## 3D scene behind the UI. Keyboard, gamepad and touch reach every control through Godot's focus navigation.

const EVENT_SELECT_SCENE: String = "res://ui/menus/event_select.tscn"
const QUICK_HARD_STARS: int = 15  ## stars before QUICK RACE offers a level 3 race: a starter car loses there
const GARAGE_SCENE: String = "res://ui/garage/garage.tscn"
const SETTINGS_SCENE: String = "res://ui/menus/settings_menu.tscn"
const STORE_SCENE: String = "res://ui/menus/store_menu.tscn"
const RECORDS_SCENE: String = "res://ui/menus/records_screen.tscn"
const DISTRICT_MAP_SCENE: String = "res://ui/menus/district_map.tscn"
const PURSUIT_SELECT_SCENE: String = "res://race/pursuit/pursuit_select.tscn"
const ONBOARDING_SCENE: String = "res://ui/menus/onboarding.tscn"
const RACE_SCENE: String = "res://race/race_scene.tscn"
const CITY_SELECT_SCENE: String = "res://ui/menus/city_select.tscn"  ## world cities (CityCatalog)
const STAGE_SCRIPT: String = "res://ui/showroom/showroom_stage.gd"
const STAR_PIPS: Script = preload("res://ui/theme/star_pips.gd")
const ICON: Script = preload("res://ui/theme/ui_icon.gd")
const CAREER_SCREEN: Script = preload("res://ui/menus/event_select.gd")  ## one district rule for menu and career

const EDGE_PX: float = 88.0
const EDGE_Y_PX: float = 56.0
const NAV_H_PX: float = 88.0  ## nav row height on desktop too: the release made 88 px the menu touch target
const PLAY_H: float = 110.0  ## PLAY: the biggest button on the screen
const TILE_H: float = 140.0  ## picture tiles, base px (x1.5 on a phone: 210)
const TILE_PX: int = 30  ## tile caption, base px
const PHONE_CAR_GAP_FILL: float = 1.0  ## the car's width over the free span right of the entries (0.95 until 2026-12-14: the hero stood small)
## Hero car: framed in the span left of the tile column, running this share of the screen width behind the tiles' left
## edge (a hero shot that bleeds under the UI).
const PHONE_CAR_UNDER_CARD: float = 0.05
const HERO_FULL_ASPECT: float = 2.1  ## at and above this aspect the hero takes the full PHONE_CAR_GAP_FILL
const TOAST_HOLD_S: float = 1.6
const TOAST_FADE_S: float = 0.4
const INTRO_S: float = 0.45
const INTRO_STAGGER_S: float = 0.05
const INTRO_RISE_PX: float = 24.0
## Phone builds (MSTheme.phone, tablets too): the stage's 3D pixels may grow to at most this many times the count it
## rendered while the engine sized it in canvas units (2340x1080 x the lite 0.8 on a 2796x1290 phone). Physical pixels
## are 1.43x there, so that phone gets them in full; a 2732x2048 tablet would be 2.03x and is held at 1.5x through the
## 3D scale (the SubViewport keeps the window pixels: one resample, not two). 1.0 keeps every phone at the old count.
## Desktop is never held. Not measured on an iPhone yet: that measurement sets the final value.
const STAGE_PHONE_MAX_PIXEL_GROWTH: float = 1.5

## Off in headless runs (no GPU, and tests load the menu many times); captures and the game have a display.
static var showroom_enabled: bool = DisplayServer.get_name() != "headless"
## On a display the interface appears first and the showroom (studio, then car) is built over the next frames; headless
## tests build it inside _ready, where they look for it.
static var stage_async: bool = DisplayServer.get_name() != "headless"
const PARK_KEY: String = "menu_stage"  ## where a leaving menu hands its built showroom to the Router
const STAGE_FADE_S: float = 0.35

var nav: Callable = Router.goto  ## scene change; tests swap in a recorder so the runner scene stays
var stage: Node3D = null  ## the showroom (null without one, and until it is built)

var _backdrop: MenuBackdrop
var _stage_box: SubViewportContainer = null
var _stage_sig: String = ""  ## what the stage was built for (quality tier, preset, phone layout): a parked stage is reused only for the same
var _stage_pending: bool = false  ## the showroom is still being built (async): the orbit area is live, the car not yet shown
var _stage_base_scale: float = 1.0  ## the showroom profile's 3D scale for the stage (lite: capped at 0.8), before _fit_box adapts it to the window
var _holder: Control
var _orbit: Control
var _fg: Control
var _race_btn: Button  ## PLAY: starts the featured event (kept name: tests and focus rules refer to it)
var _career_btn: Button
var _quick_btn: Button  ## QUICK RACE: the next unwon ladder race (release wp/mainmenu), through the loading screen
var _garage_btn: Button
var _pursuit_btn: Button  ## police pursuit runs (the pursuit select screen)
var _records_btn: Button
var _settings_btn: Button
var _quit_btn: Button
var _online_btn: Button = null
var _profile_btn: Button
var _nav_btns: Array[Button] = []
var _featured_id: String = ""
var _f_caption: Label
var _f_name: Label
var _f_meta: Label
var _f_reward: Label
var _race_goals: Label
var _f_stars: Control
var _rep_val: Label
var _rep_next: Label
var _rep_bar: ProgressBar
var _cash_val: Label
var _stars_val: Label
var _car_name: BrandBadge
var _car_class: Label
var _hint: Label
var _version: Label
var _toast: Label
var _toast_tw: Tween = null
var _district_rows: Array = []  ## [district id, name label, count label, bar]
var _districts_title: Label
var _map_btn: Button  ## CITY MAP, on the district panel's title row (desktop; phones open the map from the career screen)
var _profile_card: Control = null
var _garage_art: TextureRect = null  ## selected car in the lightweight recovery menu
var _intro_items: Array[Control] = []
var _text_nodes: Array = []  ## [node, i18n key] pairs refreshed on language change


func _ready() -> void:
	if get_tree().current_scene == self and not GameState.is_onboarded():
		_maybe_onboard.call_deferred()  # The parent is still adding this scene during _ready.
		return
	MusicPlayer.get_instance().play_menu()
	theme = MSTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop = MenuBackdrop.new(0.2)
	add_child(_backdrop)
	var recovering: bool = MSTheme.phone and FlightLog.recover_menu
	var want_stage: bool = showroom_enabled and not recovering and ResourceLoader.exists(STAGE_SCRIPT)
	if recovering:
		_garage_art = TextureRect.new()
		_garage_art.name = "RecoveryCar"
		_garage_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_garage_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_garage_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_garage_art)
		_garage_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_garage_art.anchor_left = 0.22
		_garage_art.anchor_bottom = 0.88
	var build_later: bool = want_stage and stage_async and Router.parked_peek(PARK_KEY) == null  # a parked stage comes back at once
	if want_stage and not build_later:
		_build_stage()
	_holder = Control.new()
	_holder.name = "Backdrop3D"
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_build_scrims()
	_orbit = Control.new()
	_orbit.name = "OrbitArea"
	_orbit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_orbit.mouse_filter = Control.MOUSE_FILTER_STOP if want_stage else Control.MOUSE_FILTER_IGNORE
	_orbit.gui_input.connect(_on_orbit_input)
	add_child(_orbit)
	_build_foreground()
	Settings.changed.connect(_on_settings_changed)
	GameState.profile_changed.connect(_refresh_stats)
	resized.connect(_fit_3d)  # the canvas rect changed (another aspect)
	get_viewport().size_changed.connect(_fit_3d)  # the window pixels changed (the canvas rect may be the same)
	_refresh_text()
	_race_btn.grab_focus()
	_play_intro()
	_fit_car_gap.call_deferred()
	if build_later:
		_build_stage_later()
	# A lost online connection leaves its reason here once.
	var net: NetSession = get_tree().root.get_node_or_null(NetSession.NODE_NAME) as NetSession
	if net != null and net.last_message != "":
		_show_toast(NetLobbyMenu.disconnect_text(net.last_message))
		if net.last_message == NetSession.LOST_MESSAGE and not net.last_invite.is_empty():
			_on_online.call_deferred()
		net.last_message = ""
	call_deferred("_maybe_onboard")
	if get_tree().current_scene == self and not MSTheme.phone:
		Router.warm([GARAGE_SCENE, EVENT_SELECT_SCENE, DISTRICT_MAP_SCENE])  # read on threads while the menu idles


## A player who has not finished the first-launch flow goes there once, before the menu is used.
## Only the menu that is the running scene does this, so a menu loaded by a test or capture stays put.
func _maybe_onboard() -> void:
	while is_inside_tree() and get_tree().current_scene == self and not GameState.is_onboarded():
		if not Router._busy:
			nav.call(ONBOARDING_SCENE, {})
			return
		await get_tree().process_frame


func _unhandled_input(event: InputEvent) -> void:
	if _profile_card != null and event.is_action_pressed("ui_cancel"):
		_close_profile()
		get_viewport().set_input_as_handled()


# --- 3D showroom ---------------------------------------------------------------------------------

## Phones load the car through show_car only after the studio draws. Avoid overlapping mesh and shader work.
func _build_stage_later() -> void:
	_stage_pending = true
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_build_stage(true)
	_fit_car_gap()
	await get_tree().process_frame
	if not MSTheme.phone and is_inside_tree():
		# Router outlives this menu and consumes the request even if the player leaves.
		await Router.warm([CarCatalog.scene_path(CarCatalog.race_car_id())], 0.0)
	if not is_inside_tree() or stage == null:
		return
	stage.call("show_car", CarCatalog.race_car_id())
	if _profile_card != null or not _fg.visible:
		stage.call("set_obscured", true)
	_stage_pending = false
	_hint.visible = not MSTheme.phone  # _build_foreground ran before the stage existed
	if Settings.reduced_motion == "off":
		_stage_box.modulate.a = 1.0
		_backdrop.visible = false
	else:
		var tw: Tween = create_tween()
		tw.tween_property(_stage_box, "modulate:a", 1.0, STAGE_FADE_S)
		tw.tween_callback(func() -> void: _backdrop.visible = false)  # the backdrop shows under the fade, not black


## Called by the Router when this screen is left (the screen is black by then): the built showroom is kept for the next
## visit instead of freed, so coming back does not build the studio and the car again.
func park_3d() -> void:
	if _stage_box == null or stage == null or _stage_pending or _stage_box.get_parent() != self:
		return
	remove_child(_stage_box)
	_stage_box.modulate.a = 1.0  # the fade-in tween dies with this screen: a stage parked mid-fade must not stay see-through
	_stage_box.set_meta("sig", _stage_sig)
	Router.park(PARK_KEY, _stage_box)
	_stage_box = null
	stage = null


func _build_stage(defer_car: bool = false) -> void:
	var lite: bool = MSTheme.phone or Settings.get_preset_id() == "low"
	_stage_sig = "%s|%s|%s" % [lite, Settings.get_preset_id(), MSTheme.phone]
	var vp: SubViewport = null
	var parked: Node = Router.take_parked(PARK_KEY)
	if parked != null and str(parked.get_meta("sig", "")) == _stage_sig and parked.get_child_count() > 0:
		_stage_box = parked as SubViewportContainer
		vp = _stage_box.get_child(0) as SubViewport
		stage = vp.get_child(0) as Node3D
	elif parked != null:
		parked.free()
	var fresh: bool = stage == null
	if fresh:
		_stage_box = SubViewportContainer.new()
		_stage_box.name = "Showroom3D"
		_stage_box.stretch = true  # the SubViewport takes the box size; _fit_box() makes that the physical pixels
		_stage_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vp = SubViewport.new()
		vp.own_world_3d = true
		vp.handle_input_locally = false
		vp.audio_listener_enable_3d = false
	Settings.apply_showroom_to_viewport(vp)  # desktop Medium/High: native scale and MSAA 4x (Settings.SHOWROOM_MSAA)
	if lite:
		vp.scaling_3d_scale = minf(vp.scaling_3d_scale, 0.8)  # mobile fallback: 0.8 of the stage pixels, no mirror, no shadow
	_stage_base_scale = vp.scaling_3d_scale
	if fresh:
		_stage_box.add_child(vp)
	add_child(_stage_box)
	move_child(_stage_box, _backdrop.get_index() + 1)  # above the backdrop, under the scrims and the interface
	_fit_box(_stage_box)
	if defer_car:
		_stage_box.modulate.a = 0.0  # until the car stands there; the backdrop stays under it until the fade is done
	else:
		_backdrop.visible = false  # the showroom covers the screen: skip the full-screen shader pass under it
	if not fresh:
		stage.call("replay_intro")
		stage.call("show_car", CarCatalog.race_car_id())  # a no-op unless the paint, rims or car changed meanwhile
		return
	var script: Script = load(STAGE_SCRIPT) as Script
	stage = script.new("lite" if lite else "full") as Node3D
	stage.set("autoshow", not defer_car)  # deferred: the car comes a frame later, from a threaded load
	vp.add_child(stage)
	var fm: ShaderMaterial = stage.get("floor_material") as ShaderMaterial
	if fm != null:  # a worn concrete floor with a soft reflection, not a wet-black mirror full of light streaks
		fm.set_shader_parameter("concrete_gain", 0.20)
		fm.set_shader_parameter("roughness_base", 0.23)
		fm.set_shader_parameter("rough_var", 0.2)
		fm.set_shader_parameter("reflection_strength", 0.56)
		fm.set_shader_parameter("reflection_smear", 0.014)


## Pixel size of a 3D SubViewport that covers `canvas` units drawn at `px_per_unit` viewport pixels per unit: the
## physical pixels of that rect.
static func stage_pixel_size(canvas: Vector2, px_per_unit: Vector2) -> Vector2i:
	var want: Vector2 = canvas * px_per_unit
	return Vector2i(maxi(roundi(want.x), 2), maxi(roundi(want.y), 2))


## 3D scale of a stage of `px` pixels covering `canvas` units, from the profile's `base` scale:
## - fewer pixels than canvas units (a window under the 1080 canvas: iPhone SE 1334x750, XR 1792x828, a desktop at
##   1366x768): the scale rises so the 3D pixel count stays what it was while the stage was sized in canvas units, up
##   to native (1.0). At the base scale those screens rendered the car at 0.48 to 0.59 of the old pixels, softer than
##   before (review 2026-12-03);
## - a phone with more pixels than STAGE_PHONE_MAX_PIXEL_GROWTH allows: the scale falls so the 3D count is held there;
## - otherwise the base scale.
static func stage_3d_scale(base: float, canvas: Vector2, px: Vector2i, phone: bool) -> float:
	var growth: float = (float(px.x) * float(px.y)) / maxf(canvas.x * canvas.y, 1.0)
	if growth < 1.0:
		return minf(1.0, base / sqrt(maxf(growth, 0.01)))
	if phone and growth > STAGE_PHONE_MAX_PIXEL_GROWTH:
		return base * sqrt(STAGE_PHONE_MAX_PIXEL_GROWTH / growth)
	return base


## Canvas units of this menu -> pixels of the viewport it draws into (window pixels in the game: 1.0 on a 1920x1080
## window, 1.333 at 2560x1440, 2.0 at 4K, about 1.194 on a 2796x1290 phone).
func stage_px_per_unit() -> Vector2:
	return (get_viewport_transform() * get_global_transform()).get_scale()


## Renders a full-rect 3D box at the physical pixels of the rect it covers. A stretch SubViewportContainer sizes its
## SubViewport from its own size in canvas units (Godot 4.7.2 subviewport_container.cpp: set_size_force(get_size() /
## shrink)), which is 1920x1080 on every 16:9 window: the car was upscaled on a 1440p or 4K monitor next to sharp UI.
## So the box takes the pixel size and is scaled back by canvas / pixels: same rect on screen, one texel per pixel.
func _fit_box(box: SubViewportContainer) -> void:
	if not box.is_inside_tree() or size.x <= 0.0 or size.y <= 0.0:
		return
	var pxi: Vector2i = stage_pixel_size(size, stage_px_per_unit())
	var px: Vector2 = Vector2(pxi)
	box.position = Vector2.ZERO
	box.size = px
	box.scale = size / px
	if box == _stage_box and box.get_child_count() > 0 and box.get_child(0) is SubViewport:
		(box.get_child(0) as SubViewport).scaling_3d_scale = stage_3d_scale(_stage_base_scale, size, pxi, MSTheme.phone)


func _canvas_w() -> float:
	return get_viewport().get_visible_rect().size.x


## The car is the hero of the free span between the left safe edge and the tile column (it runs a little behind the
## tiles); the stage sizes its dolly and sideways shift from that span.
func _fit_car_gap() -> void:
	if stage == null or not is_instance_valid(stage) or size.x <= 0.0 or size.y <= 0.0:
		return
	var col: Control = _fg.get_node_or_null("NavCol") as Control
	if col == null:
		return
	var left: float = (col.position.x + col.size.x) / size.x - (0.12 if size.x / size.y >= 2.0 else (0.04 if MSTheme.phone else 0.0))  # the car may run a little behind the entries
	var right: float = 0.99 - PHONE_CAR_UNDER_CARD
	var fill: float = hero_fill(size.x / size.y) if MSTheme.phone else PHONE_CAR_GAP_FILL
	stage.call("fit_gap", left, hero_right(right), size.x / size.y, fill)


## Right edge (screen fraction) of the span the hero car is framed in: the tile column's left edge plus the share it
## may run behind the tiles.
static func hero_right(card_left: float) -> float:
	return minf(card_left + PHONE_CAR_UNDER_CARD, 0.98)


## Share of the hero span the car may fill: PHONE_CAR_GAP_FILL on a wide phone (19.5:9), less on a 16:9 screen
## (1334x750), where the full share pushed the nose past the left edge as the stage orbits.
static func hero_fill(aspect: float) -> float:
	return PHONE_CAR_GAP_FILL * clampf(aspect / HERO_FULL_ASPECT, 0.8, 1.0)  # squared: at 16:9 the nose still left the frame at the orbit's wide-yaw end


## Window or canvas size changed: the showroom and a set_backdrop() scene follow.
func _fit_3d() -> void:
	_fit_car_gap.call_deferred()
	if _stage_box != null:
		_fit_box(_stage_box)
	if _holder != null:
		for c: Node in _holder.get_children():
			if c is SubViewportContainer and not c.is_queued_for_deletion():
				_fit_box(c as SubViewportContainer)


func _on_orbit_input(event: InputEvent) -> void:
	if stage == null:
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null and mm.device == InputEvent.DEVICE_ID_EMULATION:
		return  # touch already arrives as InputEventScreenDrag: do not orbit twice
	if mm != null and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		stage.call("orbit_drag", mm.relative)
		return
	var sd: InputEventScreenDrag = event as InputEventScreenDrag
	if sd != null:
		stage.call("orbit_drag", sd.relative)
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and not mb.pressed:
		stage.call("orbit_release")


# --- build ---------------------------------------------------------------------------------------

## Shade the text at the edges while keeping the centre of the showroom clear.
func _build_scrims() -> void:
	for side: String in ["left", "right", "bottom", "top"]:
		var g := Gradient.new()
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 256
		gt.height = 256
		g.set_color(1, Color(MSTheme.GRAPHITE, 0.0))
		match side:
			"left":
				g.set_color(0, Color(MSTheme.GRAPHITE, 0.82))
				g.add_point(0.56, Color(MSTheme.GRAPHITE, 0.67))
				gt.fill_to = Vector2.RIGHT
			"right":
				g.set_color(0, Color(MSTheme.GRAPHITE, 0.72))
				gt.fill_from = Vector2.RIGHT
				gt.fill_to = Vector2.ZERO
			"bottom":
				g.set_color(0, Color(MSTheme.GRAPHITE, 0.78))
				gt.fill_from = Vector2.DOWN
				gt.fill_to = Vector2.ZERO
			"top":
				g.set_color(0, Color(MSTheme.GRAPHITE, 0.55))
				gt.fill_to = Vector2.DOWN
		var tr := TextureRect.new()
		tr.name = "Scrim_" + side
		tr.texture = gt
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		match side:
			"left":
				tr.anchor_right = 0.35
				tr.anchor_bottom = 1.0
			"right":
				tr.anchor_left = 0.5
				tr.anchor_right = 1.0
				tr.anchor_bottom = 1.0
			"bottom":
				tr.anchor_top = 0.57
				tr.anchor_right = 1.0
				tr.anchor_bottom = 1.0
			"top":
				tr.anchor_right = 1.0
				tr.anchor_bottom = 0.16
		add_child(tr)


## Layout (docs/ui/UI_SYSTEM.md, lead brief 2026-12-08): a slim top bar (wordmark, quiet links, the wallet), the car as
## the hero over the left two thirds, and on the right four picture tiles (career, quick race, garage, pursuit) above the
## featured event and PLAY, the biggest button on the screen.
func _build_foreground() -> void:
	var ins: Vector4 = MSTheme.safe_insets()
	var ex: float = ins.x + EDGE_PX
	var ey: float = ins.y + EDGE_Y_PX * 0.6
	var exr: float = ins.z + EDGE_PX
	var eyb: float = ins.w + EDGE_Y_PX
	_fg = Control.new()
	_fg.name = "Foreground"
	_fg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fg)

	# Top bar: wordmark, links, then the wallet on the right.
	var bar := HBoxContainer.new()
	bar.name = "TopBar"
	bar.anchor_right = 1.0
	bar.offset_left = ex
	bar.offset_right = -exr
	bar.offset_top = ey
	bar.custom_minimum_size = Vector2(0.0, MSTheme.button_h())
	bar.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_XS if MSTheme.phone else MSTheme.SP_M))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg.add_child(bar)
	_intro_items.append(bar)
	var logo := Logotype.new(0.5 if not MSTheme.phone else 0.44, false)
	logo.name = "Logo"
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(logo)
	var gap0 := Control.new()
	gap0.custom_minimum_size = Vector2(MSTheme.px(MSTheme.SP_L), 0.0)
	gap0.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap0.visible = not MSTheme.phone
	bar.add_child(gap0)
	var cities: Button = _link(bar, "menu.cities", _on_cities)
	cities.name = "Cities"
	cities.visible = CityCatalog.listed_ids().size() > 1  # one city: nothing to choose (release builds list Istanbul only)
	_records_btn = _link(bar, "menu.records", _on_records)
	_records_btn.visible = not MSTheme.phone  # phone: the profile card opens records; the bar must fit a 1920 canvas
	_settings_btn = _link(bar, "menu.settings", _on_settings)
	if NetConfig.is_enabled():  # Friend races are opt-in. Opening the lobby does not host a session.
		_online_btn = _link(bar, "net.menu_button", _on_online)
	if IAPService.store_visible() and not MSTheme.phone:
		_link(bar, "menu.store", _on_store)
	_quit_btn = _link(bar, "menu.quit", _on_quit)
	_quit_btn.visible = quit_allowed(OS.get_name()) and not MSTheme.phone  # the phone layout previews iOS: no QUIT there either
	var spring := Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spring)

	# Wallet: REP with its unlock bar, cash, stars, on one slim plate; the whole plate opens the profile card.
	var pstrip := PanelContainer.new()
	pstrip.name = "ProfileStrip"
	var psb: StyleBoxFlat = MSTheme.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	psb.content_margin_left = MSTheme.px(8 if MSTheme.phone else 22)
	psb.content_margin_right = MSTheme.px(8 if MSTheme.phone else 22)
	psb.content_margin_top = MSTheme.px(6)
	psb.content_margin_bottom = MSTheme.px(6)
	pstrip.add_theme_stylebox_override("panel", psb)
	pstrip.custom_minimum_size = Vector2(0.0, MSTheme.button_h())
	pstrip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(pstrip)
	_profile_btn = Button.new()
	_profile_btn.name = "ProfileButton"
	_profile_btn.focus_mode = Control.FOCUS_ALL
	var clear_sb: StyleBoxFlat = MSTheme.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0)
	_profile_btn.add_theme_stylebox_override("normal", clear_sb)
	_profile_btn.add_theme_stylebox_override("hover", MSTheme.box(MSTheme.tint(MSTheme.PEARL, 0.05), Color(0, 0, 0, 0), 0))
	_profile_btn.add_theme_stylebox_override("pressed", MSTheme.box(MSTheme.tint(MSTheme.PEARL, 0.09), Color(0, 0, 0, 0), 0))
	_profile_btn.custom_minimum_size = Vector2(0.0, MSTheme.button_h())
	_profile_btn.pressed.connect(func() -> void: UiSounds.click())
	_profile_btn.pressed.connect(open_profile)
	pstrip.add_child(_profile_btn)
	var strip := HBoxContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_constant_override("separation", MSTheme.px(26))
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	pstrip.add_child(strip)
	var rep_box: VBoxContainer = _stat_box(strip, "results.reward_rep")
	var rep_row := HBoxContainer.new()
	rep_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rep_row.add_theme_constant_override("separation", MSTheme.px(10))
	rep_box.add_child(rep_row)
	_rep_val = MSTheme.make_label("", "digits", MSTheme.px(24), MSTheme.PEARL)
	rep_row.add_child(_rep_val)
	var rep_side := VBoxContainer.new()
	rep_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rep_side.add_theme_constant_override("separation", 2)
	rep_side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rep_row.add_child(rep_side)
	_rep_next = MSTheme.make_label("", "tracked", MSTheme.px(12), MSTheme.STEEL)
	_rep_next.visible = not MSTheme.phone  # phone: the bar alone; the profile card spells out the next unlock
	rep_side.add_child(_rep_next)
	_rep_bar = ProgressBar.new()
	_rep_bar.show_percentage = false
	_rep_bar.custom_minimum_size = Vector2(MSTheme.px(90), 4.0)
	_rep_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rep_bar.max_value = 1.0
	_rep_bar.step = 0.0
	var rep_fill: StyleBoxFlat = MSTheme.card(MSTheme.PEARL, Color(0, 0, 0, 0), 0)
	rep_fill.content_margin_top = 2.0
	rep_fill.content_margin_bottom = 2.0
	_rep_bar.add_theme_stylebox_override("fill", rep_fill)  # red is kept for PLAY
	rep_side.add_child(_rep_bar)
	_stat_divider(strip)
	var cash_box: VBoxContainer = _stat_box(strip, "results.reward_cash")
	_cash_val = MSTheme.make_label("", "digits", MSTheme.px(24), MSTheme.GOLD)
	cash_box.add_child(_cash_val)
	_stat_divider(strip)
	var stars_box: VBoxContainer = _stat_box(strip, "results.reward_stars")
	_stars_val = MSTheme.make_label("", "digits", MSTheme.px(24), MSTheme.PEARL)
	stars_box.add_child(_stars_val)

	# Right column: the four tiles, then the featured event and PLAY at the bottom.
	var col_w: float = right_col_w(_canvas_w())
	var col := VBoxContainer.new()
	col.name = "RightCol"
	col.anchor_left = 1.0
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = -exr - col_w
	col.offset_right = -exr
	col.offset_top = ey + MSTheme.button_h() + MSTheme.px(MSTheme.SP_M)
	col.offset_bottom = -eyb
	col.add_theme_constant_override("separation", MSTheme.px(MSTheme.SP_S))
	_fg.add_child(col)
	if IAPService.store_visible() and MSTheme.phone:  # under the wallet: the top bar is full on a phone (it must fit a 1920 canvas)
		var store: Button = _link(col, "menu.store", _on_store)
		store.size_flags_horizontal = Control.SIZE_SHRINK_END
		store.add_theme_color_override("font_color", MSTheme.GOLD)
		store.add_theme_stylebox_override("normal", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE_2, 0.9), MSTheme.GOLD, 4))
	var grid := VBoxContainer.new()  # the nav list: icon + display type + a hairline, no picture tiles crowding the car
	grid.name = "Menu"
	grid.add_theme_constant_override("separation", 0)
	var nav := VBoxContainer.new()  # V2: the entries live on the left edge, the car is the hero between them and the PLAY column
	nav.name = "NavCol"
	nav.anchor_top = 0.0
	nav.offset_left = ins.x + EDGE_PX
	nav.offset_right = nav.offset_left + MSTheme.px(380)
	nav.offset_top = ey + MSTheme.button_h() + MSTheme.px(MSTheme.SP_M if MSTheme.phone else MSTheme.SP_L)
	nav.offset_bottom = nav.offset_top + MSTheme.button_h() * 4.0 + 8.0
	_fg.add_child(nav)
	nav.add_child(grid)
	_race_goals = MSTheme.make_label("", "bold", MSTheme.px(18), MSTheme.PEARL)
	_race_goals.add_theme_constant_override("outline_size", MSTheme.HUD_OUTLINE_PX)
	_race_goals.add_theme_stylebox_override("normal", MSTheme.edged(MSTheme.tint(MSTheme.GRAPHITE, 0.82), MSTheme.GO, MSTheme.px(4)))
	_fg.add_child(_race_goals)
	_race_goals.position = Vector2(nav.offset_left, nav.offset_top + 4.0 * maxf(MSTheme.button_h(), NAV_H_PX) + 4.0)
	_race_goals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile_h: float = maxf(MSTheme.button_h(), NAV_H_PX)
	_career_btn = _tile(grid, "menu.career", "career", _on_career, tile_h)
	_quick_btn = _tile(grid, "menu.quick_race", "quick", _on_quick_race, tile_h)
	_garage_btn = _tile(grid, "menu.garage", "garage", _on_garage, tile_h)
	_pursuit_btn = _tile(grid, "menu.pursuit", "police", _on_pursuit, tile_h)
	for b: Button in [_career_btn, _quick_btn, _garage_btn, _pursuit_btn]:
		_intro_items.append(b)
	var spring2 := Control.new()
	spring2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spring2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spring2)

	var card := VBoxContainer.new()  # the featured event, read straight off the scrim: no card around it
	card.name = "Featured"
	card.add_theme_constant_override("separation", MSTheme.px(4))
	col.add_child(card)
	_intro_items.append(card)
	var cap_row := HBoxContainer.new()  # kept for the caption text; UI_SYSTEM has no kicker over a heading
	cap_row.visible = false
	cap_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f_caption = MSTheme.make_label("", "tracked", MSTheme.px(15), MSTheme.ACCENT)
	cap_row.add_child(_f_caption)
	card.add_child(cap_row)
	_f_name = MSTheme.make_label("", "display", MSTheme.px(38), MSTheme.PEARL, true, true)  # one line, shrunk to the column: two lines grew up over the car
	_f_name.name = "FeaturedName"
	_f_name.clip_text = true
	_f_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_f_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT  # right-aligned: clear of the car's front wheel
	card.add_child(_f_name)
	_f_meta = MSTheme.make_label("", "bold", MSTheme.px(18), MSTheme.TITANIUM, true)  # untracked: the line fits the column on a 16:9 phone too
	_f_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_f_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_f_meta.max_lines_visible = 2
	_f_meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	card.add_child(_f_meta)
	var rew := HBoxContainer.new()
	rew.add_theme_constant_override("separation", MSTheme.px(16))
	rew.alignment = BoxContainer.ALIGNMENT_END
	card.add_child(rew)
	_f_stars = STAR_PIPS.new(float(MSTheme.px(18))) as Control
	_f_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rew.add_child(_f_stars)
	_f_reward = MSTheme.make_label("", "digits", MSTheme.px(20), MSTheme.CURRENCY, true)
	_f_reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rew.add_child(_f_reward)
	_race_btn = Button.new()
	_race_btn.name = "Play"
	_race_btn.theme_type_variation = &"PrimaryButton"
	_race_btn.custom_minimum_size = Vector2(0.0, maxf(MSTheme.px(PLAY_H) * 0.9, MSTheme.button_h() * 1.15))
	_race_btn.add_theme_font_override("font", MSTheme.font("slant"))
	_race_btn.add_theme_font_size_override("font_size", MSTheme.px(52))
	_race_btn.pressed.connect(func() -> void: UiSounds.click())
	_race_btn.pressed.connect(_on_play)
	MSTheme.press_feedback(_race_btn)
	col.add_child(_race_btn)
	_intro_items.append(_race_btn)
	_text_nodes.append([_race_btn, "menu.race"])

	# Desktop district progress lived bottom left; the career screen and its map carry it now. Built hidden so the
	# stats refresh keeps one code path.
	var dist := VBoxContainer.new()
	dist.name = "Districts"
	dist.visible = false
	dist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg.add_child(dist)
	_districts_title = MSTheme.make_label("", "tracked", 15, MSTheme.STEEL)
	dist.add_child(_districts_title)
	_map_btn = Button.new()
	_map_btn.name = "CityMap"
	_map_btn.pressed.connect(_on_map)
	dist.add_child(_map_btn)
	_text_nodes.append([_map_btn, "menu.empire"])
	for d: int in CAREER_SCREEN.DISTRICT_COUNT:
		var nm: Label = Label.new()
		var cnt: Label = Label.new()
		var pb := ProgressBar.new()
		dist.add_child(nm)
		dist.add_child(cnt)
		dist.add_child(pb)
		_district_rows.append([d, nm, cnt, pb])

	# Bottom left: the car's name under the hero, big; maker above, class under it.
	var plate := VBoxContainer.new()
	plate.name = "CarPlate"
	plate.add_theme_constant_override("separation", 0)
	plate.anchor_top = 1.0
	plate.anchor_bottom = 1.0
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.offset_left = ex
	plate.offset_bottom = -(ins.w + EDGE_Y_PX * 0.5) if MSTheme.phone else -eyb
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg.add_child(plate)
	_intro_items.append(plate)
	_car_class = MSTheme.make_label("", "tracked", MSTheme.px(18), MSTheme.TITANIUM, true)
	_car_name = BrandBadge.new(MSTheme.px(MSTheme.TYPE_DISPLAY), MSTheme.px(15), MSTheme.px(22), false)
	plate.add_child(_car_name)
	_car_name.model_label().clip_text = false  # the hero name is never cut
	_car_name.model_label().add_theme_font_override("font", MSTheme.elegant(MSTheme.px(7)))  # owner target: wide-tracked light name
	_car_name.model_label().add_theme_constant_override("outline_size", MSTheme.HUD_OUTLINE_PX)
	plate.add_child(_car_class)
	_hint = MSTheme.make_label("", "tracked", MSTheme.px(13), MSTheme.STEEL)
	_hint.visible = stage != null and not MSTheme.phone  # phone: dragging the car is discovered by touch
	plate.add_child(_hint)

	_version = MSTheme.make_label("", "body", 12, MSTheme.tint(MSTheme.STEEL, 0.55))  # the quiet corner under PLAY
	_version.name = "Version"
	_version.anchor_left = 1.0
	_version.anchor_right = 1.0
	_version.anchor_top = 1.0
	_version.anchor_bottom = 1.0
	_version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_version.offset_left = -exr
	_version.offset_right = -exr
	_version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_version.offset_bottom = -(ins.w + 8.0)
	_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg.add_child(_version)

	_toast = MSTheme.make_label("", "bold", MSTheme.px(22), MSTheme.PEARL, true)
	_toast.name = "Toast"
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_top = ey + MSTheme.button_h() * 1.6
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg.add_child(_toast)

	# Focus: tiles reach PLAY downward, the top bar upward.
	for b: Button in [_pursuit_btn, _garage_btn]:
		b.focus_neighbor_bottom = _race_btn.get_path()
	_race_btn.focus_neighbor_top = _garage_btn.get_path()
	_race_btn.focus_neighbor_left = _career_btn.get_path()
	_profile_btn.focus_neighbor_bottom = _career_btn.get_path()


## Width of the right column for a canvas `w` units wide: about a third, never narrower than two 44 pt tiles with labels.
static func right_col_w(w: float) -> float:
	return clampf(w * 0.34, 620.0, 820.0) if MSTheme.phone else clampf(w * 0.3, 520.0, 640.0)


func _stat_box(parent: Container, cap_key: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cap: Label = MSTheme.make_label("", "tracked", MSTheme.px(12), MSTheme.STEEL)
	box.add_child(cap)
	_text_nodes.append([cap, cap_key])
	parent.add_child(box)
	return box


## Hairline between two wallet stats.
func _stat_divider(parent: Container) -> void:
	var d := ColorRect.new()
	d.color = MSTheme.tint(MSTheme.TITANIUM, 0.22)
	d.custom_minimum_size = Vector2(1.0, MSTheme.px(30))
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(d)


## Quiet top-bar link (CITIES, RECORDS, SETTINGS, QUIT): ghost button, 44 pt tall.
func _link(parent: Container, key: String, handler: Callable) -> Button:
	var b := Button.new()
	b.name = key.get_slice(".", 1).capitalize().replace(" ", "")
	b.theme_type_variation = &"GhostButton"
	b.custom_minimum_size = Vector2(0.0, maxf(NAV_H_PX, MSTheme.button_h()))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", MSTheme.font("tracked"))
	b.add_theme_font_size_override("font_size", MSTheme.px(21))  # R4-UI-10: 17 px grey links were lost beside the wallet
	b.add_theme_color_override("font_color", MSTheme.PEARL)
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	MSTheme.press_feedback(b)
	parent.add_child(b)
	_nav_btns.append(b)
	_text_nodes.append([b, key])
	return b


## Nav row: a line icon, the label in the leaning display face, a hairline under it. No plate, no picture: the car and the
## city behind the menu are the picture. Hover and press wash the row; the focus ring comes from the theme.
func _tile(parent: Container, key: String, icon: String, handler: Callable, h: float) -> Button:
	var b := Button.new()
	b.name = key.get_slice(".", 1).capitalize().replace(" ", "")
	b.theme_type_variation = &"GhostButton"
	b.custom_minimum_size = Vector2(0.0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.icon = ICON.texture(icon, MSTheme.px(30), MSTheme.ACCENT)
	b.expand_icon = false
	b.add_theme_constant_override("h_separation", MSTheme.px(20))
	b.add_theme_font_override("font", MSTheme.font("slant"))
	b.add_theme_font_size_override("font_size", MSTheme.px(34))
	b.add_theme_color_override("font_outline_color", MSTheme.OUTLINE)
	b.add_theme_constant_override("outline_size", MSTheme.HUD_OUTLINE_PX)
	for st: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, MSTheme.PEARL)
	for st: String in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st, "GhostButton").duplicate() as StyleBoxFlat
		sb.corner_radius_top_right = 0
		sb.corner_radius_bottom_left = 0
		sb.content_margin_left = MSTheme.px(10)
		if st == "normal":
			sb.bg_color = Color.TRANSPARENT
			sb.border_color = Color.TRANSPARENT
		else:
			sb.bg_color = MSTheme.tint(MSTheme.GRAPHITE_3, 0.93)
			sb.border_color = MSTheme.ACCENT
			sb.set_border_width_all(0)
			sb.border_width_left = MSTheme.px(4)
		b.add_theme_stylebox_override(st, sb)
	var rule := ColorRect.new()
	rule.color = MSTheme.tint(MSTheme.PEARL, 0.14)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.anchor_right = 1.0
	rule.anchor_top = 1.0
	rule.anchor_bottom = 1.0
	rule.offset_top = -1.0
	b.add_child(rule)
	b.resized.connect(_fit_nav)
	b.pressed.connect(func() -> void: UiSounds.click())
	b.pressed.connect(handler)
	MSTheme.press_feedback(b)
	parent.add_child(b)
	_nav_btns.append(b)
	_text_nodes.append([b, key])
	return b


## The four nav entries share one size, stepped down until the longest (PERSECUCIÓN POLICIAL) fits its row, so it
## never runs on over the car and the list keeps one typographic size.
func _fit_nav() -> void:
	var base: int = MSTheme.px(34)
	var px: int = base
	for b: Button in [_career_btn, _quick_btn, _garage_btn, _pursuit_btn]:
		if b == null or b.size.x <= 0.0:
			continue
		var font: Font = b.get_theme_font("font")
		var avail: float = b.size.x - float(MSTheme.px(30 + 20 + 10 + 8))  # icon, gap, left margin, air
		var own: int = base
		while own > int(base * 0.6) and font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, own).x > avail:
			own -= 1
		px = mini(px, own)
	for b: Button in [_career_btn, _quick_btn, _garage_btn, _pursuit_btn]:
		if b != null:
			b.add_theme_font_size_override("font_size", px)


## Elements fade in and rise, staggered. Runs one frame late so anchored panels have their final size and position.
func _play_intro() -> void:
	var still: bool = Settings.reduced_motion == "off"  # reduced motion: items appear at once, in place
	for c: Control in _intro_items:
		c.modulate.a = 1.0 if still else 0.0
	if still or not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	for i: int in _intro_items.size():
		var c: Control = _intro_items[i]
		if not is_instance_valid(c):
			continue
		var tw: Tween = create_tween()
		tw.tween_interval(INTRO_STAGGER_S * float(i))
		tw.tween_property(c, "modulate:a", 1.0, INTRO_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if c.get_parent() is Container or Settings.reduced_motion == "low":
			continue  # a container child cannot move on its own; low reduced motion fades without the rise
		var y0: float = c.position.y
		c.position.y = y0 + INTRO_RISE_PX
		tw.parallel().tween_property(c, "position:y", y0, INTRO_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Replaces the showroom / backdrop with a 3D scene rendered through a SubViewport behind the UI.
func set_backdrop(node: Node) -> void:
	for c: Node in _holder.get_children():
		c.queue_free()
	if node == null:
		_backdrop.visible = _stage_box == null  # no shader pass under the opaque showroom
		if _stage_box != null:
			_stage_box.visible = true
		return
	_backdrop.visible = false
	if _stage_box != null:
		_stage_box.visible = false
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	var container := SubViewportContainer.new()
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.handle_input_locally = false
	container.add_child(vp)
	_holder.add_child(container)
	_fit_box(container)  # physical pixels, as the showroom
	vp.add_child(node)


# --- data ----------------------------------------------------------------------------------------

## The next career event to play: the one the career screen marks NEXT (a passed race used to come back here until it had
## three stars); when the ladder is done, the first unlocked ladder event without three stars; else the first unlocked open
## event without three stars; else the last unlocked event. "" only with an empty catalog.
static func featured_event_id() -> String:
	var next: int = CAREER_SCREEN.next_career_index()
	if next >= 0:
		return EventCatalog.id_at(next)
	var last: String = ""
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if not GameState.is_event_unlocked(id):
			continue
		last = id
		if not EventCatalog.is_open(id) and GameState.event_stars(id) < GameState.MAX_STARS:
			return id
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if EventCatalog.is_open(id) and GameState.event_stars(id) < GameState.MAX_STARS:
			return id
	return last


## Place of an event for its caption (the career screen groups pursuit events apart; the place stays geographic).
static func place_of(id: String) -> String:
	return str(EventCatalog.find(id).get("place", "ortakoy"))


## {district index (career screen order): [stars earned, stars possible]} over every event.
static func district_progress() -> Dictionary:
	var out: Dictionary = {}
	for d: int in CAREER_SCREEN.DISTRICT_COUNT:
		out[d] = [0, 0]
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var d: int = CAREER_SCREEN.district_of(id)
		out[d][0] += GameState.event_stars(id)
		out[d][1] += GameState.MAX_STARS
	return out


## [rep of the previous unlock, rep of the next unlock, car id of the next unlock]; next is -1 when all are open.
static func rep_window(rep: int) -> Array:
	var prev: int = 0
	var next: int = -1
	var next_id: String = ""
	for id: String in CarCatalog.available_ids():
		var need: int = CarCatalog.rep_needed(id)
		if need <= rep:
			prev = maxi(prev, need)
		elif next < 0 or need < next:
			next = need
			next_id = id
	return [prev, next, next_id]


func _event_meta(id: String) -> String:
	var ev: Dictionary = EventCatalog.find(id)
	var parts: Array[String] = []
	parts.append(I18n.t("place." + place_of(id)))
	parts.append(I18n.t("tod." + str(ev.get("tod", "night"))))
	var mode: String = EventCatalog.mode_of(id)
	if bool(ev.get("pursuit", false)):
		parts.append(I18n.t("menu.mode_pursuit"))
	elif mode == RaceConfig.MODE_DRIFT:
		parts.append(I18n.t("mode.drift"))
	elif mode == RaceConfig.MODE_ELIMINATION:
		parts.append(I18n.t("mode.elimination"))
	elif EventCatalog.is_time_event(id):
		parts.append(I18n.t("menu.mode_time_trial"))
	if mode != RaceConfig.MODE_DRIFT:
		var laps: int = int(ev.get("laps", 1))
		if laps > 1:  # one lap goes without saying; with it the line wrapped on a 16:9 phone
			parts.append("%d %s" % [laps, I18n.t("event.laps")])
	var rivals: int = (ev.get("skills", []) as Array).size()
	if rivals > 0:
		parts.append("%d %s" % [rivals, I18n.t("event.rivals")])
	return " · ".join(parts)


func _money(v: int) -> String:
	return RaceHUD.money(v)


func _refresh_text() -> void:
	for pair: Array in _text_nodes:
		var n: Object = pair[0]
		if n is Button:
			(n as Button).text = I18n.t(pair[1])
		elif n is Label:
			(n as Label).text = I18n.t(pair[1])
	_hint.text = I18n.t("menu.drag_hint")
	_fit_nav()
	_districts_title.text = I18n.t("menu.districts")
	_version.text = I18n.t("menu.version") % str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	_version.text += BuildInfo.suffix(BuildInfo.tag(), Settings.perf_card_allowed())
	_refresh_stats()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_refresh_goals()


func _refresh_goals() -> void:
	var goals := GameState.race_goals()
	var daily := I18n.t("menu.daily_done") if goals.daily_done else I18n.t("menu.daily_race") % _money(goals.daily_cash)
	var weekly := I18n.t("menu.week_days") % [goals.weekly_days, goals.weekly_target]
	_race_goals.text = daily + "\n" + weekly + ("  ✓" if goals.weekly_done else "  +" + _money(goals.weekly_cash))


func _refresh_stats() -> void:
	_refresh_goals()
	var rep: int = GameState.get_rep()
	_rep_val.text = RaceHUD.group_int(rep)
	var w: Array = rep_window(rep)
	if int(w[1]) < 0:
		_rep_next.text = I18n.t("menu.all_unlocked")
		_rep_bar.value = 1.0
	else:
		_rep_next.text = I18n.t("menu.next_unlock") % RaceHUD.group_int(int(w[1]))
		_rep_bar.value = clampf(float(rep - int(w[0])) / float(maxi(int(w[1]) - int(w[0]), 1)), 0.0, 1.0)
	_cash_val.text = _money(GameState.get_cash())
	_stars_val.text = "%d / %d" % [GameState.total_stars(), EventCatalog.count() * GameState.MAX_STARS]
	var prog: Dictionary = district_progress()
	var earned: int = 0
	var possible: int = 0
	for row: Array in _district_rows:
		var p: Array = prog.get(row[0], [0, 0])
		(row[1] as Label).text = I18n.t(CAREER_SCREEN.DISTRICT_KEYS[int(row[0])])
		(row[2] as Label).text = "%d / %d" % [int(p[0]), int(p[1])]
		(row[3] as ProgressBar).value = float(p[0]) / float(maxi(int(p[1]), 1))
		earned += int(p[0])
		possible += int(p[1])
	_districts_title.text = I18n.t("menu.districts") + "  ·  " + (I18n.t("menu.career_pct") % roundi(100.0 * float(earned) / float(maxi(possible, 1))))
	_featured_id = featured_event_id()
	var has_event: bool = _featured_id != ""
	_race_btn.disabled = not has_event
	if has_event:
		_f_caption.text = I18n.t("menu.featured")
		_f_name.text = I18n.t(EventCatalog.name_key(_featured_id))
		_f_meta.text = _event_meta(_featured_id)
		_f_stars.call("set_earned", GameState.event_stars(_featured_id))
		var rw: Dictionary = EventCatalog.win_rewards(_featured_id)
		_f_reward.text = "+%s   +%s %s" % [_money(int(rw["cash"])), RaceHUD.group_int(int(rw["rep"])), I18n.t("results.reward_rep")]
	var car_id: String = CarCatalog.race_car_id()
	_car_name.set_car(car_id)
	(_car_name.find_child("Emblem", true, false) as Control).visible = false  # no red maker blob beside the name
	if _garage_art != null:
		var thumb: String = GarageHud.THUMB_DIR + car_id + ".png"
		_garage_art.texture = load(thumb) as Texture2D if ResourceLoader.exists(thumb) else null
		_garage_art.modulate = GarageHud._paint_tint(BrandPaint.for_car(car_id)) if GameState.has_chosen_paint(car_id) else Color.WHITE
	_car_class.text = GarageText.t("garage.class_heritage" if CarCatalog.is_heritage(car_id) else "garage.class_" + CarCatalog.class_id(car_id))
	if stage != null and not _stage_pending:
		stage.call("show_car", car_id)  # the stage keeps a car that already stands there in the same look
	if _profile_card != null:
		_fill_profile()


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GENERAL:
		_refresh_text()


# --- profile card --------------------------------------------------------------------------------

## Real numbers only: rep, cash, stars, cars owned, events finished, events with three stars.
func open_profile() -> void:
	if _profile_card != null:
		return
	var shade := ColorRect.new()
	shade.name = "Profile"
	shade.color = Color(0.0, 0.0, 0.0, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	_profile_card = shade
	var panel := PanelContainer.new()
	var sb: StyleBoxFlat = MSTheme.box(MSTheme.GRAPHITE_2, MSTheme.tint(MSTheme.TITANIUM, 0.2))
	sb.border_width_top = 3
	sb.border_color = MSTheme.ACCENT
	sb.content_margin_left = MSTheme.px(40)
	sb.content_margin_right = MSTheme.px(40)
	sb.content_margin_top = MSTheme.px(32)
	sb.content_margin_bottom = MSTheme.px(32)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(MSTheme.px(640), 0.0)
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.name = "Rows"
	col.add_theme_constant_override("separation", MSTheme.px(14))
	panel.add_child(col)
	var title: Label = MSTheme.make_label(I18n.t("menu.profile"), "display", MSTheme.px(48), MSTheme.PEARL)
	if IAPService.has_vip():
		title.text += "   ★ " + I18n.t("store.vip_badge")
		title.add_theme_color_override("font_color", MSTheme.GOLD)
	col.add_child(title)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", MSTheme.px(48))
	grid.add_theme_constant_override("v_separation", MSTheme.px(12))
	col.add_child(grid)
	var close := Button.new()
	close.name = "Close"
	close.text = I18n.t("menu.close")
	close.custom_minimum_size = Vector2(0.0, MSTheme.button_h())
	close.pressed.connect(_close_profile)
	col.add_child(close)
	var rec := Button.new()
	rec.name = "OpenRecords"
	rec.text = I18n.t("menu.records")
	rec.custom_minimum_size = Vector2(0.0, MSTheme.button_h())
	rec.pressed.connect(_on_records)
	col.add_child(rec)
	close.focus_neighbor_top = rec.get_path()
	close.focus_neighbor_bottom = rec.get_path()
	rec.focus_neighbor_top = close.get_path()
	rec.focus_neighbor_bottom = close.get_path()
	for b: Button in [close, rec]:
		b.focus_neighbor_left = b.get_path()
		b.focus_neighbor_right = b.get_path()
	_set_background_focus(false)
	_fill_profile()
	close.grab_focus()


## While the profile card is open, nothing behind it can take keyboard or gamepad focus.
func _set_background_focus(on: bool) -> void:
	if stage != null:
		stage.call("set_obscured", not on)
	var btns: Array[Button] = _nav_btns.duplicate()
	btns.append_array([_race_btn, _profile_btn, _map_btn])
	for b: Button in btns:
		b.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE


func _fill_profile() -> void:
	var grid: GridContainer = _profile_card.find_child("Grid", true, false) as GridContainer
	for c: Node in grid.get_children():
		c.queue_free()
	var owned: int = 0
	var cars: Array[String] = CarCatalog.available_ids()
	for id: String in cars:
		if GameState.has_car(id):
			owned += 1
	var finished: int = 0
	var perfect: int = 0
	for i: int in EventCatalog.count():
		var s: int = GameState.event_stars(EventCatalog.id_at(i))
		finished += 1 if s > 0 else 0
		perfect += 1 if s >= GameState.MAX_STARS else 0
	var rows: Array = [
		["menu.level", "%d  ·  %s XP" % [GameState.get_level(), RaceHUD.group_int(GameState.get_xp())]],
		["menu.districts_owned", "%d / %d" % [GameState.owned_districts().size(), DistrictCatalog.count()]],
		["results.reward_rep", RaceHUD.group_int(GameState.get_rep())],
		["results.reward_cash", _money(GameState.get_cash())],
		["results.reward_stars", "%d / %d" % [GameState.total_stars(), EventCatalog.count() * GameState.MAX_STARS]],
		["menu.cars_owned", "%d / %d" % [owned, cars.size()]],
		["menu.events_done", "%d / %d" % [finished, EventCatalog.count()]],
		["menu.events_perfect", "%d" % perfect],
	]
	for r: Array in rows:
		grid.add_child(MSTheme.make_label(I18n.t(r[0]), "tracked", MSTheme.px(16), MSTheme.STEEL))
		grid.add_child(MSTheme.make_label(str(r[1]), "digits", MSTheme.px(26), MSTheme.PEARL))


func _close_profile() -> void:
	if _profile_card != null:
		_profile_card.queue_free()
		_profile_card = null
		_set_background_focus(true)
		_profile_btn.grab_focus()


# --- actions -------------------------------------------------------------------------------------

## PLAY: the featured event's RaceConfig straight to the race scene (same hand-off as the career screen's START).
func _on_play() -> void:
	if _featured_id == "" or not GameState.is_event_unlocked(_featured_id):
		_open(EVENT_SELECT_SCENE)
		return
	nav.call(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, {RaceScene.CONFIG_PARAM: EventCatalog.config_for(_featured_id)}))


## QUICK RACE: a race on another street than PLAY's (quick_race_id), straight to the loading card.
func _on_quick_race() -> void:
	var id: String = quick_race_id()
	var cfg: RaceConfig = EventCatalog.config_for(id) if id != "" else null
	if cfg == null:
		_show_toast(I18n.t("menu.coming_soon"))
		return
	nav.call(LoadingScreen.SCENE, LoadingScreen.params_for(RACE_SCENE, {RaceScene.CONFIG_PARAM: cfg}))


## Id of the race QUICK RACE starts, or "" when none is unlocked: the open race with the fewest stars on another track than
## the featured one (2026-12-14: it was the featured race itself). Level 3 and up wait for QUICK_HARD_STARS stars.
## Without such a race, the first unlocked ladder race not yet won. Pursuit runs are skipped.
static func quick_race_id() -> String:
	var featured_track: String = str(EventCatalog.find(featured_event_id()).get("track", ""))
	var best: String = ""
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		var ev: Dictionary = EventCatalog.find(id)
		if not EventCatalog.is_open(id) or not GameState.is_event_unlocked(id) or EventCatalog.is_pursuit(id) or EventCatalog.mode_of(id) != RaceConfig.MODE_RACE:
			continue
		if (ev["skills"] as Array).is_empty() or str(ev.get("track", "")) == featured_track:
			continue
		if int(ev.get("level", 1)) >= 3 and GameState.total_stars() < QUICK_HARD_STARS:
			continue
		if best == "" or GameState.event_stars(id) < GameState.event_stars(best):
			best = id
	if best != "":
		return best
	var fallback: String = ""
	for i: int in EventCatalog.count():
		var id: String = EventCatalog.id_at(i)
		if EventCatalog.is_open(id) or not GameState.is_event_unlocked(id):
			continue
		if bool(EventCatalog.find(id).get("pursuit", false)):
			continue
		if GameState.event_stars(id) == 0:
			return id
		if fallback == "":
			fallback = id
	return fallback


func _on_career() -> void:
	_open(EVENT_SELECT_SCENE)


func _on_cities() -> void:
	_open(CITY_SELECT_SCENE)


func _on_garage() -> void:
	_open(GARAGE_SCENE)


## Police pursuit runs: the select screen lists the open pursuit runs.
func _on_pursuit() -> void:
	_open(PURSUIT_SELECT_SCENE)


func _on_online() -> void:
	var lobby := NetLobbyMenu.new()
	lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fg.hide()
	_set_background_focus(false)
	if _stage_box != null:
		_stage_box.hide()
	lobby.tree_exiting.connect(func() -> void:
		if is_inside_tree() and not Router._busy:
			_fg.show()
			_set_background_focus(true)
			if _stage_box != null:
				_stage_box.show()
			if _online_btn != null:
				_online_btn.grab_focus())
	add_child(lobby)


func _on_store() -> void:
	_open(STORE_SCENE)


func _on_settings() -> void:
	_open(SETTINGS_SCENE)


func _on_records() -> void:
	_open(RECORDS_SCENE)


func _on_map() -> void:
	_open(DISTRICT_MAP_SCENE)


## QUIT only on desktop: App Review rejects an iOS app that quits itself, and mobile apps have no quit.
static func quit_allowed(os_name: String) -> bool:
	return not (os_name in ["iOS", "Android"])


func _on_quit() -> void:
	var tree := get_tree()
	var music := MusicPlayer.get_instance()
	if music != null and music.is_inside_tree():
		await music.release()
	tree.quit()


## Opens a scene through Router when it exists. Missing scenes show a short toast instead.
func _open(path: String) -> void:
	if ResourceLoader.exists(path):
		nav.call(path, {})
	else:
		_show_toast(I18n.t("menu.coming_soon"))


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_interval(TOAST_HOLD_S)
	_toast_tw.tween_property(_toast, "modulate:a", 0.0, TOAST_FADE_S)
	_toast_tw.tween_callback(func() -> void: _toast.visible = false)
