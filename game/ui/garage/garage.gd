extends Node3D
## Interactive 3D garage, STREET EMPIRE showroom: the same graphite studio as the main menu (ShowroomStage.build_studio:
## glossy mirror floor, overhead strips, red wash, fill and rim spots), a graphite turntable with a red edge, one soft
## shadowed directional key plus a shadowless fill that follows the camera, a reflection probe that sees a soft
## luminous ceiling and a lit floor (both drawn for the probe only), and the orbit camera. The old workshop room is gone (owner, 2026-11-28: "garaj çok kötü"); garage_layout.json still gives
## the orbit target and pitch limits. The 2D layer is GarageHud. State changes go through GameState and CarMaterials.

const LAYOUT_PATH: String = "res://assets/world/garage/garage_layout.json"
const MAIN_MENU: String = "res://ui/menus/main_menu.tscn"
const RACE_SCENE: String = "res://ui/menus/event_select.tscn"  ## RACE opens the career ladder (rewards count there)
const CAR_Y: float = 0.0  ## the car stands straight on the sealed concrete floor (garage v2: no stand, no turntable)
const CAR_TURN: float = PI  ## the car model faces +Z in Godot; the garage stand faces -Z
const CAMERA_FOV: float = 46.0  ## vertical: about a 35 mm lens, a moderate wide. The front view stands close, so it is framed smaller (FIT_FILL)
const LOOK_SHIFT_M: float = 0.0  ## centred car: the stats column (left) and the configurator (right) frame it
const TURN_RATE: float = 0.0  ## rad/s: nothing turns any more, the camera orbits (garage v2)
const TURN_EASE: float = 1.5  ## 1/s, how fast the turntable reaches its speed
const ROOT_PITCH_DEG: float = 2.0  ## garage root, collection and purchase: a higher camera keeps the ceiling fixtures out of the top bar (English HUD)
const SUB_SCREEN_PITCH_DEG: float = -6.0  ## pitch change on upgrades, paint and rims against the garage preset
const PAN_RATE: float = 9.0  ## 1/s, how fast the aim glides to the centre of a moved free rect (the box stays inside meanwhile)
const RECT_GLIDE_S: float = 1.2
const RECT_RATE: float = 5.0  ## 1/s, how fast the held-inside rect follows a new free rect (about 0.6 s to settle)
const KEY_ORBIT_RATE: float = 1.4  ## rad/s while steer keys are held
const KEY_ZOOM_RATE: float = 0.6  ## fraction per second while accelerate or brake is held
const STAGE_SCRIPT: Script = preload("res://ui/showroom/showroom_stage.gd")
const GARAGE_ROOM: Script = preload("res://ui/showroom/garage_workshop.gd")  ## the hidden street-racing hub: an old Istanbul workshop, shutter bay, tool bay, tea corner, lift
const CAR_ROOF: Script = preload("res://ui/showroom/car_roof.gd")  ## car-specific roof panel (Kagero: satin carbon)
const ORBIT_MIN_DIST: float = 2.2  ## hard stops; GarageFraming's fill limits (100 % / 60 % of the free rect) decide the real ones per car and angle
const ORBIT_MAX_DIST: float = 10.5  ## the gallery is 21 m wide and 10.5 m behind the car: the camera stays inside
const TURNTABLE_R: float = 2.85
const DOUBLE_TAP_MS: int = 320
const REV_DB: float = -8.0
const REV_WAIT_S: float = 0.25
const REV_PITCH: Vector2 = Vector2(0.7, 1.25)  ## idle and top of the rev, for a car with the redline below
const REV_REF_RPM: float = 7500.0
const DOUBLE_TAP_PX: float = 40.0
## Light rig (2026-12-03, looked at on lit frames of white, red, blue, black, yellow and silver paint). Before it the
## fill (3.0, from the front) was stronger than the key (2.4): white paint clipped to a flat sheet, red to a slab, and
## the flank beside the lens stayed black.
const KEY_ENERGY: float = 1.35  ## top-back key, the one shadow: shape on the roof, the deck and the hood (at 1.4 red and blue lost depth)
const KEY_SPECULAR: float = 0.3  ## a small glint: at the default the key drew a hot streak along every panel ripple
const KEY_COLOUR: Color = Color(1.0, 0.97, 0.92)  ## neutral white industrial key, about 5300 K (garage v2); colour comes only from visible sources in the room
const FILL_ENERGY: float = 0.36  ## shadowless, follows the camera: the side the player looks at is never black. 0.4 until 2026-12-14: from beside the lens it lit every panel alike and no flank kept a light-to-dark fall (the probe's floor glow now carries the lower door; 0.22 for a few hours: a navy or black car lost its flank altogether, 0.36 keeps the fall and shows the door)
const FILL_YAW_DEG: float = 25.0  ## off the lens axis; straight from the lens it lights like a flash
const FILL_PITCH_DEG: float = -38.0  ## steeper than the -30 it had until 2026-12-14: the shoulder takes more of it than the sill
const FILL_COLOUR: Color = Color(1.0, 0.98, 0.95)
## Rim (2026-12-07, showroom polish): a shadowless light from behind the car toward the lens, following the camera like
## the fill. It draws a cool edge along the roof line, the shoulders and the wing, so the silhouette lifts off the dark
## room instead of melting into it. Low diffuse (it lights what the lens cannot see) and a soft glint.
const RIM_ENERGY: float = 0.6  ## 1.0 until 2026-12-14: from behind and above it lit every top panel (0.47 of its energy on a level bonnet; 0.3 left dark cars without an edge, 0.6 with RIM_SPECULAR 0 draws the top line and no sheet)
## Stage (2026-12-08, lane B round 4): one soft shadowless spot straight down on the turntable. The plate was the
## darkest thing near the car; the pool lifts the stage off the floor and draws a soft highlight along the roof and deck.
const STAGE_ENERGY: float = 1.2
const STAGE_SPECULAR: float = 0.45
const STAGE_HEIGHT_M: float = 5.5
const STAGE_ANGLE_DEG: float = 34.0  ## the pool reaches about the turntable edge (2.85 m) at the floor
const STAGE_COLOUR: Color = Color(1.0, 0.98, 0.95)
## The lit pool on the plate itself is the floor shader's pad (albedo + a little emission), so it reads on Low too and
## adds no light on the car. Round 4 had the pad at (0.22, 0.24, 0.3) over the default 4.5 m radius: wider than the
## 2.85 m plate, so no pool shape showed. A warm pad that falls off inside the plate draws the lit stage.
const RIM_SPECULAR: float = 0.0  ## 0.55 until 2026-12-14. A low light from behind mirrors toward the lens in every panel that leans about ten degrees to it, and a flat bonnet or deck is one such panel from edge to edge: the glint was a white flood over the whole bonnet in the front view and the overview, and a grey sheen on every dark lying part (splitter, vents). The bright edge along the roof line is the probe's floor glow now, which only the far edge of a panel can mirror
## The side and rear views (2026-12-14, R2-GAR-02): there the black wing, diffuser, arches and tyres face the lens and the
## key is behind the shoulder. From BACK_VIEW_DEG round to the tail (bearing of the camera from the car's tail, either side)
## the fill and the rim rise to these levels; the front and the overview keep theirs. The fill rises for dark paint only
## (the paint's own luminance): at 0.8 a white flank went flat white. The rim's small glint draws the roof line, the deck and the wing.
const BACK_VIEW_DEG: Vector2 = Vector2(92.0, 112.0)  ## full up to x, the front's level from y on
const FILL_BACK_ENERGY: float = 1.15
const RIM_BACK_ENERGY: float = 1.9
const RIM_BACK_SPECULAR: float = 0.22
const TRIM_FLOOR: Color = Color(0.115, 0.118, 0.128)  ## emission of the black trim in the garage: diffusers, wings and grilles were 0 of 255 against a dark room; now a dark grey that still reads as black
const RIM_PITCH_DEG: float = -28.0  ## from above the car's far side
const RIM_COLOUR: Color = Color(0.86, 0.92, 1.0)
const PROBE_INTENSITY: float = 2.55  ## the paint's gloss is the probe: a photo studio drawn for it alone
## What the probe sees and the camera does not (ShowroomSet.PROBE_ONLY_BIT): a car photo studio, and nothing of the room.
## The probe has no box projection, so a direction in the studio is a direction in the paint, whatever the panel's place.
## History: without a lit floor the lower doors mirrored a black void; the room's hard-edged light grid drew clipped blobs
## on the hood; one wide ceiling made every top panel the same white (satin paint) and a gradient dome washed it milky
## (look-dev frames 2026-12-03). Until 2026-12-14 the probe drew the lit room plus three ceiling strips: every panel seen
## at a flat angle (a bonnet from the front, a deck from behind) mirrored that bright ceiling without the paint's colour
## and read silver, the flanks mirrored the room's red and yellow props as blotches, and nothing drew a shoulder line.
## The rule the studio is laid out by: the fitted views stand 4 to 6 degrees above the horizon, so a panel that faces up
## (bonnet, roof, deck) mirrors the low sky on the FAR side of the car at a flat angle, where every paint mirrors white;
## a panel that stands up (door, nose, tail) mirrors what lies level with it or below on the NEAR side, square on, in the
## paint's own colour. Measured on the six capture cars (every visible paint pixel's mirror direction, 1920x1080): the
## flanks of the low cars lean under and mirror the floor 10 to 50 degrees down; a wide light low on a far side floods
## the top panels silver whatever its energy.
## The views look from bearing 180 (front), 90 (side), 26 to 72 (rear 3/4: the fit picks the yaw per car) and 237 to 254
## (overview) degrees, bearing 0 being behind the car (+Z) and 90 its +X side. Their far sides (0, 270, 206 to 252, 57 to
## 74, each some 20 degrees wide with the panels' own slopes) carry no wide light from the horizon up; only thin strips
## cross them, which a top panel mirrors as a line or a soft band and never as a flood.
## The studio, as the paint sees it:
## - a floor that glows toward the horizon and is dim under the car: a door is lit at the shoulder and falls dark toward
##   the sill, and the far edge of every top panel (the roof line against the dark room) mirrors the glow as a bright line.
##   One corner of it stays unlit (PROBE_FLOOR_SHADE, ahead of the car on its right): the rear 3/4 camera can stand as far
##   round as bearing 26, sees the right flank at a flat angle, where every paint mirrors white, and a floor that glowed
##   all round lay in the lower door as a silver panel (the Kagero, and the Aurelion on the phone layouts);
## - one soft strip high on each side (PROBE_LINE_*): the long line along the shoulder, and from the far side the line
##   along the roof, the bonnet's edge and the deck;
## - two thin strips across the back of the studio (PROBE_CROSS), 24 and 44 degrees up: the band across the bonnet in the
##   front view (a bonnet is flat from side to side: it mirrors one height, and the cars' bonnets slope 8 to 23 degrees);
## - one strip overhead along the centre line, over the nose half only: the windscreen and the roof seen from the front;
## - one wide bank low behind the car's left side (PROBE_BANKS, bearing 285 to 339): the flank in the overview, the tail
##   in the rear 3/4. No view has its far side there;
## - dark everywhere else (the environment's background colour).
const PROBE_FLOOR_LEVEL: float = 0.48  ## 0.7 until the sprint of 2026-12-14: the Aurelion's tail corner and door intake clipped to white. unshaded, sRGB: about 0.45 linear, the glow of the studio floor at the horizon. Tried at 1.0 in the final tune of 2026-12-14: the flank in the side view gained (the navy Aurelion's median luma 0.10 -> 0.13), and from a low front corner the same floor lay in the lower door as a white panel
const PROBE_FLOOR_UNDER: float = 0.37  ## share of the level (sRGB) straight under the car: about a ninth of the light
const PROBE_FLOOR_SHADE: Vector3 = Vector3(148.0, 30.0, 0.22)  ## the unlit corner: [bearing of its middle, half width in degrees, level]; each edge fades over 16 degrees
const PROBE_FLOOR_M: float = 160.0  ## the probe hangs 3 m up: the rim of the plane is 2 degrees under its horizon
const PROBE_FLOOR_PX: int = 128
const PROBE_STRIP_X: Array[float] = [0.0]  ## m off the car's centre line: the overhead strip
const PROBE_STRIP_Z: float = -1.5  ## toward the nose (the car faces -Z)
const PROBE_STRIP_SIZE: Vector2 = Vector2(1.0, 5.0)  ## across, along the car at rest; the softbox feathers its own edges
const PROBE_STRIP_ENERGY: float = 1.4  ## the energies are sRGB values (albedo colours): 1.4 is about 2.2 linear
## The wide banks: [bearing of the centre in degrees, half width in degrees, energy]. Each is a flat panel 6 m from the
## probe that faces it, 3.6 m high with its foot on the probe's horizon. A second bank from beside the car round to ahead
## of it (bearing 65 to 183) lit the flanks until 2026-12-14: it is the far side of the overview (a white bonnet in the
## default view of every car) and it turned the Kagero's haunch pale in the rear 3/4 view.
const PROBE_BANKS: Array[Vector3] = [Vector3(312.0, 27.0, 0.8)]
## The strips across the back of the studio: [degrees above the probe's horizon, m high, energy], each PROBE_CROSS_M wide.
const PROBE_CROSS: Array[Vector3] = [Vector3(24.0, 0.4, 1.0), Vector3(44.0, 0.45, 1.2)]
const PROBE_CROSS_M: float = 6.0
const PROBE_CROSS_AWAY_M: float = 7.0  ## from the probe
const PROBE_BANK_M: float = 6.0
const PROBE_BANK_HEIGHT_M: float = 3.6
const PROBE_LINE_X: float = 6.5  ## the thin side strips: m off the centre line
const PROBE_LINE_Y: float = 7.3  ## centre height: 29 to 38 degrees above the probe's horizon beside the car, 21 to 25 at the ends
const PROBE_LINE_SIZE: Vector2 = Vector2(16.0, 1.3)  ## along the car, high
const PROBE_LINE_ENERGY: float = 2.1  ## 1.3 until the final tune of 2026-12-14 (sweep of five cars with FILL_ENERGY 0.36 and RIM_ENERGY 0.6: no pixel over 0.97 on the white Lumessa, the navy Aurelion's side median luma 0.09 -> 0.10)
const PROBE_AMBIENT: Color = Color(0.12, 0.125, 0.14)  ## the ambient light inside the probe's box. Until 2026-12-14 it was the probe's own blurred picture: with light banks in it every flank took a flat extra light and a white car had no shade left
const PROBE_CEILING_COLOUR: Color = Color(1.0, 0.97, 0.93)
const ROOM_EXPOSURE: float = 1.2  ## a lit studio, not a dark room; the car stays the brightest subject (it has the key, stage and probe)
const GLOW_THRESHOLD: float = 2.0  ## at 1.4 a white hood bloomed into a haze round the roof line
const GLOW_INTENSITY_MAX: float = 0.45  ## the studio's own value (showroom_stage.gd); the race presets go up to 0.8
## Framing (2026-12-12, technical director): each view has its own target in the free rect (GarageFraming.VIEW_FIT: overview and
## rear 3/4 75-85 % of the width, side 80-88 %, front 65-80 % of the height), the whole car in view, nothing under the UI; free
## orbit and the car-change beat are held between FILL_FAR and FILL_NEAR.
const KEY_SHADOW_DISTANCE_M: float = 18.0  ## the farthest corner of the room is 15.9 m from the camera; a longer reach only coarsens the map

## On a display the interface comes first and the 3D room and car follow (see _build_world); tests run without it.
static var world_async: bool = DisplayServer.get_name() != "headless"
const VEIL_FADE_S: float = 0.3
var _world_stage: int = 0  ## 3 once the car, the room, the lights and the probe stand
var layout: Dictionary = {}
var orbit: GarageOrbit = GarageOrbit.new()
var car: CarLod = null
var spec: CarSpec = null
var _shift: Vector2 = Vector2.ZERO  ## camera aim right (x) and up (y) of the orbit target, per metre of distance
var _view_limited: Dictionary = {}  ## view -> its target was not reachable on this rect with this car's proportions (GarageFraming.fit_view)
var _view_shift: Dictionary = {}  ## view -> fitted Vector2 shift (_fit_orbit)
var _framing: GarageFraming = null  ## the shown car's silhouette against the free rect
var _rect_key: Rect2 = Rect2()  ## free rect the views were last fitted to
var _rect_eased: Rect2 = Rect2()  ## the rect the car is held inside now: it glides to the HUD's free rect when a screen changes
var _glide_s: float = 0.0  ## seconds left in which the held-inside rect may glide (a screen change); a car change snaps it
var _rect_hold: int = 0  ## frames the free rect has stayed new before the views are fitted to it
var _view: String = "overview"  ## last preset view: a new car or screen size is framed in it again
var car_id: String = ""

var _pivot: Node3D
var _lights: Node3D
var _camera: Camera3D
var _probe: ReflectionProbe
var _key: DirectionalLight3D
var _fill: DirectionalLight3D
var _rim: DirectionalLight3D
var _env: Environment
var _set: ShowroomSet
var _hud: GarageHud
var _select_tw: Tween = null  ## the selection entrance (scale settle); a new pick restarts it
const SELECT_S: float = 0.7  ## seconds of the selection entrance
const SELECT_SCALE: float = 0.88  ## a new car starts this small and settles to 1
const SELECT_SWEEP_YAW: float = -0.35  ## radians the camera sweeps in from when a car is picked; negative = from the left, never under the right panel
const SELECT_SWEEP_PITCH: float = 2.5
const SELECT_TURN: float = 0.0  ## garage v2: the stand no longer turns on a pick; was -1.6 rad. rad the stand is turned back on a pick; it unwinds to 0 so the car lands square to the stand, as the fit assumes (a speed kick left it ~84 deg off, under the panel)
const SELECT_TURN_S: float = 0.8
var _turn_angle: float = 0.0
var _turn_speed: float = 0.0
var _select_turn: float = 0.0  ## extra turntable angle of the pick entrance (tweened to 0)
var _touches: Dictionary = {}
var _pinch_px: float = 0.0
var _last_tap_ms: int = -100000
var _last_tap_px: Vector2 = Vector2.ZERO
var _rev: AudioStreamPlayer  ## the shown car's engine: one start and rev
var _rev_tw: Tween
var _preview_part: String = ""  ## upgrade row under the finger or cursor: its gain shows on the stat bars


func _ready() -> void:
	_pivot = $Pivot
	_lights = $Lights
	_camera = $Camera
	layout = _read_json(LAYOUT_PATH)
	orbit.configure(layout)
	orbit.min_dist = ORBIT_MIN_DIST
	orbit.max_dist = ORBIT_MAX_DIST
	orbit.set_pose(GarageOrbit.PRESETS["overview"]["yaw"], GarageOrbit.PRESETS["overview"]["pitch"], GarageOrbit.PRESETS["overview"]["dist"])
	car_id = CarCatalog.race_car_id()
	var params := Router.take_params()
	var want_car: String = str(params.get("car", ""))  # the results screen's goal line opens the garage on that car
	if want_car != "" and CarCatalog.is_available(want_car):
		car_id = want_car
	spec = load(CarCatalog.spec_path(car_id)) as CarSpec
	_pivot.position = Vector3(0.0, CAR_Y, 0.0)
	if not world_async:
		_build_world()
	_build_hud(bool(params.get("upgrade", false)))
	Settings.attach_viewport(get_viewport())
	Settings.set_showroom(true)  # one static car: native scale and MSAA 4x on desktop (Settings.SHOWROOM_MSAA)
	Settings.changed.connect(_on_settings_changed)
	get_viewport().size_changed.connect(_refit)
	if world_async:
		_build_world_later()
	else:
		_after_world()


## The car, the room, then the lights and the probe: the part of the screen that takes a third of a second, in three steps
## (upto 1, 2, 3) so no frame holds all of it. On a display it comes after the interface (a veil fades off the 3D once it
## stands); headless tests build it inside _ready.
func _build_world(upto: int = 3) -> void:
	if _world_stage < 1 and upto >= 1:
		_world_stage = 1
		_spawn_car()
	if _world_stage < 2 and upto >= 2:
		_world_stage = 2
		_build_showroom()
	if _world_stage < 3 and upto >= 3:
		_world_stage = 3
		_build_lights()
		_build_probe()
		_build_environment()
		_camera.fov = CAMERA_FOV
		_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # moved from _process: interpolation blended a stale pose and fov in
		_camera.cull_mask &= ~CarLod.MIRROR_LAYER_BIT  # the mirror-only car copy is for the floor mirror alone
		_camera.cull_mask &= ~ShowroomSet.PROBE_ONLY_BIT  # the probe's own floor and ceiling
		_camera.current = true


func _after_world() -> void:
	_refit(true)
	_update_camera()
	_rev = AudioStreamPlayer.new()
	add_child(_rev)
	_rev.bus = &"Engine" if AudioServer.get_bus_index(&"Engine") >= 0 else AudioLib.BUS_SFX
	_rev_engine()


func _build_world_later() -> void:
	var veil := CanvasLayer.new()  # under the interface: black until the 3D stands
	veil.layer = ($UI as CanvasLayer).layer - 1
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.add_child(black)
	add_child(veil)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	for step: int in [1, 2, 3]:
		_build_world(step)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_after_world()
	await get_tree().process_frame
	await get_tree().process_frame  # the first draw of the new 3D happens behind the veil
	if not is_inside_tree():
		return
	var tw: Tween = create_tween()
	tw.tween_property(black, "color:a", 0.0, VEIL_FADE_S)
	tw.finished.connect(veil.queue_free)


func _exit_tree() -> void:
	if _rev != null:
		_rev.stop()
	GarageFraming.clear_cache()
	Settings.set_showroom(false)  # the root viewport goes back to the preset's scale and MSAA


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		set_process(what == NOTIFICATION_APPLICATION_RESUMED)


func _process(delta: float) -> void:
	if _world_stage < 3:
		return
	_keyboard_orbit(delta)
	orbit.step(delta)
	var want: float = TURN_RATE if orbit.is_idle_spinning() else 0.0
	_turn_speed = lerpf(_turn_speed, want, 1.0 - exp(-TURN_EASE * delta))
	_turn_angle = wrapf(_turn_angle + _turn_speed * delta, 0.0, TAU)
	_pivot.rotation.y = _turn_angle + _select_turn
	_watch_free_rect(delta)
	_update_camera(delta)
	_aim_fill()


func _unhandled_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			orbit.zoom(0.92)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			orbit.zoom(1.08)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click:
			reset_view()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm != null:
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and _touches.is_empty():
			orbit.drag(mm.relative)
		return
	var st: InputEventScreenTouch = event as InputEventScreenTouch
	if st != null:
		if st.pressed:
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_check_double_tap(st.position)
			if _touches.size() == 2:
				_pinch_px = _touch_gap()
		else:
			_touches.erase(st.index)
		return
	var sd: InputEventScreenDrag = event as InputEventScreenDrag
	if sd != null:
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			orbit.drag(sd.relative)
		elif _touches.size() == 2:
			var gap: float = _touch_gap()
			if gap > 1.0 and _pinch_px > 1.0:
				orbit.zoom(_pinch_px / gap)
			_pinch_px = gap


## Preset view: eased transition to front, side, rear34 or overview.
func go_view(view: String) -> bool:
	if not orbit.go_preset(view):
		return false
	_view = view
	return true


func reset_view() -> void:
	go_view("overview")


## Live preview while a colour is dragged: no save.
func preview_paint(c: Color) -> void:
	if car != null:
		CarMaterials.set_paint(car, c)
		car.paint_colour = c  # the back-view fill goes by it
		CarMaterials.set_paint_floor(car)


## Applies and saves the paint for the car.
func commit_paint(c: Color) -> bool:
	if not GameState.set_paint(car_id, c):
		preview_paint(BrandPaint.for_car(car_id))
		_hud.show_message("garage.car_not_owned", true)
		return false
	preview_paint(c)
	if car != null and IapCatalog.is_vip_paint(c):
		CarMaterials.set_finish(car, GameState.get_paint_finish(car_id))
	_refresh_hud()
	return true


## Applies and saves the paint finish (gloss / metallic / matte) of the car.
func commit_finish(finish: String) -> bool:
	if not GameState.set_paint_finish(car_id, finish):
		_hud.show_message("garage.car_not_owned", true)
		return false
	if car != null:
		CarMaterials.set_finish(car, finish)
	_refresh_hud()
	return true


func commit_rim(c: Color) -> bool:
	if not GameState.set_rim(car_id, c):
		_hud.show_message("garage.car_not_owned", true)
		return false
	if car != null:
		CarMaterials.set_rim_color(car, c)
	_refresh_hud()
	return true


## Buys the next level of part. A short message and a shake when the cash is short. Returns true on success.
func buy_upgrade(part: String) -> bool:
	if not GameState.has_car(car_id):
		_hud.show_message("garage.car_not_owned", true)
		return false
	var lvl: int = GameState.get_upgrade_level(car_id, part)
	if lvl >= GameState.MAX_UPGRADE_LEVEL:
		_hud.show_message("garage.max_reached", true)
		return false
	if GameState.upgrade(car_id, part):
		_hud.show_message("garage.upgraded")
		UiSounds.confirm()
		_refresh_hud()
		return true
	_hud.show_message("garage.not_enough", true)
	_hud.shake_buy(part)
	return false


func get_hud() -> GarageHud:
	return _hud


func get_camera() -> Camera3D:
	return _camera


func get_probe() -> ReflectionProbe:
	return _probe


## Numbers the HUD shows: name, cash, stats, upgrade levels and costs, paint and rim.
func state() -> Dictionary:
	var setup: Dictionary = GameState.get_setup(car_id)
	var upgrades: Dictionary = setup["upgrades"]
	var levels: Dictionary = {}
	var costs: Dictionary = {}
	var afford: Dictionary = {}
	for part: String in GameState.UPGRADE_PARTS:
		var lvl: int = int(upgrades.get(part, 0))
		levels[part] = lvl
		var cost: int = -1 if lvl >= GameState.MAX_UPGRADE_LEVEL else GameState.upgrade_cost(part, lvl)
		costs[part] = cost
		afford[part] = cost < 0 or cost <= GameState.get_cash()
	return {
		"name": CarBrands.display_name(car_id),
		"brand": CarBrands.brand_name(car_id),
		"model": CarBrands.model_name(car_id),
		"cash": GameState.get_cash(),
		"stats": GarageStats.compute(spec, upgrades),
		"preview": _upgrade_preview(upgrades),
		"preview_values": _upgrade_preview(upgrades, true),
		"levels": levels,
		"costs": costs,
		"can_afford": afford,
		"paint": BrandPaint.for_car(car_id),
		"factory_paint": BrandPaint.maker_paint(car_id, Color(CarMaterials.DEFAULT_PAINT)),
		"rim": Color.from_string(str(setup["rim_color"]), CarMaterials.DEFAULT_RIM),
		"finish": GameState.get_paint_finish(car_id),
		"car_id": car_id,
		"spec_line": SpecSheet.line(car_id, spec) if spec != null else "",
		"tagline": I18n.t("car.%s.tag" % car_id) if I18n.has_key("car.%s.tag" % car_id) else "",
		"brand_tag": BrandBadge.tagline(car_id),
		"class": CarCatalog.class_id(car_id),
		"owned": GameState.has_car(car_id),
		"selected": GameState.get_selected_car() == car_id,
		"price": CarCatalog.price(car_id),
		"block": CarCatalog.buy_block(car_id),
		"rep_needed": CarCatalog.rep_needed(car_id),
		"car_count": CarCatalog.garage_ids().size(),
	}


# --- internals --------------------------------------------------------------

## Carousel step: dir +1 next, -1 previous, wraps. Shows that car on the turntable. Returns the new car id.
func step_car(dir: int) -> String:
	var ids: Array[String] = CarCatalog.garage_ids()
	if ids.size() > 1:
		var i: int = ids.find(car_id)
		show_car(ids[posmod(i + dir, ids.size())])
	return car_id


## Puts id on the turntable; the paint, rim and upgrade tabs then work on it (once owned).
func show_car(id: String) -> void:
	_build_world()  # a tap that comes before the room is built builds it now
	if not CarCatalog.is_available(id):
		return
	car_id = id
	spec = load(CarCatalog.spec_path(id)) as CarSpec
	if car != null:
		car.free()
	_spawn_car()
	_fit_orbit()
	_play_select_transition()
	_refresh_hud()
	if _hud != null:
		_hud.play_select_entrance()
	_rev_engine()
	if _hud != null and _hud.get_screen() == "rims":
		_show_rim_previews()
	_refit()  # the refresh can widen the stat column (BUY row on an unowned car): fit again once the HUD has laid out


## The rim tiles show the shown car's own wheel: rendered once per car when the rims page first opens (RimPreview), cached after.
func _show_rim_previews() -> void:
	if car == null or _hud == null:
		return
	var id: String = car_id
	var px: int = MSTheme.px(72)
	var tex: Array = RimPreview.cached(id, px)
	if tex.is_empty():
		tex = await RimPreview.render(id, car, _hud.get_rim_colours(), px, self)
	if id == car_id and _hud != null:
		_hud.set_rim_previews(tex)


## The shown car starts and revs once, in its own engine family and at its own redline. A new call drops the one before it and
## waits a moment, so fast browsing plays only the car the player stops on.
func _rev_engine() -> void:
	if _rev == null or spec == null:
		return
	if _rev_tw != null and _rev_tw.is_valid():
		_rev_tw.kill()
	_rev.stop()
	_rev.stream = AudioLib.get_stream(EngineLayers.loop_id(EngineLayers.engine_for_spec(spec), 1, 1))
	_rev.volume_db = REV_DB
	var k: float = spec.redline_rpm / REV_REF_RPM
	_rev.pitch_scale = REV_PITCH.x * k
	_rev_tw = create_tween()
	_rev_tw.tween_interval(REV_WAIT_S)
	_rev_tw.tween_callback(_rev.play)
	_rev_tw.tween_property(_rev, "pitch_scale", REV_PITCH.y * k, 0.35).set_trans(Tween.TRANS_SINE)
	_rev_tw.tween_property(_rev, "pitch_scale", REV_PITCH.x * k, 0.7).set_trans(Tween.TRANS_SINE)
	_rev_tw.parallel().tween_property(_rev, "volume_db", -40.0, 0.5).set_delay(0.2)
	_rev_tw.tween_callback(_rev.stop)


## Premium selection entrance: the new car settles in from a hair small while the camera sweeps
## in from just off the preset to it. The final pose is exactly the preset pose (tests read it).
func _play_select_transition() -> void:
	if car == null or not is_inside_tree():
		return
	if _select_tw != null and _select_tw.is_valid():
		_select_tw.kill()
	_set_selection_scale(SELECT_SCALE)
	_turn_angle = 0.0
	_select_turn = SELECT_TURN
	_select_tw = create_tween().set_parallel(true)
	_select_tw.tween_property(self, "_select_turn", 0.0, SELECT_TURN_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_select_tw.tween_method(_set_selection_scale, SELECT_SCALE, 1.0, SELECT_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_select_tw.tween_method(_light_sweep, 0.0, 1.0, SELECT_S)
	var p: Dictionary = orbit.preset_pose(_view)
	if p.is_empty():
		go_view(_view)
		return
	# the sweep starts from a fitted pose too (stand turned by SELECT_TURN, camera off the preset), never an unfitted one
	var yaw: float = float(p["yaw"]) - SELECT_SWEEP_YAW
	var pitch: float = float(p["pitch"]) + SELECT_SWEEP_PITCH
	var dist: float = float(p["dist"])
	if _sync_framing(false):
		_framing.fov_deg = float(p["fov"])
		var spec: Dictionary = GarageFraming.VIEW_FIT[_view]
		var fit: Vector3 = _framing.solve(yaw - SELECT_TURN, pitch, str(spec["axis"]), float(spec["want"]), dist)
		dist = fit.x
		_shift = Vector2(fit.y, fit.z)
	orbit.set_pose(yaw, pitch, dist, float(p["fov"]))
	orbit.go_preset(_view)


func _set_selection_scale(factor: float) -> void:
	car.scale = Vector3.ONE * factor
	_set.contact_shadow.scale = Vector3(factor, 1.0, factor)


## The light sweep of a car change: the key swings in from the side and flashes to twice its energy, the stage pool follows,
## both settling to their rest values at t = 1.
func _light_sweep(t: float) -> void:
	var k: float = 1.0 - t
	if _key != null:
		_key.rotation_degrees.y = 28.0 + 70.0 * k * k
		_key.light_energy = KEY_ENERGY * (1.0 + 1.2 * k)
	var stage: Node = _lights.get_node_or_null("Stage")
	if stage != null:
		(stage as SpotLight3D).light_energy = STAGE_ENERGY * (1.0 + 1.5 * k * k)


## Buy the shown car when it is not owned, else select it. Returns true when something changed.
func car_action() -> bool:
	if GameState.has_car(car_id):
		var changed: bool = GameState.get_selected_car() != car_id and GameState.select_car(car_id)
		if changed:
			_hud.show_message("garage.car_selected_msg")
			_refresh_hud()
		return changed
	if CarCatalog.buy(car_id):
		GameState.select_car(car_id)
		_hud.show_message("garage.car_bought")
		UiSounds.cash()
		_rev_engine()
		_refresh_hud()
		return true
	if CarCatalog.buy_block(car_id) == "cash":
		_hud.show_message("garage.not_enough_car", true)
	return false


## RACE takes the car on screen when the player owns it, not the one selected before.
func _on_race_pressed() -> void:
	if GameState.get_selected_car() != car_id:
		GameState.select_car(car_id)  # refuses a car that is not owned
	Router.goto(RACE_SCENE)


func _spawn_car() -> void:
	var packed: PackedScene = Router.hold_car(CarCatalog.scene_path(car_id))
	car = packed.instantiate() as CarLod
	var setup: Dictionary = GameState.get_setup(car_id)
	car.force_lod0 = true
	car.paint_colour = BrandPaint.for_car(car_id)  # the player's paint, else the maker's
	car.rotation.y = CAR_TURN
	_pivot.add_child(car)
	if _set != null and _set.contact_shadow != null:
		ShowroomSet.align_tyres(_set.contact_shadow, car)
	CAR_ROOF.apply(car, car_id)
	_build_ao()
	if Settings.get_preset_id() != "low":  # the floor mirror (full tier) draws the LOD1 copy, not LOD0
		car.build_mirror_lod()
	CarMaterials.set_rim_color(car, Color.from_string(str(setup["rim_color"]), CarMaterials.DEFAULT_RIM))
	CarMaterials.set_finish(car, GameState.get_paint_finish(car_id))
	CarMaterials.set_paint_floor(car)  # a dark paint keeps a floor of its own colour (directive #036)
	CarMaterials.add_shell_liner(car)
	_lift_trim()
	# No studio photo pass on the paint here (the main menu keeps its own): its thresholded softboxes were small hot shapes
	# that wobbled over the panels as the stand turned, and it was one more pass over the body. The probe carries the gloss.


## The black trim of the shown car gets TRIM_FLOOR, on its own copy of the material (the race shares the original).
func _lift_trim() -> void:
	var lod0: Node = car.get_node_or_null("LOD0")
	if lod0 == null:
		return
	var copies: Dictionary = {}
	for n: Node in lod0.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		for s: int in (mi.mesh.get_surface_count() if mi.mesh != null and mi.material_override == null else 0):
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m == null or m.resource_name != "M_Trim":
				continue
			if not copies.has(m):
				copies[m] = m.duplicate()
				copies[m].emission_enabled = true
				copies[m].emission = TRIM_FLOOR
			mi.set_surface_override_material(s, copies[m])


## Dark ambient-occlusion pool under the car: a wide soft core plus a tight one under the body, drawn on the plate over the
## shared contact shadow (the plate and floor mirror stay glossy, but the car sits in a dark pocket and does not float).
func _build_ao() -> void:
	var old: Node = _pivot.get_node_or_null("CarAO")
	if old != null:
		old.free()
	var sz: Vector2 = Vector2(spec.body_size.x, spec.body_size.z) if spec != null else Vector2(1.9, 4.4)
	var root := Node3D.new()
	root.name = "CarAO"
	root.position = Vector3(0.0, 0.007, 0.0)
	root.add_child(ShowroomSet._shadow_quad(Vector2.ZERO, Vector2(sz.x * 1.6, sz.y * 1.2), 0.45, 2))
	root.add_child(ShowroomSet._shadow_quad(Vector2.ZERO, Vector2(sz.x * 1.25, sz.y * 1.02), 0.95, 3))
	_pivot.add_child(root)


## Directional key (the one shadow) and a shadowless fill that follows the camera; the room adds its spots.
func _build_lights() -> void:
	_key = DirectionalLight3D.new()
	_key.name = "Key"
	_key.light_color = KEY_COLOUR
	_key.light_energy = KEY_ENERGY
	_key.light_specular = KEY_SPECULAR
	_key.shadow_enabled = true
	# one shadow map: the default four cascades over 100 m drew the car (the only shadow caster) up to four times
	# a frame for a room that is 16 m across
	_key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key.directional_shadow_max_distance = KEY_SHADOW_DISTANCE_M
	_key.light_angular_distance = 1.5
	_key.rotation_degrees = Vector3(-62.0, 28.0, 0.0)
	_lights.add_child(_key)
	_fill = DirectionalLight3D.new()
	_fill.name = "Fill"
	_fill.light_color = FILL_COLOUR
	_fill.light_energy = FILL_ENERGY
	_fill.light_specular = 0.0  # diffuse only: its glint sat on the panel nearest the lens in every view
	_fill.shadow_enabled = false
	_fill.rotation_degrees = Vector3(FILL_PITCH_DEG, 180.0, 0.0)
	_lights.add_child(_fill)
	_rim = DirectionalLight3D.new()
	_rim.name = "Rim"
	_rim.light_color = RIM_COLOUR
	_rim.light_energy = RIM_ENERGY
	_rim.light_specular = RIM_SPECULAR
	_rim.shadow_enabled = false
	_rim.rotation_degrees = Vector3(RIM_PITCH_DEG, 0.0, 0.0)
	_lights.add_child(_rim)
	if Settings.get_preset_id() != "low":  # Low keeps the layout with cheaper light: no stage spot
		var stage := SpotLight3D.new()
		stage.name = "Stage"
		stage.light_color = STAGE_COLOUR
		stage.light_energy = STAGE_ENERGY
		stage.light_specular = STAGE_SPECULAR
		stage.shadow_enabled = false  # the key draws the one shadow
		stage.spot_range = STAGE_HEIGHT_M + 2.0
		stage.spot_angle = STAGE_ANGLE_DEG
		stage.spot_angle_attenuation = 2.5  # soft rim to the pool
		stage.position = Vector3(0.0, STAGE_HEIGHT_M, 0.0)
		stage.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		_lights.add_child(stage)


## The fill travels along the camera's view on the floor plane, FILL_YAW_DEG to one side and FILL_PITCH_DEG down.
func _aim_fill() -> void:
	if _fill == null:
		return
	var view: Vector3 = -_camera.global_transform.basis.z
	_fill.rotation = Vector3(deg_to_rad(FILL_PITCH_DEG), atan2(view.x, view.z) + PI + deg_to_rad(FILL_YAW_DEG), 0.0)
	if _rim != null:  # shines back toward the lens: its -Z runs against the view
		_rim.rotation = Vector3(deg_to_rad(RIM_PITCH_DEG), atan2(view.x, view.z), 0.0)
		var from_tail: float = absf(rad_to_deg(atan2(_camera.position.x, _camera.position.z)))
		var back: float = 1.0 - smoothstep(BACK_VIEW_DEG.x, BACK_VIEW_DEG.y, from_tail)
		var light: float = car.paint_colour.srgb_to_linear().get_luminance() if car != null else 0.0
		_fill.light_energy = lerpf(FILL_ENERGY, FILL_BACK_ENERGY, back * (1.0 - smoothstep(0.1, 0.4, light)))
		_rim.light_energy = lerpf(RIM_ENERGY, RIM_BACK_ENERGY, back)
		_rim.light_specular = lerpf(RIM_SPECULAR, RIM_BACK_SPECULAR, back)


func _build_probe() -> void:
	_probe = ReflectionProbe.new()
	_probe.name = "StudioProbe"
	_probe.position = Vector3(0.0, 3.0, 0.0)
	_probe.size = Vector3(26.0, 8.0, 26.0)
	# the probe draws its own studio and nothing else: not the car (its copy in the paint drew a sawtooth band along the
	# sill), not the floor or the mirror-only car copy, and since 2026-12-14 not the room either (see the note above)
	_probe.cull_mask = ShowroomSet.PROBE_ONLY_BIT
	_probe.max_distance = PROBE_FLOOR_M  # the floor's glow lies far out; the default reach is the box
	_probe.box_projection = false  # box projection magnified the sill/door normal jitter of the car mesh into a sawtooth band and blotches (probe-off and no-box captures both clean the sill); a plain probe is steadier
	_probe.intensity = PROBE_INTENSITY
	_probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	_probe.ambient_color = PROBE_AMBIENT
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(_probe)
	add_child(_probe_floor())
	for i: int in PROBE_STRIP_X.size():
		var strip: MeshInstance3D = ShowroomSet.softbox(Vector3(PROBE_STRIP_X[i], GARAGE_ROOM.ROOM_H - 0.05, PROBE_STRIP_Z), PROBE_STRIP_SIZE, Vector3.DOWN, PROBE_CEILING_COLOUR, PROBE_STRIP_ENERGY)
		strip.name = "ProbeCeiling%d" % i
		strip.layers = ShowroomSet.PROBE_ONLY_BIT
		add_child(strip)
	for sx: float in [-1.0, 1.0]:
		var line: MeshInstance3D = ShowroomSet.softbox(Vector3(sx * PROBE_LINE_X, PROBE_LINE_Y, 0.0), PROBE_LINE_SIZE, Vector3(-sx, 0.0, 0.0), PROBE_CEILING_COLOUR, PROBE_LINE_ENERGY)
		line.name = "ProbeLine%s" % ("L" if sx < 0.0 else "R")
		line.layers = ShowroomSet.PROBE_ONLY_BIT
		add_child(line)
	for i: int in PROBE_CROSS.size():
		var up: float = deg_to_rad(PROBE_CROSS[i].x)
		var away := Vector3(0.0, sin(up), cos(up))  # behind the car, up
		var cross: MeshInstance3D = ShowroomSet.softbox(_probe.position + away * PROBE_CROSS_AWAY_M, Vector2(PROBE_CROSS_M, PROBE_CROSS[i].y), -away, PROBE_CEILING_COLOUR, PROBE_CROSS[i].z)
		cross.name = "ProbeCross%d" % i
		cross.layers = ShowroomSet.PROBE_ONLY_BIT
		add_child(cross)
	for i: int in PROBE_BANKS.size():
		add_child(_probe_bank(i))


## One of the wide banks of PROBE_BANKS: a flat unshaded panel that faces the probe. Its light rises from nothing at the
## foot (the probe's horizon) to full at 55 % of its height, and fades over the last tenth of each end.
func _probe_bank(i: int) -> MeshInstance3D:
	var bearing: float = deg_to_rad(PROBE_BANKS[i].x)
	var out := Vector3(sin(bearing), 0.0, cos(bearing))
	var q := QuadMesh.new()
	q.size = Vector2(2.0 * PROBE_BANK_M * tan(deg_to_rad(PROBE_BANKS[i].y)), PROBE_BANK_HEIGHT_M)
	var img: Image = Image.create(64, 32, false, Image.FORMAT_L8)
	for y: int in 32:
		var v: float = (float(y) + 0.5) / 32.0  # 0 at the top edge
		var rise: float = smoothstep(0.0, 0.55, 1.0 - v) * smoothstep(0.0, 0.15, v)
		for x: int in 64:
			var u: float = (float(x) + 0.5) / 64.0
			var l: float = rise * smoothstep(0.0, 0.1, minf(u, 1.0 - u))
			img.set_pixel(x, y, Color(l, l, l))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = Color(PROBE_CEILING_COLOUR.r, PROBE_CEILING_COLOUR.g, PROBE_CEILING_COLOUR.b) * PROBE_BANKS[i].z
	m.albedo_texture = ImageTexture.create_from_image(img)
	q.material = m
	var mi := MeshInstance3D.new()
	mi.name = "ProbeBank%d" % i
	mi.mesh = q
	mi.layers = ShowroomSet.PROBE_ONLY_BIT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the quad's front is +Z: turned to look back at the probe
	mi.transform = Transform3D(Basis.looking_at(out, Vector3.UP), _probe.position + out * PROBE_BANK_M + Vector3(0.0, PROBE_BANK_HEIGHT_M * 0.5, 0.0))
	return mi


## A lit floor for the probe only: dim under the car, rising to a glow toward the horizon (the plane is far wider than the
## room: only its direction counts). The real floor is not in the probe, so without this everything the paint mirrors
## below the horizon is black; with it a door mirrors the glow and a sill the dim patch under the car.
func _probe_floor() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "ProbeFloor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(PROBE_FLOOR_M, PROBE_FLOOR_M)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true  # the studio's fog would swallow the far glow
	m.albedo_color = Color(1.0, 1.0, 1.03)
	var grad := Gradient.new()  # by distance from the car: 4 m is 37 degrees under the probe's horizon, 20 m is 8.5, 48 m is 3.6
	grad.offsets = PackedFloat32Array([0.0, 0.05, 0.12, 0.25, 0.6])
	grad.colors = PackedColorArray([Color(PROBE_FLOOR_UNDER, PROBE_FLOOR_UNDER, PROBE_FLOOR_UNDER), Color(PROBE_FLOOR_UNDER, PROBE_FLOOR_UNDER, PROBE_FLOOR_UNDER), Color(0.66, 0.66, 0.66), Color(0.83, 0.83, 0.83), Color.WHITE])
	var img: Image = Image.create(PROBE_FLOOR_PX, PROBE_FLOOR_PX, false, Image.FORMAT_RGB8)  # not L8: that format has no sRGB twin, the levels would be read as linear light
	for y: int in PROBE_FLOOR_PX:
		for x: int in PROBE_FLOOR_PX:
			var p: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) / float(PROBE_FLOOR_PX) - Vector2(0.5, 0.5)  # the plane's u runs along +X, its v along +Z
			var bearing: float = rad_to_deg(atan2(p.x, p.y))
			var shade: float = 1.0 - smoothstep(PROBE_FLOOR_SHADE.y - 8.0, PROBE_FLOOR_SHADE.y + 8.0, absf(wrapf(bearing - PROBE_FLOOR_SHADE.x, -180.0, 180.0)))
			var l: float = grad.sample(p.length() * 2.0).r * lerpf(PROBE_FLOOR_LEVEL, PROBE_FLOOR_SHADE.z, shade)
			img.set_pixel(x, y, Color(l, l, l))
	m.albedo_texture = ImageTexture.create_from_image(img)
	mi.material_override = m
	mi.layers = ShowroomSet.PROBE_ONLY_BIT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = CAR_Y + 0.004
	return mi


## The studio environment from build_studio, with the player's graphics preset applied. The glow stays the studio's:
## the presets are tuned for races (glow on at every preset, up to 0.8) and put a full-screen pass on Low and a haze
## round the car on High.
func _build_environment() -> void:
	Settings.apply_to_environment(_env)
	_env.glow_enabled = _env.glow_enabled and Settings.get_preset_id() != "low"
	_env.glow_intensity = minf(_env.glow_intensity, GLOW_INTENSITY_MAX)
	_env.glow_hdr_threshold = GLOW_THRESHOLD  # only genuinely hot pixels bloom
	_env.tonemap_exposure *= ROOM_EXPOSURE


## Studio set (shared with the main menu), turntable, contact shadow under the car. The ShowroomSet node keeps the
## floor material, mirror and shadow references other code and tests read.
func _build_showroom() -> void:
	_set = ShowroomSet.new()
	_set.name = "Showroom"
	add_child(_set)
	var built: Dictionary = STAGE_SCRIPT.build_studio(_set, "lite" if Settings.get_preset_id() == "low" else "full", false, false, false)
	_env = built["env"]
	var we: Node = _set.get_node("Environment")
	we.reparent(self)  # the garage's WorldEnvironment lives at the scene root, as before ($Environment)
	_set.floor_material = built["floor_material"]
	_set.floor_material.set_shader_parameter("light_specular", 0.0)  # the directional key would glint on the floor near the lens
	_set.planar = built["planar"]
	_set.contact_shadow = ShowroomSet.make_contact_shadow(0.004)
	_pivot.add_child(_set.contact_shadow)
	if car != null:
		ShowroomSet.align_tyres(_set.contact_shadow, car)
	GARAGE_ROOM.build(_set, _set.floor_material, TURNTABLE_R, CAR_Y)


func _build_hud(upgrade: bool) -> void:
	_hud = GarageHud.new()
	_hud.name = "Hud"
	$UI.add_child(_hud)
	_hud.back_pressed.connect(func() -> void: Router.goto(MAIN_MENU))
	_hud.screen_changed.connect(func(screen: String) -> void:
		_glide_s = RECT_GLIDE_S
		if screen == "rims":
			_show_rim_previews())
	_hud.race_pressed.connect(_on_race_pressed)
	_hud.view_pressed.connect(go_view)
	_hud.paint_previewed.connect(preview_paint)
	_hud.paint_committed.connect(commit_paint)
	_hud.rim_pressed.connect(commit_rim)
	_hud.finish_pressed.connect(commit_finish)
	_hud.upgrade_pressed.connect(buy_upgrade)
	_hud.preview_requested.connect(_on_preview_requested)
	_hud.car_step_pressed.connect(step_car)
	_hud.car_picked.connect(show_car)
	_hud.car_action_pressed.connect(car_action)
	_refresh_hud()
	if upgrade and GarageHud.guided_part() != "":  # Only the results screen asks to start on parts.
		_hud.set_active_page("upgrades")
		if not MSTheme.phone:  # phone: the START HERE tag on the lit card is the hint; the line crowded the stat column beside the car
			_hud.show_message("garage.guided", false, GarageHud.GUIDE_HOLD_S)


## Stats after one more level of the previewed part (0..1 bars, or real units when real); empty when nothing is
## previewed or the part is maxed.
func _upgrade_preview(upgrades: Dictionary, real: bool = false) -> Dictionary:
	if _preview_part.is_empty() or spec == null:
		return {}
	if int(upgrades.get(_preview_part, 0)) >= GameState.MAX_UPGRADE_LEVEL:
		return {}
	if real:
		return GarageStats.values(spec, GarageStats.next_levels(upgrades, _preview_part))
	return GarageStats.preview_next(spec, upgrades, _preview_part)


func _on_preview_requested(part: String) -> void:
	if part == _preview_part:
		return
	_preview_part = part
	_refresh_hud()


func _refresh_hud() -> void:
	if _hud != null:
		_hud.refresh(state())


## Fits the views again once the HUD has laid out (its rects are only right after a frame) and jumps (first) or eases
## to the current view.
func _refit(first: bool = false) -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_fit_orbit()
	if first:
		var start: Dictionary = orbit.preset_pose(_view)
		orbit.set_pose(float(start["yaw"]), float(start["pitch"]), float(start["dist"]), float(start["fov"]))
		_shift = _view_shift.get(_view, Vector2.ZERO)
	else:
		go_view(_view)


## Fits every preset view to the shown car and the screen (GarageFraming): the car's silhouette, projected through the real
## camera, reaches its view's target (VIEW_FIT) in the HUD's free rect (GarageHud.car_rect minus the safe area), for a 4 m hatch
## and a 5.4 m saloon alike, 16:9 to 2.16:1. Distance scales the box, the aim shift centres it.
func _fit_orbit() -> void:
	orbit.car_size = Vector2(spec.body_size.x, spec.body_size.z) if spec != null else Vector2(2.0, 4.5)
	if not _sync_framing(false):
		return
	_rect_key = _framing.rect
	var held: Rect2 = _rect_eased
	for view: String in GarageOrbit.PRESETS:
		var fit: Dictionary = _framing.fit_view(view, _turn_angle, orbit.max_dist, 6.0, _hud != null and _hud.get_screen() == "inspect")
		orbit.view_pose[view] = {"yaw": fit["yaw"], "pitch": fit["pitch"], "fov": fit["fov"]}
		orbit.view_dist[view] = clampf(float(fit["dist"]), orbit.min_dist, orbit.max_dist)
		_view_shift[view] = fit["shift"]
		_view_limited[view] = bool(fit["limited"])
	_framing.rect = held


## Free rect the car is framed in: the HUD's, inside the platform's safe area (DisplayServer.get_display_safe_area through
## MSTheme.safe_insets, window px, scaled to the viewport's canvas px).
func free_rect() -> Rect2:
	var r: Rect2 = _hud.car_rect() if _hud != null else Rect2()
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var ins: Vector4 = MSTheme.safe_insets()
	var win: Window = get_viewport() as Window
	if win != null and win.size.x > 0 and win.size.y > 0:
		ins *= Vector4(vs.x / win.size.x, vs.y / win.size.y, vs.x / win.size.x, vs.y / win.size.y)
	var m: float = vs.x * GarageFraming.EDGE_MARGIN  # air between the car and every screen edge (a plinth never touches it)
	var edge := Vector4(maxf(ins.x, m), maxf(ins.y, m), maxf(ins.z, m), maxf(ins.w, m))
	return r.intersection(Rect2(edge.x, edge.y, vs.x - edge.x - edge.z, vs.y - edge.y - edge.w))


## Points the framing and the car are measured by (rest frame, stand turned to 0).
func silhouette_points(reduced: bool = true) -> PackedVector3Array:
	return GarageFraming.cached(car_id, car, Transform3D(Basis(Vector3.UP, CAR_TURN), _pivot.position), CarLod.MIRROR_LAYER_BIT, reduced)


## Loads the framing with the shown car and the free rect (`snap`: the car is held inside the HUD's rect at once, else inside
## the gliding one); false while either is not there yet. The view fits always solve against the HUD's own rect.
func _sync_framing(snap: bool = true) -> bool:
	var rect: Rect2 = free_rect()
	if car == null or rect.size.x < 8.0 or rect.size.y < 8.0:
		return false
	var pts: PackedVector3Array = silhouette_points()
	if pts.is_empty():
		return false
	if _framing == null:
		_framing = GarageFraming.new()
	if snap or _rect_eased.size.x < 8.0:
		_rect_eased = rect
	# The modification hub needs a little extra elevation to clear the top bar.
	_framing.pitch_off = SUB_SCREEN_PITCH_DEG if _hud != null and _hud.get_screen() in ["upgrades", "paint", "rims"] else ROOT_PITCH_DEG
	if _hud != null and _hud.get_screen() == "modify":
		_framing.pitch_off = 7.5
	_framing.configure(pts, get_viewport().get_visible_rect().size, CAMERA_FOV, orbit.target, LOOK_SHIFT_M, rect)
	orbit.min_dist = maxf(ORBIT_MIN_DIST, _framing.near_dist)  # this car's bounds: the lens never enters it
	return true


## The HUD's free rect moves (another screen): the rect the car is held inside glides there (RECT_RATE), so the car
## re-frames smoothly instead of jumping to the new limit; a few frames later the views are fitted to it and a car still
## resting in a preset eases to its new fit.
func _watch_free_rect(delta: float) -> void:
	if _hud == null or car == null or _framing == null:
		return
	var target: Rect2 = free_rect()
	if not target.is_equal_approx(_rect_key):
		_rect_hold += 1
		if _rect_hold >= 3:
			_rect_hold = 0
			_sync_framing(false)
			_fit_orbit()
			if not orbit.is_free:
				go_view(_view)
	_glide_s = maxf(_glide_s - delta, 0.0)
	var k: float = 1.0 - exp(-RECT_RATE * delta) if _glide_s > 0.0 else 1.0
	_rect_eased = Rect2(_rect_eased.position.lerp(target.position, k), _rect_eased.size.lerp(target.size, k))
	if absf(_rect_eased.position.x - target.position.x) + absf(_rect_eased.size.x - target.size.x) + absf(_rect_eased.position.y - target.position.y) + absf(_rect_eased.size.y - target.size.y) < 1.0:
		_rect_eased = target
	_framing.rect = _rect_eased


## True when the car's proportions on this rect keep a view under its target (it holds the other axis' cap instead).
func view_limited(view: String) -> bool:
	return bool(_view_limited.get(view, false))


## Share of the HUD's free rect the car fills in a preset view (width or height, whichever limits).
func fit_fill(view: String) -> float:
	return float(GarageFraming.VIEW_FIT[view]["want"])


## Screen rect (canvas px) of the car in a preset view once its fit is done (tests check it against the HUD's free rect).
func car_screen_rect(view: String) -> Rect2:
	var p: Dictionary = orbit.preset_pose(view)
	_framing.fov_deg = float(p["fov"])
	var r: Rect2 = _framing.screen_rect(float(p["yaw"]) - _turn_angle, float(p["pitch"]), float(p["dist"]), _view_shift.get(view, Vector2.ZERO))
	_framing.fov_deg = orbit.fov
	return r


## Camera distance and aim shift for the pose the orbit holds now, checked against the free rect first: the shift centres
## the car in it and the distance is pushed out (zoom or orbit brought the box over its edge) or pulled in (box under 60 %).
func _govern(ease: float = 1.0) -> Vector3:
	var yaw: float = orbit.yaw + orbit.sway.x
	var pitch: float = orbit.pitch + orbit.sway.y
	var k: float = 1.0 + orbit.sway.z
	var d: float = orbit.dist * k
	if _framing == null:
		return Vector3(d, _shift.x, _shift.y)
	_framing.fov_deg = orbit.fov
	var g: Vector3 = _framing.govern(yaw - _pivot.rotation.y, pitch, d, _shift, ease)
	if not is_equal_approx(g.x, d):
		orbit.set_dist_now(g.x / k)
	return g


func _update_camera(delta: float = -1.0) -> void:
	var g: Vector3 = _govern(1.0 if delta < 0.0 else 1.0 - exp(-PAN_RATE * delta))
	_camera.fov = orbit.fov
	_shift = Vector2(g.y, g.z)
	var pose := GarageFraming.pose_xform(orbit.target, LOOK_SHIFT_M, orbit.yaw + orbit.sway.x, orbit.pitch + orbit.sway.y, g.x, _shift)
	# Workshop-space clearances to the pillars, mezzanine and lift. Preserve
	# requested zoom on exit and fit the projected silhouette at the closer lens.
	var p := pose.origin.rotated(Vector3.UP, -GARAGE_ROOM.ROOM_TURN)
	var reach := maxf(1.0, absf(p.x) / 9.7)
	reach = maxf(reach, p.z / 10.25)
	reach = maxf(reach, p.y / (GARAGE_ROOM.ROOM_H - 1.0))  # stay below the workshop lights in plan view
	reach = maxf(reach, minf(-p.x / 7.25, -p.z / 1.55))
	reach = maxf(reach, minf(p.x / 2.9, -p.z / 6.8))
	if reach > 1.0 and _framing != null:
		var yaw := orbit.yaw + orbit.sway.x
		var pitch := orbit.pitch + orbit.sway.y
		var d := g.x / reach
		var aim := _framing.fit_closer(yaw - _pivot.rotation.y, pitch, g.x, d, _shift)
		_camera.fov = aim.x
		pose = GarageFraming.pose_xform(orbit.target, LOOK_SHIFT_M, yaw, pitch, d, Vector2(aim.y, aim.z))
	_camera.global_transform = pose


func _keyboard_orbit(delta: float) -> void:
	if get_viewport().gui_get_focus_owner() != null:
		return  ## arrows move the focus when a button has it
	var steer: float = Input.get_axis("steer_left", "steer_right")
	if absf(steer) > 0.01:
		orbit.nudge(-steer * KEY_ORBIT_RATE * delta, 0.0)
	var zoom: float = Input.get_axis("brake", "accelerate")
	if absf(zoom) > 0.01:
		orbit.zoom(1.0 - zoom * KEY_ZOOM_RATE * delta)


func _check_double_tap(p: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_tap_ms <= DOUBLE_TAP_MS and p.distance_to(_last_tap_px) <= DOUBLE_TAP_PX:
		reset_view()
		_last_tap_ms = -100000
	else:
		_last_tap_ms = now
		_last_tap_px = p


func _touch_gap() -> float:
	var pts: Array = _touches.values()
	if pts.size() < 2:
		return 0.0
	return (pts[0] as Vector2).distance_to(pts[1] as Vector2)


func _on_settings_changed(section: String) -> void:
	if section == "general" and _hud != null:
		_hud.apply_language()
	if section == "graphics":
		_build_environment()  # the preset's glow, then the garage threshold again
		Settings.apply_to_viewport(get_viewport())


static func _v3(a: Variant) -> Vector3:
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


static func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
