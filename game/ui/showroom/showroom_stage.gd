extends Node3D
## STREET EMPIRE showroom: the player's selected car in the garage gallery room, lit like a car-maker reveal.
## Used behind the main menu (inside a SubViewport). Original set, built in code from Mobile-renderer features:
## - the garage room (garage_showroom.gd: glass ring with the night skyline, sign wall, mezzanine, ceiling panels,
##   polished concrete floor with a planar mirror on Medium/High), turned so the sign wall stands behind the car; it
##   replaced the grey cyclorama and red horizon line (reviewers read them as a void with a seam);
## - a key spot with one soft shadow (not on Low), cool side fills, a pearl rim from behind;
## - a generated studio panorama mirrored in the paint (CarMaterials.set_reflection), so the body shows the strips;
## - a slow cinematic camera path, drag to orbit with inertia, auto-resume after the player lets go.
## Tiers (quality): "full" mirror + shadow + reflection; "lite" (Low preset or phone fallback) a lower-resolution mirror, no shadow,
## reflection kept (one cheap extra pass on the paint only).
## Car frame: model nose toward +Z, tyre contact plane at y = 0.

const SHOWROOM_SET: Script = preload("res://world/garage_set/showroom_set.gd")
const GARAGE_ROOM: Script = preload("res://ui/showroom/garage_showroom.gd")
const ROOM_TURN: float = PI  ## the room's sign wall faces the camera's rest direction: it stands behind the car
const ROOM_RING_R: float = 2.85  ## the garage turntable radius (its floor ring is removed on this stage)
const MENU_CITY_TINT: Color = Color(0.5, 0.52, 0.6)  ## night skyline through the glass, dimmed: a soft city glow behind the car, not bright squares
const GREY_KEY_GAIN: float = 1.45  ## a grey (low-saturation) paint gets a stronger key so its body lines read
const GREY_MIRROR: float = 0.5  ## and a stronger studio mirror in the clear coat
const MENU_EXPOSURE: float = 1.3  ## lead brief 2026-12-08: a lit showroom, not a dark room
const MENU_HAZE: Color = Color(0.075, 0.09, 0.12)  ## deep blue-grey depth haze: the room falls off into a soft gradient, the city behind blurs
const MENU_FOG: float = 0.035
const MENU_KEY_ENERGY: float = 9.0
const MENU_KEY: Color = Color(1.0, 0.86, 0.70)  ## warm key: the body lines catch a gold-white highlight
const MENU_RIM: Color = Color(0.62, 0.78, 1.0)  ## cool rims from behind on both sides: the silhouette separates from the room
const MENU_LITE_MIRROR: float = 0.35  ## phone/Low floor mirror resolution: one car on a still stage, the menu can afford it
const CAR_ROOF: Script = preload("res://ui/showroom/car_roof.gd")
const PLANAR: Script = preload("res://fx/planar_reflection.gd")

const TARGET: Vector3 = Vector3(0.0, 0.62, 0.0)
const CAMERA_FOV: float = 34.0  ## long lens: flatter, more premium perspective on the body
const BASE_YAW_DEG: float = 38.0  ## front three-quarter, driver side toward the camera
const YAW_SWING_DEG: float = 26.0  ## the slow path swings this far either way
const PATH_PERIOD_S: float = 57.5
const BASE_PITCH_DEG: float = 9.0
const PITCH_SWING_DEG: float = 3.0
const BASE_DIST: float = 7.2  ## the car fills the frame (8.6 left it small in a dark field)
const DIST_SWING: float = 0.45
const INTRO_DIST_ADD: float = 3.2  ## the camera starts this much farther out and settles in
const INTRO_S: float = 3.0
const DRAG_YAW_PER_PX: float = 0.0045
const DRAG_PITCH_PER_PX: float = 0.0025
const PITCH_MIN_DEG: float = 2.0
const PITCH_MAX_DEG: float = 32.0
const INERTIA: float = 3.5  ## 1/s decay of the flick velocity
const RESUME_AFTER_S: float = 4.0
const RESUME_RATE: float = 0.6  ## 1/s blend back onto the cinematic path
const PHONE_DIST_K: float = 1.16  ## phone: the car must fit between the nav column and the feature card
const PHONE_H_OFFSET: float = 0.55  ## phone: the feature card is wider, so the car sits between the nav column and the card
const PHONE_V_OFFSET: float = -0.3  ## phone: lifts the car clear of the name plate
const CAR_FIT_W_M: float = 4.5  ## width a car takes on screen from the front three-quarter path (the Vampa measures 4.3 m, a 5 m saloon about 4.8 m)
const FIT_LIFT: float = 0.04  ## fit_gap() lifts the car by this share of the screen height
const PHONE_FIT_LIFT: float = 0.14  ## phone: more, its front wheel stays clear of the race named over PLAY
const H_OFFSET: float = -0.55  ## frames the car right of centre (menu column on the left)

const BG: Color = Color(0.018, 0.020, 0.025)
const KEY_COLOUR: Color = Color(1.0, 0.975, 0.95)
const FILL_COLOUR: Color = Color(0.80, 0.86, 0.95)
const RIM_COLOUR: Color = Color(0.96, 0.96, 0.98)
const RED: Color = Color(0.941, 0.267, 0.196)
const STUDIO_HDRI: String = "res://assets/textures/cc0/studio_small_08/environment.hdr"
const MIRROR_STRENGTH: float = 0.3  ## paint mirror of the HDR studio photo (softboxes are far above 1.0)
const MIRROR_BLUR: float = 1.0
const SKY_ENERGY: float = 0.8  ## diffuse share of the studio photo (times SKY_MIRROR)
const SKY_MIRROR: float = 0.45  ## image-based light from the studio photo: soft fill on rims, tyres, glass and trim
const CYC_COLOUR: Color = Color(0.74, 0.76, 0.80)
## The lit wall faces the camera's rest direction (BASE_YAW_DEG), 13 m behind the car and a little to the car's side of the frame.
const CYC_FACE: Vector3 = Vector3(0.616, 0.0, 0.788)
const CYC_POS: Vector3 = Vector3(-5.6, 3.2, -12.2)

var quality: String = "full"
var autoshow: bool = true  ## false: _ready builds the room only; the owner calls show_car() when it wants the car (the menu loads it a frame later)
var car: Node3D = null
var car_id: String = ""
var _car_look: String = ""  ## paint, rims and finish of the car on the stage: the same look is not built again
var camera: Camera3D
var floor_material: ShaderMaterial
var planar: Node = null
var env: Environment
var key: SpotLight3D

var _yaw_off: float = 0.0  ## player's drag offset from the cinematic path, radians
var _pitch_off: float = 0.0
var _yaw_vel: float = 0.0
var _idle_s: float = 100.0
var _t: float = 0.0
var _intro: float = 0.0
var _pivot: Node3D
var _fit_dist: float = 0.0  ## rest dolly distance set by fit_gap(); 0 keeps the BASE_DIST / PHONE_DIST_K default
var _menu_view: SubViewport
var _obscured: bool = false
var _background: bool = false
var _still_frames: int = 0



func _init(q: String = "full") -> void:
	quality = q
	name = "Showroom"


func _ready() -> void:
	var built: Dictionary = build_studio(self, quality, true, true, false)
	env = built["env"]
	env.fog_density = MENU_FOG
	env.tonemap_exposure *= MENU_EXPOSURE
	env.fog_light_color = MENU_HAZE
	floor_material = built["floor_material"]
	planar = built["planar"]
	if planar == null:  # lite tier: the menu still gets the glossy floor mirror, at a lower resolution
		planar = PLANAR.new()
		planar.name = "FloorMirror"
		planar.set("plane_height", 0.0)
		planar.set("resolution_fraction", MENU_LITE_MIRROR)
		planar.set("max_distance_m", 30.0)
		add_child(planar)
		planar.call("add_target_material", floor_material)
		planar.call("set_enabled", true)
	key = get_node("Key") as SpotLight3D
	key.light_color = MENU_KEY
	key.light_energy = MENU_KEY_ENERGY
	var rim: SpotLight3D = get_node("Rim") as SpotLight3D
	rim.light_color = MENU_RIM
	rim.light_energy = 9.0
	_spot(self, Vector3(6.0, 1.9, -4.5), MENU_RIM, 7.0, 30.0, false).name = "RimR"
	(get_node("RimR") as SpotLight3D).spot_range = 10.0
	var room := Node3D.new()
	room.name = "Room"
	room.rotation.y = ROOM_TURN
	add_child(room)
	GARAGE_ROOM.build(room, floor_material, ROOM_RING_R, 0.0, GARAGE_ROOM.CITY_PHOTO, MENU_CITY_TINT)
	for n: String in ["TurntableGlow", "TurntableLip"]:  # no turntable here: the floor ring ran through the car plate text
		room.get_node(n).queue_free()
	# Glossy dark floor (after the room's polished-concrete setup): a wet-black mirror under the car.
	floor_material.set_shader_parameter("concrete_gain", 0.05)
	floor_material.set_shader_parameter("roughness_base", 0.1)
	floor_material.set_shader_parameter("rough_var", 0.06)
	floor_material.set_shader_parameter("reflection_strength", 0.95)
	floor_material.set_shader_parameter("reflection_smear", 0.005)
	_pivot = Node3D.new()
	_pivot.name = "CarPivot"
	add_child(_pivot)
	_pivot.add_child(SHOWROOM_SET.make_contact_shadow(0.006))
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = CAMERA_FOV
	camera.h_offset = PHONE_H_OFFSET if MSTheme.phone else H_OFFSET
	camera.v_offset = PHONE_V_OFFSET if MSTheme.phone else 0.0
	camera.near = 0.1
	camera.far = 80.0
	camera.cull_mask &= ~CarLod.MIRROR_LAYER_BIT  # the mirror-only car copy is for the floor mirror alone
	add_child(camera)
	camera.current = true
	if get_parent() is SubViewport and get_parent().get_parent() is SubViewportContainer:
		_menu_view = get_parent() as SubViewport
		# Shape the silhouette with the existing lights. The store keeps neutral paint previews.
		key.light_color = Color(0.92, 0.97, 1.0)
		env.fog_light_color = Color(0.13, 0.17, 0.24)
		env.fog_density = 0.04
		var fill := get_node("FillL") as SpotLight3D
		fill.light_color = Color(0.43, 0.65, 1.0)
		fill.light_energy = 5.0
		rim.position = Vector3(-4.9, 2.9, -4.6)
		rim.look_at(to_global(Vector3(0.0, 0.7, 0.0)))
		rim.light_energy = 14.0
		var kicker := get_node("RimR") as SpotLight3D
		kicker.position = Vector3(0.5, 2.45, -6.7)
		kicker.look_at(to_global(Vector3(0.0, 0.7, 0.0)))
		kicker.light_color = Color(1.0, 0.18, 0.09)
		kicker.light_energy = 16.0
		(_menu_view.get_parent() as SubViewportContainer).visibility_changed.connect(_refresh_menu)
		_menu_view.size_changed.connect(_refresh_menu)
		Settings.changed.connect(_on_settings_changed)
		Settings.thermal_load_changed.connect(_on_thermal_load_changed)
	if autoshow:
		show_car(CarCatalog.race_car_id())
	_update_camera(0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		_background = what == NOTIFICATION_APPLICATION_PAUSED
		_refresh_menu()


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_CONTROLS or section == Settings.SECTION_GRAPHICS:
		_refresh_menu()


func _on_thermal_load_changed(_reduced: bool) -> void:
	_refresh_menu()


func set_obscured(on: bool) -> void:
	_obscured = on
	_refresh_menu()


## The store owns its own one-shot viewport. Only the menu stage controls its container.
func _refresh_menu() -> void:
	if not is_instance_valid(_menu_view) or not _menu_view.get_parent() is SubViewportContainer:
		return
	_still_frames = 0
	var visible_now: bool = not _background and (_menu_view.get_parent() as SubViewportContainer).is_visible_in_tree()
	set_process(visible_now and not _obscured)
	if not visible_now:
		_menu_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_menu_view.render_target_update_mode = SubViewport.UPDATE_ONCE if _obscured else SubViewport.UPDATE_ALWAYS
	(planar as PlanarReflection).refresh_source()


func _process(delta: float) -> void:
	var g: float = ChaseCamera.motion_gain(Settings.reduced_motion)  # off: path and dolly stand still, intro done
	_t += delta * g
	_intro = 1.0 if g == 0.0 else minf(_intro + delta * g / INTRO_S, 1.0)
	_idle_s += delta
	if absf(_yaw_vel) > 0.0001:
		_yaw_off += _yaw_vel * delta
		_yaw_vel *= exp(-INERTIA * delta)
	if _idle_s > RESUME_AFTER_S:
		var k: float = 1.0 - exp(-RESUME_RATE * delta)
		_yaw_off = lerpf(_yaw_off, 0.0, k)
		_pitch_off = lerpf(_pitch_off, 0.0, k)
	_update_camera(delta)
	if _menu_view != null and g == 0.0 and absf(_yaw_vel) <= 0.0001 and is_zero_approx(_yaw_off) and is_zero_approx(_pitch_off):
		_still_frames += 1
		if _still_frames >= 4:  # let the camera and shadow settle before keeping the rendered frame
			_menu_view.render_target_update_mode = SubViewport.UPDATE_ONCE
			set_process(false)


## The stage comes back into a new menu: the camera flies in again, as it does on a fresh stage.
func replay_intro() -> void:
	_background = false
	set_obscured(false)
	_intro = 0.0
	_update_camera(0.0)


## Drag from the menu's orbit area, in screen pixels.
func orbit_drag(rel: Vector2) -> void:
	if not is_processing():
		_refresh_menu()
	_idle_s = 0.0
	_yaw_off -= rel.x * DRAG_YAW_PER_PX
	_pitch_off += rel.y * DRAG_PITCH_PER_PX
	_yaw_vel = -rel.x * DRAG_YAW_PER_PX * 30.0


func orbit_release() -> void:
	_idle_s = 0.0


## Current camera yaw in degrees (tests, captures).
func camera_yaw_deg() -> float:
	return rad_to_deg(_path_yaw() + _yaw_off)


func _path_yaw() -> float:
	return deg_to_rad(BASE_YAW_DEG + YAW_SWING_DEG * sin(TAU * _t / PATH_PERIOD_S))


## Frames the car inside the free span [left, right] (fractions of the screen width) of a screen `aspect` wide: the dolly
## makes the car's width (CAR_FIT_W_M, the three-quarter view) `fill` of the span and the camera shift centres it.
func fit_gap(left: float, right: float, aspect: float, fill: float) -> void:
	_refresh_menu()
	var half_h: float = tan(deg_to_rad(CAMERA_FOV) * 0.5)
	var span: float = maxf(right - left, 0.1) * fill
	_fit_dist = clampf(CAR_FIT_W_M / (span * 2.0 * half_h * aspect), BASE_DIST * 0.78, BASE_DIST * 2.6)  # 0.78: the menu hero fills about half the screen width, nose and tail in frame
	var vis_w: float = 2.0 * half_h * aspect * _fit_dist
	if camera != null:
		camera.h_offset = -((left + right) * 0.5 - 0.5) * vis_w
		camera.v_offset = -(PHONE_FIT_LIFT if MSTheme.phone else FIT_LIFT) * 2.0 * half_h * _fit_dist
	_update_camera(0.0)


func _update_camera(_delta: float) -> void:
	var yaw: float = _path_yaw() + _yaw_off
	var base_pitch: float = BASE_PITCH_DEG + PITCH_SWING_DEG * sin(TAU * _t / (PATH_PERIOD_S * 0.73) + 1.3)
	if _menu_view != null:
		base_pitch -= 3.0
	var pitch: float = clampf(deg_to_rad(base_pitch) + _pitch_off, deg_to_rad(PITCH_MIN_DEG), deg_to_rad(PITCH_MAX_DEG))
	_pitch_off = pitch - deg_to_rad(base_pitch)
	var ease_in: float = 1.0 - pow(1.0 - _intro, 3.0)
	var rest_dist: float = _fit_dist if _fit_dist > 0.0 else (PHONE_DIST_K if MSTheme.phone else 1.0) * BASE_DIST
	var target := TARGET
	if _menu_view != null and car_id == "noctra_titan":
		# Keep the SUV roof below the wallet while preserving the wheel baseline.
		rest_dist *= 1.19
		target.y += 0.32
	var dist: float = rest_dist + DIST_SWING * sin(TAU * _t / (PATH_PERIOD_S * 1.31)) + INTRO_DIST_ADD * (1.0 - ease_in)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.position = target + dir * dist
	camera.look_at(target, Vector3.UP)


## Dark greys need a lift. White lacquer keeps more diffuse light and clips under that same boost.
static func key_energy(paint: Color) -> float:
	var neutral := 1.0 - smoothstep(0.10, 0.22, paint.s)
	var gain := lerpf(GREY_KEY_GAIN, 0.44, smoothstep(0.72, 0.94, paint.v))
	return MENU_KEY_ENERGY * lerpf(1.0, gain, neutral)


## Swaps the car on the stage to `id` with the player's saved paint and rims. The car already standing there in that
## look stays (the menu comes back from the garage with the same car most of the time).
func show_car(id: String) -> void:
	var setup: Dictionary = GameState.get_setup(id)
	var look: String = id + str(setup["rim_color"]) + str(BrandPaint.for_car(id)) + str(GameState.get_paint_finish(id))
	if car != null and is_instance_valid(car) and look == _car_look:
		return
	_refresh_menu()
	if car != null:
		car.queue_free()
		car = null
	car_id = id
	_car_look = ""
	var path: String = CarCatalog.scene_path(id)
	if not ResourceLoader.exists(path):
		return
	var packed: PackedScene = Router.hold_car(path)  # kept: the garage and the next menu visit use it again
	if packed == null:
		return
	_car_look = look
	var node: Node = packed.instantiate()
	car = node as Node3D
	if node is CarLod:
		(node as CarLod).force_lod0 = quality == "full"
		(node as CarLod).paint_colour = BrandPaint.for_car(id)  # the player's paint, else the maker's
	_pivot.add_child(car)
	if car is CarLod:
		SHOWROOM_SET.align_tyres(_pivot.get_node("ContactShadow"), car as CarLod)
	CAR_ROOF.apply(car, id)
	if planar != null and node is CarLod:
		(node as CarLod).build_mirror_lod()  # the floor mirror draws the LOD1 copy; LOD0 stays on the detail layer
	CarMaterials.set_rim_color(car, Color.from_string(str(setup["rim_color"]), CarMaterials.DEFAULT_RIM))
	# The studio photo pass mirrored its softboxes through the body ripples as white blotches on the door, wing and arch
	# (fx/r4-paint, 2026-12-04). The garage drops it on Low; the menu keeps it on every tier (one car on a still stage) and
	# reads the softest mip, so the clear coat carries soft softbox highlights rather than blotches.
	var grey: bool = BrandPaint.for_car(id).s < 0.2  # lead 2026-12-08: the default grey read matte
	if key != null:
		key.light_energy = key_energy(BrandPaint.for_car(id))
	if _menu_view != null and id in ["noctra_titan", "kestrel_strike"]:
		# Wide curved panels already catch the studio strips. Avoid a second blown-out highlight.
		CarMaterials.set_reflection(car, null)
		return
	CarMaterials.set_reflection(car, studio_pano(), GREY_MIRROR if grey else MIRROR_STRENGTH, CarMaterials.REFLECTION_BLUR_MAX, 0.0)  # menu: both tiers, the paint needs the softbox highlights (lead 2026-12-08)


## The studio set, shared by this stage (main menu) and the garage: environment, glossy floor with a planar mirror on
## the "full" tier, fill and rim spots when spots (plus a shadowed key spot when key_spot), three overhead strips and the
## red wash. The garage passes spots false: it lights the car with its own directional key and fill.
## Returns {"env", "floor_material", "planar", "floor"}. Every node is added to `parent`.
static func build_studio(parent: Node3D, q: String, key_spot: bool, spots: bool = true, decor: bool = true) -> Dictionary:
	Router.hold(SHOWROOM_SET.FLOOR_SHADER)  # the shader stays for the session: the next studio does not compile it again
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = BG
	var sky := Sky.new()
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = studio_pano()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if q == "full" else Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY  # filtered once: the panorama never changes
	e.sky = sky  # light and mirror only: the background stays the dark colour, the lit cyclorama is a mesh
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = SKY_ENERGY
	e.background_energy_multiplier = SKY_MIRROR  # scales the sky as a mirror too: bright alloy mirrored the white studio floor as flat white
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	e.tonemap_exposure = 1.05
	e.fog_enabled = true
	e.fog_light_color = BG
	e.fog_density = 0.035
	e.fog_sky_affect = 0.0
	e.glow_enabled = q == "full"  # no full-screen glow pass on the phone / Low tier
	e.glow_intensity = 0.45
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.4
	e.glow_hdr_scale = 1.6
	var we := WorldEnvironment.new()
	we.name = "Environment"
	we.environment = e
	parent.add_child(we)

	var mi := MeshInstance3D.new()
	mi.name = "Floor"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(70.0, 70.0)
	mi.mesh = mesh
	var fm: ShaderMaterial = SHOWROOM_SET.make_floor_material(4.2, 22.0)
	fm.set_shader_parameter("fade_start", 6.0)
	fm.set_shader_parameter("light_specular", 0.06)  # the key mirrored as a hot white blob in front of the car
	mi.material_override = fm
	mi.layers = SHOWROOM_SET.MIRROR_LAYER_BIT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var pl: Node = null
	if q == "full":
		pl = PLANAR.new()
		pl.name = "FloorMirror"
		pl.set("plane_height", 0.0)
		pl.set("resolution_fraction", 0.7)
		pl.set("max_distance_m", 40.0)
		parent.add_child(pl)
		pl.call("add_target_material", fm)
		pl.call("set_enabled", true)

	if key_spot:
		_spot(parent, Vector3(0.6, 7.5, 1.2), KEY_COLOUR, 7.0, 34.0, q == "full").name = "Key"
	if spots:
		var fill: SpotLight3D = _spot(parent, Vector3(-6.5, 2.6, 2.5), FILL_COLOUR, 3.2, 30.0, false)
		fill.name = "FillL"
		fill.spot_range = 9.0  # stops at the car: no pool on the far floor
		var rim: SpotLight3D = _spot(parent, Vector3(0.0, 2.2, -7.5), RIM_COLOUR, 5.5, 32.0, false)
		rim.name = "Rim"
		rim.spot_range = 10.0  # rim only, no pool in front of the car

	if decor:  # the garage brings its own room (garage_showroom.gd)
		# Three long strips overhead along the car: the long highlights on the roof, bonnet and shoulders.
		for i: int in 3:
			var st: MeshInstance3D = SHOWROOM_SET.softbox(Vector3(-1.5 + 1.5 * float(i), 6.2, 0.0), Vector2(0.35, 9.0), Vector3.DOWN, KEY_COLOUR, 2.6)
			st.name = "Strip%d" % i
			parent.add_child(st)
		# The cyclorama: a wall behind the car lit by a soft pool, bright behind the body and falling to dark at the
		# edges (where the menu text sits). The silhouette reads against light, as in a car photo studio; the floor
		# mirrors the pool. A thin racing-red line low on the wall is the brand accent.
		var cyc: MeshInstance3D = SHOWROOM_SET.softbox(CYC_POS, Vector2(34.0, 13.0), CYC_FACE, CYC_COLOUR, 1.0)
		cyc.name = "Cyclorama"
		cyc.layers = SHOWROOM_SET.MIRROR_LAYER_BIT | 1
		parent.add_child(cyc)
		var line: MeshInstance3D = SHOWROOM_SET.softbox(CYC_POS * Vector3(0.99, 0.0, 0.99) + Vector3(0.0, 0.12, 0.0), Vector2(22.0, 0.08), CYC_FACE, RED, 1.6)
		line.name = "RedLine"
		line.layers = SHOWROOM_SET.MIRROR_LAYER_BIT | 1
		parent.add_child(line)
	return {"env": e, "floor_material": fm, "planar": pl, "floor": mi}


static func _spot(parent: Node3D, pos: Vector3, colour: Color, energy: float, angle: float, shadow: bool) -> SpotLight3D:
	var sp := SpotLight3D.new()
	sp.light_color = colour
	sp.light_energy = energy
	sp.spot_angle = angle
	sp.spot_range = 22.0
	sp.spot_attenuation = 0.6
	sp.shadow_enabled = shadow
	sp.shadow_blur = 2.0
	sp.position = pos
	var up: Vector3 = Vector3.UP if absf(pos.normalized().y) < 0.99 else Vector3.FORWARD
	sp.transform = Transform3D(Basis.looking_at(TARGET - pos, up), pos)
	parent.add_child(sp)
	return sp


## Studio panorama for the paint mirror and the image-based light: a real photo studio (white cyclorama, softboxes,
## dark ceiling), Poly Haven "Studio Small 08" (CC0). Replaces the painted strip panorama: real softbox shapes in the
## clear coat are what makes the body read as car paint and not plastic. `small` is kept for the callers.
static func studio_pano(_small: bool = false) -> Texture2D:
	return Router.hold(STUDIO_HDRI) as Texture2D
