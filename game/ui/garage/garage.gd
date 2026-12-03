extends Node3D
## Interactive 3D garage, STREET EMPIRE showroom: the same graphite studio as the main menu (ShowroomStage.build_studio:
## glossy mirror floor, overhead strips, red wash, fill and rim spots), a dark turntable with a red edge, one soft
## shadowed directional key plus a shadowless fill, a box-projected probe, the studio panorama in the paint, and the
## orbit camera. The old workshop room is gone (owner, 2026-11-28: "garaj çok kötü"); garage_layout.json still gives
## the orbit target and pitch limits. The 2D layer is GarageHud. State changes go through GameState and CarMaterials.

const LAYOUT_PATH: String = "res://assets/world/garage/garage_layout.json"
const MAIN_MENU: String = "res://ui/menus/main_menu.tscn"
const RACE_SCENE: String = "res://ui/menus/event_select.tscn"  ## RACE opens the career ladder (rewards count there)
const CAR_Y: float = 0.065  ## turntable plate top, from garage_layout.json
const CAR_TURN: float = PI  ## the car model faces +Z in Godot; the garage stand faces -Z
const CAMERA_FOV: float = 38.0  ## long lens: the configurator look (less distortion on the body)
const LOOK_SHIFT_M: float = 0.0  ## centred car: the stats column (left) and the configurator (right) frame it
const TURN_RATE: float = 0.12  ## rad/s of the turntable once idle spin is on
const TURN_EASE: float = 1.5  ## 1/s, how fast the turntable reaches its speed
const KEY_ORBIT_RATE: float = 1.4  ## rad/s while steer keys are held
const KEY_ZOOM_RATE: float = 0.6  ## fraction per second while accelerate or brake is held
const STAGE_SCRIPT: Script = preload("res://ui/showroom/showroom_stage.gd")
const GARAGE_ROOM: Script = preload("res://ui/showroom/garage_showroom.gd")  ## glass, city view, sign wall, ceiling panels
const ORBIT_MIN_DIST: float = 3.6  ## studio has no walls: the orbit may pull back further than the old room allowed
const ORBIT_MAX_DIST: float = 10.5
const TURNTABLE_R: float = 2.85
const DOUBLE_TAP_MS: int = 320
const DOUBLE_TAP_PX: float = 40.0
const KEY_ENERGY: float = 2.4 ## the paint is metallic: with a dark room it reads black, so the key does real work
const KEY_COLOUR: Color = Color(1.0, 0.96, 0.92)  ## near white: a cool key turns the red paint into navy
const FILL_ENERGY: float = 3.0  ## shadowless fill from the viewer's side, so the front and flanks catch light
const FILL_COLOUR: Color = Color(1.0, 0.98, 0.95)
## yaw of the studio photo in the paint: at 0 its dark back wall and doorway sat in the front door's reflection as a dark
## patch behind the front arch (pano-off capture removes it, every light, probe and paint toggle keeps it); at 0.75 the
## flanks, the nose and the rear 3/4 mirror the white cyclorama (sweep: evidence/screens/garage_normals/*_t*.jpg)
const PANO_TURN: float = 0.75
## Studio photo in the paint, garage only (the menu keeps ShowroomStage's softer mirror): a sharper mip and a lift on
## the softboxes draw crisp studio highlight lines along the hood and flanks instead of a grey wash.
const MIRROR_STRENGTH: float = 0.5
const MIRROR_BLUR: float = 0.45
const MIRROR_HIGHLIGHT: float = 0.0
const MIRROR_FLOOR: float = 0.8  ## car_reflection floor_level: the cyclorama (about 1) drops out, the softboxes stay
const PROBE_INTENSITY: float = 3.5 ## metal reflects the probe only; the room is dark, so the probe needs gain
const FIT_FILL: float = 1.0  ## the car's silhouette (sampled mesh points) fills the free rect
const FIT_VOXEL_M: float = 0.06  ## silhouette sampling cell (a box's empty 3/4 corners framed the car 18 % small)
const FIT_STEPS: int = 8
const SHIFT_RATE: float = 6.0  ## 1/s, how fast the aim follows a new view's fitted shift
const KEY_SHADOW_DISTANCE_M: float = 18.0  ## the farthest corner of the room is 15.9 m from the camera; a longer reach only coarsens the map

var layout: Dictionary = {}
var orbit: GarageOrbit = GarageOrbit.new()
var car: CarLod = null
var _pano: Texture2D = null
var spec: CarSpec = null
var _shift: Vector2 = Vector2.ZERO  ## camera aim right (x) and up (y) of the orbit target, per metre of distance
var _view_shift: Dictionary = {}  ## view -> fitted Vector2 shift (_fit_orbit)
var _points: Dictionary = {}  ## car id -> silhouette points (_silhouette_points)
var _view: String = "overview"  ## last preset view: a new car or screen size is framed in it again
var car_id: String = ""

var _turntable: Node3D = null
var _pivot: Node3D
var _lights: Node3D
var _camera: Camera3D
var _probe: ReflectionProbe
var _key: DirectionalLight3D
var _env: Environment
var _set: ShowroomSet
var _hud: GarageHud
var _turn_angle: float = 0.0
var _turn_speed: float = 0.0
var _touches: Dictionary = {}
var _pinch_px: float = 0.0
var _last_tap_ms: int = -100000
var _last_tap_px: Vector2 = Vector2.ZERO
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
	spec = load(CarCatalog.spec_path(car_id)) as CarSpec
	_pivot.position = Vector3(0.0, CAR_Y, 0.0)
	_spawn_car()
	_build_showroom()
	_build_lights()
	_build_probe()
	_build_environment()
	_camera.fov = CAMERA_FOV
	_camera.cull_mask &= ~CarLod.MIRROR_LAYER_BIT  # the mirror-only car copy is for the floor mirror alone
	_camera.current = true
	_build_hud()
	Settings.attach_viewport(get_viewport())
	Settings.set_showroom(true)  # one static car: native scale and MSAA 4x on desktop (Settings.SHOWROOM_MSAA)
	Settings.changed.connect(_on_settings_changed)
	get_viewport().size_changed.connect(_refit)
	_refit(true)
	_update_camera()


func _exit_tree() -> void:
	Settings.set_showroom(false)  # the root viewport goes back to the preset's scale and MSAA


func _process(delta: float) -> void:
	_keyboard_orbit(delta)
	orbit.step(delta)
	var want: float = TURN_RATE if orbit.is_idle_spinning() else 0.0
	_turn_speed = lerpf(_turn_speed, want, 1.0 - exp(-TURN_EASE * delta))
	_turn_angle = wrapf(_turn_angle + _turn_speed * delta, 0.0, TAU)
	_pivot.rotation.y = _turn_angle
	if _turntable != null:
		_turntable.rotation.y = _turn_angle
	_shift = _shift.lerp(_view_shift.get(_view, _shift), 1.0 - exp(-SHIFT_RATE * delta))
	_update_camera()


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


## Applies and saves the paint for the car.
func commit_paint(c: Color) -> bool:
	if not GameState.set_paint(car_id, c):
		_hud.show_message("garage.car_not_owned", true)
		return false
	preview_paint(c)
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
		"levels": levels,
		"costs": costs,
		"can_afford": afford,
		"paint": BrandPaint.for_car(car_id),
		"rim": Color.from_string(str(setup["rim_color"]), CarMaterials.DEFAULT_RIM),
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
		"car_count": CarCatalog.available_ids().size(),
	}


# --- internals --------------------------------------------------------------

## Carousel step: dir +1 next, -1 previous, wraps. Shows that car on the turntable. Returns the new car id.
func step_car(dir: int) -> String:
	var ids: Array[String] = CarCatalog.available_ids()
	if ids.size() > 1:
		var i: int = ids.find(car_id)
		show_car(ids[posmod(i + dir, ids.size())])
	return car_id


## Puts id on the turntable; the paint, rim and upgrade tabs then work on it (once owned).
func show_car(id: String) -> void:
	if not CarCatalog.is_available(id):
		return
	car_id = id
	spec = load(CarCatalog.spec_path(id)) as CarSpec
	if car != null:
		car.free()
	_spawn_car()
	_fit_orbit()
	go_view(_view)  # every car is framed in the current preset (a 5.4 m saloon pulls back, a 4 m hatch comes closer)
	_refresh_hud()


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
		_refresh_hud()
		return true
	if CarCatalog.buy_block(car_id) == "cash":
		_hud.show_message("garage.not_enough_car", true)
	return false


func _spawn_car() -> void:
	var packed: PackedScene = load(CarCatalog.scene_path(car_id)) as PackedScene
	car = packed.instantiate() as CarLod
	var setup: Dictionary = GameState.get_setup(car_id)
	car.force_lod0 = true
	car.paint_colour = BrandPaint.for_car(car_id)  # the player's paint, else the maker's
	car.rotation.y = CAR_TURN
	_pivot.add_child(car)
	if Settings.get_preset_id() != "low":  # the floor mirror (full tier) draws the LOD1 copy, not LOD0
		car.build_mirror_lod()
	CarMaterials.set_rim_color(car, Color.from_string(str(setup["rim_color"]), CarMaterials.DEFAULT_RIM))
	# the studio strips in the paint; one more pass over the body, so not on the Low preset
	if Settings.get_preset_id() != "low":
		if _pano == null:
			_pano = STAGE_SCRIPT.studio_pano()  # built once per run, shared with the main menu showroom
		CarMaterials.set_reflection(car, _pano, MIRROR_STRENGTH, MIRROR_BLUR, MIRROR_HIGHLIGHT, PANO_TURN)
		for n: Node in car.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			for s: int in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
				var m: Material = mi.get_active_material(s)
				if m != null and m.next_pass is ShaderMaterial:
					(m.next_pass as ShaderMaterial).set_shader_parameter("floor_level", MIRROR_FLOOR)


## Directional key (the one shadow) and a shadowless fill; the studio set adds no spots in the garage.
func _build_lights() -> void:
	_key = DirectionalLight3D.new()
	_key.name = "Key"
	_key.light_color = KEY_COLOUR
	_key.light_energy = KEY_ENERGY
	_key.shadow_enabled = true
	# one shadow map: the default four cascades over 100 m drew the car (the only shadow caster) up to four times
	# a frame for a room that is 16 m across
	_key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key.directional_shadow_max_distance = KEY_SHADOW_DISTANCE_M
	_key.light_angular_distance = 1.5
	_key.rotation_degrees = Vector3(-62.0, 28.0, 0.0)
	_lights.add_child(_key)
	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_color = FILL_COLOUR
	fill.light_energy = FILL_ENERGY
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-30.0, 180.0, 0.0)
	_lights.add_child(fill)


func _build_probe() -> void:
	_probe = ReflectionProbe.new()
	_probe.name = "StudioProbe"
	_probe.position = Vector3(0.0, 3.0, 0.0)
	_probe.size = Vector3(26.0, 8.0, 26.0)
	_probe.cull_mask = ((1 << 20) - 1) & ~ShowroomSet.MIRROR_LAYER_BIT & ~CarLod.MIRROR_LAYER_BIT & ~CarLod.DETAIL_LAYER_BIT  # the car itself stays out: its own box-projected copy in the paint drew the sawtooth band along the sill and blotches on the door; strips and wash in the probe, not the floor or the mirror-only car copy
	_probe.box_projection = false  # box projection magnified the sill/door normal jitter of the car mesh into a sawtooth band and blotches (probe-off and no-box captures both clean the sill); a plain probe is steadier
	_probe.intensity = PROBE_INTENSITY
	_probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(_probe)


## The studio environment from build_studio, with the player's graphics preset applied (glow on or off).
func _build_environment() -> void:
	Settings.apply_to_environment(_env)
	_env.glow_hdr_threshold = 1.4  ## only genuinely hot pixels bloom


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
	_turntable = _make_turntable()
	add_child(_turntable)
	GARAGE_ROOM.build(_set, _set.floor_material, TURNTABLE_R, CAR_Y)


## Satin graphite disc the car stands on (top at CAR_Y); it turns with the car. Its chrome lip and the red floor ring come
## from garage_showroom.gd.
func _make_turntable() -> Node3D:
	var root := Node3D.new()
	root.name = "Turntable"
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = TURNTABLE_R
	cyl.bottom_radius = TURNTABLE_R
	cyl.height = CAR_Y
	cyl.radial_segments = 96
	disc.mesh = cyl
	var m := StandardMaterial3D.new()
	# Neutral graphite with a satin sheen: the red-glowing top filled a third of the overview frame with maroon and pulled
	# the eye off the car (cloud lavapipe render of the garage overview, 2026-12-01). The brand red stays on the edge ring
	# (garage_showroom.gd TurntableGlow) and the chrome lip, as on a car-maker reveal stage.
	m.albedo_color = Color(0.018, 0.019, 0.021)  # graphite: at 0.032 the key and fill lit the plate mid grey (a bright patch beside the car in rear 3/4)
	m.metallic = 0.0
	m.metallic_specular = 0.12  # the box probe (x3.5) and ceiling panels in the default 0.5 specular lit the plate light grey
	m.roughness = 0.82  # matte satin: at 0.58 the panel spots still lit a white patch on the plate beside the car (rear 3/4)
	disc.material_override = m
	disc.position.y = CAR_Y * 0.5
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	return root


func _build_hud() -> void:
	_hud = GarageHud.new()
	_hud.name = "Hud"
	$UI.add_child(_hud)
	_hud.back_pressed.connect(func() -> void: Router.goto(MAIN_MENU))
	_hud.race_pressed.connect(func() -> void: Router.goto(RACE_SCENE))
	_hud.view_pressed.connect(go_view)
	_hud.paint_previewed.connect(preview_paint)
	_hud.paint_committed.connect(commit_paint)
	_hud.rim_pressed.connect(commit_rim)
	_hud.upgrade_pressed.connect(buy_upgrade)
	_hud.preview_requested.connect(_on_preview_requested)
	_hud.car_step_pressed.connect(step_car)
	_hud.car_action_pressed.connect(car_action)
	_refresh_hud()


## Stats after one more level of the previewed part; empty when nothing is previewed or the part is maxed.
func _upgrade_preview(upgrades: Dictionary) -> Dictionary:
	if _preview_part.is_empty() or spec == null:
		return {}
	if int(upgrades.get(_preview_part, 0)) >= GameState.MAX_UPGRADE_LEVEL:
		return {}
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
		orbit.set_pose(float(start["yaw"]), float(start["pitch"]), float(start["dist"]))
		_shift = _view_shift.get(_view, Vector2.ZERO)
	else:
		go_view(_view)


## Fits every preset view to the shown car and the screen: the car's bounding box, projected through the real camera,
## fills the HUD's free rect (GarageHud.car_rect: right of the stat column, left of the panel, between the top bar
## and the collection strip). Distance scales the box, the aim shift centres it. Measured, so a 4 m hatch and a 5.4 m
## saloon, 16:9 and 19.5:9 and the iPhone safe area all land in the same place.
func _fit_orbit() -> void:
	orbit.car_size = Vector2(spec.body_size.x, spec.body_size.z) if spec != null else Vector2(2.0, 4.5)
	var rect: Rect2 = _hud.car_rect() if _hud != null else Rect2()
	if car == null or rect.size.x < 8.0 or rect.size.y < 8.0:
		return
	var corners: PackedVector3Array = _silhouette_points()
	if corners.is_empty():
		return
	var per_px: float = 2.0 * tan(deg_to_rad(CAMERA_FOV) * 0.5) / maxf(get_viewport().get_visible_rect().size.y, 1.0)  ## aim shift per metre of distance that moves the image one pixel
	var want: Vector2 = rect.size * FIT_FILL
	for view: String in GarageOrbit.PRESETS:
		var p: Dictionary = GarageOrbit.PRESETS[view]
		var d: float = float(p["dist"])
		var sh: Vector2 = Vector2.ZERO
		for _i: int in FIT_STEPS:
			var r: Rect2 = _screen_rect(corners, float(p["yaw"]), float(p["pitch"]), d, sh)
			if r.size.x <= 0.0 or r.size.y <= 0.0:
				break
			d *= clampf(maxf(r.size.x / want.x, r.size.y / want.y), 0.5, 2.0)
			var off: Vector2 = r.get_center() - rect.get_center()
			sh += Vector2(off.x, -off.y) * per_px
		orbit.view_dist[view] = clampf(d, orbit.min_dist, orbit.max_dist)
		_view_shift[view] = sh


## Screen rect (canvas px) of the car in a preset view once its fit is done (tests check it against the HUD's free rect).
func car_screen_rect(view: String) -> Rect2:
	var p: Dictionary = GarageOrbit.PRESETS[view]
	return _screen_rect(_silhouette_points(), float(p["yaw"]), float(p["pitch"]), float(orbit.preset_pose(view)["dist"]), _view_shift.get(view, Vector2.ZERO))


## Bounds of points seen from an orbit pose: own pinhole projection (vertical fov, keep height); Camera3D's
## unproject_position read a stale transform while the fit moved the camera.
func _screen_rect(points: PackedVector3Array, yaw: float, pitch: float, d: float, sh: Vector2) -> Rect2:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var k: float = vs.y * 0.5 / tan(deg_to_rad(CAMERA_FOV) * 0.5)
	var inv: Transform3D = _pose_xform(yaw, pitch, d, sh).affine_inverse()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for c: Vector3 in points:
		var q: Vector3 = inv * c
		var s: Vector2 = vs * 0.5 + Vector2(q.x, -q.y) / maxf(-q.z, 0.05) * k
		lo = lo.min(s)
		hi = hi.max(s)
	return Rect2(lo, hi - lo)


## Sampled vertices of the shown car's visible meshes (LOD0, no collision or mirror-only copies) in world space with
## the turntable at rest: the presets are framed square to the stand.
func _silhouette_points() -> PackedVector3Array:
	if _points.has(car_id):
		return _points[car_id]
	# one point per FIT_VOXEL_M cell: thin parts (a wing's tips) survive, which a vertex stride dropped (rear 3/4 wing
	# ran over the stat column), and the fit loop stays at a few thousand points
	var rest: Transform3D = Transform3D(Basis(), _pivot.position) * _pivot.global_transform.affine_inverse()
	var cells: Dictionary = {}
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or String(mi.name).begins_with("col") or (mi.layers & CarLod.MIRROR_LAYER_BIT) != 0:
			continue
		var xf: Transform3D = rest * mi.global_transform
		for s: int in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var w: Vector3 = xf * v
				cells[Vector3i(w / FIT_VOXEL_M)] = w
	var out := PackedVector3Array(cells.values())
	_points[car_id] = out
	return out


## Camera transform for an orbit pose plus an aim shift (per metre of distance, right and up).
func _pose_xform(yaw: float, pitch: float, dist: float, sh: Vector2) -> Transform3D:
	var p: float = deg_to_rad(pitch)
	var pos: Vector3 = orbit.target + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * dist
	var right: Vector3 = (orbit.target - pos).normalized().cross(Vector3.UP).normalized()
	var aim: Vector3 = orbit.target + (right * (LOOK_SHIFT_M + sh.x) + Vector3.UP * sh.y) * dist
	return Transform3D(Basis(), pos).looking_at(aim, Vector3.UP)


func _update_camera() -> void:
	_camera.global_transform = _pose_xform(orbit.yaw, orbit.pitch, orbit.dist, _shift)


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
		Settings.apply_to_environment(_env)
		Settings.apply_to_viewport(get_viewport())


static func _v3(a: Variant) -> Vector3:
	var arr: Array = a
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))


static func _read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
