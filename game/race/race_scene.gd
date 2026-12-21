class_name RaceScene
extends Node3D
## Race assembly. Reads a RaceConfig (the exported config, else Router params["config"], else the default),
## loads the track or the development circuit, spawns the opponents and the player through CarFactory,
## and wires the driver, chase camera, HUD, race manager, pause menu and results screen.
## Optional pieces (car FX, rain) are attached only when their scene exists.
## Everything under World is rebuilt by retry(); the HUD, pause and results live on for the whole scene.

const CONFIG_PARAM: String = "config"
const AUTOPILOT_GRID_HOLD_M: float = 30.0  ## m the autopilot keeps its grid lane after GO (the rivals keep 150): it starts passing in the first corner, as a person does
const GRID_BEAT_S: float = 1.5  ## time on the grid before the countdown starts
const LOAD_CARD_HOLD_FRAMES: int = 3  ## frames the card stays after a build with no warm-up
const GRID_DELTA_MAX_S: float = 0.1  ## most one frame adds to the grid beat
const LOAD_BAR_SHARE: float = 0.5 ## of the bar left after the loading screen that the build fills; RaceWarmup fills the rest
const HELPER_HOLD_BUDGET_US: int = 60000  ## helper work per frame while the card waits for them (CityBuilder.HELPER_BUDGET_US while the build runs)
const HELPER_HOLD_MAX_MS: int = 15000  ## longest the card waits for the track's helpers (_hold_for_helpers)
const RETRY_BEAT_S: float = 0.5  ## grid beat of a retry that skips the warm-up (same track, car and hour as the race before)
## Night of 2026-12-14: the start (3.2 m aside, aimed 20 m ahead) and a 4 m swing put the player's car in the right corner, under the
## brake and nitro buttons. Now it stays right of the numeral and left of the buttons (52 to 78 % of the width on a phone).
const GRID_INTRO_BACK_M: float = 9.0  ## grid intro starts this far behind the player car...
const GRID_INTRO_UP_M: float = 1.6  ## ...this high (low: the player is the hero), then eases to the chase pose at GO
const GRID_INTRO_SIDE_M: float = 2.8  ## ...and this far out on the side with no rival, so no grid car stands between lens and player
const GRID_INTRO_LOOK_AHEAD_M: float = 14.0  ## the start looks this far down the road...
const GRID_INTRO_LOOK_UP_M: float = 3.9  ## ...and this high, which seats the player in the lower third, under the countdown numeral
const GRID_INTRO_RIVAL_RANGE_M: float = 20.0  ## rivals this close (along the road) decide which side is open
const MAX_OPPONENTS: int = 7  ## the grid has 8 slots
const CAR_RESET_HEIGHT_M: float = 0.47  ## car origin height on the line, as in the AI reset
const DEV_WATERMARK: String = "DEV TRACK"
const WATERMARK_PX: int = 180
const WATERMARK_ALPHA: float = 0.22  ## low enough to read the HUD through it, high enough to never be missed
const OVERLAY_LAYER: int = 20  ## above the HUD layer
const FINISH_SHIFT_M: float = -1.25  ## finish orbit: the car stands right of centre, the reward numbers (ResultsIntro) left of it
const AI_NAME: String = "AIDriver"
const STUCK_SPEED_KMH: float = 5.0  ## auto-recovery: below this speed with no pedal held the player counts as wedged
const STUCK_RESET_S: float = 3.0  ## ...and after this long wedged reset_player() puts the car back on the racing line
const PINNED_SPEED_KMH: float = 12.0  ## a car creeping below this with the throttle held and its body against something is pinned (the 5 km/h rule never saw it)
const SKILL_CAP: float = 0.99
const BOSS_RUBBER_BAND_MAX: float = 0.03  ## boss rivals: the catch-up (and the slow-down when ahead) is 3 %, not 8 %: at 8 % a boss at skill 0.93 and one at 0.96 both finished within 0.5 s of the player
const BOSS_LEAD_EASE: float = 0.12  ## a boss more than 25 m ahead eases off by up to this: he drove 142 m away and the duel was two laps alone
const RIVAL_DEFENCE_SHIFT: float = 1.2  ## m, the cover move a rival may make on a faster car behind (AIDriver.defence_shift; 0 = no defence)
const RIVAL_START_GAP_M: float = 1.5  ## m, extra follow gap in the first seconds after GO: launch variance gets room instead of a pile-up
const RIVAL_OVERTAKE_SHIFT: float = 3.0  ## m, lane shift a rival takes to pass (wider than the AIDriver default: less rubbing at the door)
const RIVAL_CHASE_FAR_GAIN: float = 0.5  ## see AIDriver.chase_far_gain
const RIVAL_DEFAULT_TUNE: Dictionary = {"hunt": 1.0, "hunt_from": 0.0, "hunt_range": 70.0, "chase_speed": 0.98}  ## configure_rival without an event row (directive #055 B limits, see AIDriver.leader_ease_max)
const RIVAL_DEFAULT_SKILL: float = 0.91  ## Default opponents outside the career ladder.
const RIVAL_ATTACK_S: float = 4.0  ## s, AIDriver.attack_s
const BOSS_ATTACK_S: float = 2.0  ## a duel is won or lost against one car: at 4 s a novice who led 96 % of it lost it on the line
const RIVAL_YAW_DAMPING_MIN: float = 1.5  ## see rival_spec()
const RIVAL_DRIFT_ENTRY_SLIP_MIN_DEG: float = 22.0
const RIVAL_DRIFT_ENTRY_SPEED_MIN_KMH: float = 45.0
const FORCED_NITRO_GAP_MS: float = -1000.0  ## AI nitro gate open at any speed
const FORCED_NITRO_CURVATURE: float = 1.0  ## AI nitro allowed in any corner
const ENV_BG: Color = Color(0.03, 0.04, 0.06)
const ENV_AMBIENT: Color = Color(0.25, 0.28, 0.36)
const ENV_AMBIENT_ENERGY: float = 0.5
const KNOCKDOWN_SLOW_SCALE: float = 0.35  ## a knockdown: time scale and real seconds
const KNOCKDOWN_SLOW_S: float = 0.45
const FINISH_SLOW_SCALE: float = 0.4  ## crossing the line
const FINISH_SLOW_S: float = 0.8
const NEAR_MISS_NITRO: float = 0.06  ## share of the tank a close pass pays
const RAIN_DB: float = -20.0
const RESET_PAST_M: float = 6.0  ## see _reset_lateral
const RESET_CLEAR_M: float = 40.0
const RESET_CAR_CLEAR_M: float = 5.5  ## m, a reset puts the car at least this far from every other car (see _clear_reset_s)
const RESET_STEP_M: float = 6.0
const RESET_STEPS: int = 4
const RESET_OBSTACLE_HALF_M: float = 1.3  ## half the width of the tram
const TURNED_SPEED_KMH: float = 80.0
const TURNED_DOT: float = -0.3  ## nose against the road direction: more than about 107 degrees round
const TURNED_RESET_S: float = 1.5
const TURNED_ROLL_KMH: float = 60.0
const HUD_SCENE: String = "res://ui/hud/race_hud.tscn"
const PAUSE_SCENE: String = "res://ui/menus/pause_menu.tscn"
const RESULTS_SCENE: String = "res://ui/menus/results_screen.tscn"
const EVENT_BARRIER_RANGE_LOW_M: float = 120.0  ## Low preset: event barriers end here
const PURSUIT_BUST_SHOW_S: float = 3.0  ## the BUSTED banner shows this long before the results screen
const TOUCH_SCENE: String = "res://vehicles/touch/touch_controls.tscn"
const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"
const GARAGE_SCENE: String = "res://ui/garage/garage.tscn"
const CAR_SHARED_FILES: PackedStringArray = [  ## what CarMaterials.apply loads by code for the first car (0.27 s of the first car's spawn when cold)
	"res://shaders/car_paint.gdshader", "res://shaders/car_reflection.gdshader",
	"res://assets/vehicles/shared/car_brushed_roughness.png", "res://assets/vehicles/shared/car_carbon_normal.png",
	"res://assets/vehicles/shared/car_carbon_weave.png", "res://assets/vehicles/shared/car_flake_normal.png",
	"res://assets/vehicles/shared/car_flake_roughness.png", "res://assets/vehicles/shared/car_grain_normal.png",
	"res://assets/vehicles/shared/car_interior_quilt.jpg", "res://assets/vehicles/shared/car_rain_beads_normal.png",
	"res://assets/vehicles/shared/car_rubber_roughness.png", "res://assets/vehicles/shared/car_tyre_face.jpg",
	"res://assets/vehicles/shared/car_tyre_face_normal.png", "res://assets/vehicles/shared/car_wood_grain.jpg"]
const FX_CAR_SCENE: String = "res://fx/car_fx.tscn"
const FX_RAIN_SCENE: String = "res://fx/rain.tscn"
const CITY_PLATES: Dictionary = {"barcelona_": "res://assets/vehicles/shared/plates/plate_bcn_%d.png"}  ## track scene key -> the city's own number pictures (8 each, assets_src/vehicles/shared/build_plates.py); Istanbul keeps the cars' own plates
## Render layers (see also PlanarReflection.excluded_layers, rain.gd):
##   bit 0 (layer 1)  default: everything, incl. cars, track props, the wet road is also on bit 1 only
##   bit 1 (layer 2)  wet road (M_Asphalt meshes only): the planar mirror leaves it out
##   bit 9 (layer 10) rain particles: the planar mirror leaves them out
## A camera draws an object when ANY of its layer bits is in the cull mask, so an object the mirror must skip
## has NO default bit and no car fill bit, and the mirror also excludes bit 19 (see PlanarReflection.excluded_layers).
##   bit 2 (layer 3)  car LOD0 meshes (CarLod.DETAIL_LAYER_BIT), instead of bit 0: the planar mirror leaves them out
##   bit 3 (layer 4)  mirror-only copy of the car LOD1 (CarLod.MIRROR_LAYER_BIT): every camera except the mirror leaves it out
##   bit 4 (layer 5)  small props, dressing and parked cars (MIRROR_SKIP_BIT), instead of bit 0: left out of the mirror
##   bit 19 (layer 20) car fill: every car mesh also has it; only the car fill light sees it, so the fill
##                     lights cars and nothing else (no road, no buildings).
const ROAD_LAYER_BIT: int = 1 << 1
const CAR_FILL_LAYER: int = 19
const MIRROR_SKIP_BIT: int = 1 << 4
const CAR_LIGHT_MASK: int = (1 << CAR_FILL_LAYER) | CarLod.MIRROR_LAYER_BIT  ## fill and rim lights: car meshes and their mirror copy
## Prop MultiMesh nodes ("<prop file>_<chunk>_<mesh>") whose file name holds one of these stay out of the mirror.
const MIRROR_SKIP_PROPS: PackedStringArray = ["bench", "litter_bin", "planter", "newspaper", "bollard", "cone", "street_", "_LOD2"]  ## street_ = the street detail kit (dumpsters, AC units, fire escapes...)
const MIRROR_KEEP_PROPS: PackedStringArray = ["street_signal", "street_glow"]  ## lit pieces whose reflection on the wet road is worth the draws
const MIRROR_SKIP_ROOTS: PackedStringArray = ["Dressing", "ParkedCars", "SecondRow", "LOD2_Batches", "Marina", "CoastHills"]  ## far building batches: too small in the road reflection to pay for; Marina (Sitges, 16k tris beyond the sea wall) and CoastHills (Garraf massif) too
const ASPHALT_MATERIAL_NAME: String = "M_Asphalt"
const ASPHALT_SHADER_PATH: String = "res://shaders/wet_asphalt.gdshader"
const SHADOW_PROXY_NAME: String = CarLod.SHADOW_PROXY_NAME
const FILL_LIGHT_NAME: String = "CarFillLight"
const CAR_MESH_LOD_BIAS_LOW: float = 0.3  ## Low: car meshes take their imported mesh LODs sooner (CarLod.mesh_lod_bias); not the player's off the phone profile
const RIM_LIGHT_NAME: String = "CarRimLight"
const UNDERGLOW_RIVAL: Array[Color] = [Color(1.0, 0.2, 0.55), Color(0.2, 0.75, 1.0), Color(1.0, 0.55, 0.15), Color(0.35, 1.0, 0.5)]  ## rival underglow colours, by grid slot
const ISTANBUL_NAMES: PackedStringArray = ["Mert", "Emir", "Kerem", "Deniz", "Aras", "Baran", "Selim"]  ## rival names on the Istanbul tracks
const STREET_FRONTS_SCRIPT: String = "res://world/street_fronts/street_fronts.gd"  ## optional module: setup(track, time_of_day_id)
const STREET_PANO_DAY: String = "res://assets/vehicles/shared/street_pano_day.jpg"
const STREET_PANO: String = "res://assets/vehicles/shared/street_pano_night.jpg"  ## night street panorama mirrored in the car paint
const LOW_NIGHT_PANO_STRENGTH: float = 1.6  ## Low night road: share of the street picture reflected (Fresnel and wetness on top)
const PHOTO_FRONTS_SCRIPT: String = "res://world/street_fronts/photo_fronts.gd"  ## photo-textured row houses; used instead when present
const BOGAZ_TRACK_KEY: String = "istanbul_bogaz"  ## track scenes with this in their path get the Bosphorus scenery
const REFLECTION_NAME: String = "PlanarReflection"
const WORLD_LAYER_MASK: int = 1  ## physics layer 1: world and static, the road surface
const PLANE_PROBE_UP_M: float = 1.0  ## the road probe starts this far above the car origin...
const PLANE_PROBE_DOWN_M: float = 6.0  ## ...and looks this far down
const PLANE_FOLLOW_RATE: float = 12.0  ## 1/s: the mirror plane eases to the road height under the car

@export var config: RaceConfig  ## null = Router params, else the default RaceConfig

var config_used: RaceConfig
var tod: TimeOfDay = TimeOfDay.preset("night")  ## the hour of this race, from config_used.time_of_day
var track: Track
var race: RaceManager
var player: ArcadeCar
var _car_paint: Dictionary = {}  ## car node -> paint colour, for the results chips
var cars: Array[ArcadeCar] = []
var camera: ChaseCamera
var hud: RaceHUD
var pause_menu: PauseMenu
var results_screen: ResultsScreen
var player_ai: AIDriver  ## set only in autopilot mode
var _ambient: Array[TrafficCar] = []  ## TrafficSystem.cars when this race has traffic
var recorder: ReplayRecorder  ## records the race for the replay, see start_replay()
var replay: ReplayPlayer  ## null unless a replay is playing
var _post_fx: PostFx = null  ## speed blur, grade and vignette under the HUD
var last_results: Array[Dictionary] = []
var dev_track_used: bool = false
var dev_car_used: bool = false
var wrong_way: bool = false

var _world: Node3D = null
var _overlay: CanvasLayer = null
var _watermark: Label = null
var _touch: Node = null
static var warmup_enabled: bool = true  ## measurement switch (devtools): false skips the pre-race warm-up
## Track scene the loading card loaded on a worker thread (LoadingScreen); _load_track takes it instead of loading the
## track on the main thread inside _ready, then drops it (docs/release/STARTUP_HITCH_AUDIT_2026-12-08.md, 2a).
static var preloaded_track: PackedScene = null
var _retry_pending: bool = false  ## retry() is waiting one frame for the old world to be freed
var _warmed_key: String = ""  ## warm_key() of the last warm-up that ran to the end in this scene; a retry then skips it (pipelines stay cached)
var _warm_pending_key: String = ""  ## key of the warm-up now running, promoted to _warmed_key when it finishes
var _is_retry: bool = false
static var release_on_exit: bool = true  ## tests and devtools that build race after race on one track keep the caches by setting this false
static var load_steps: Array[Dictionary] = []  ## devtools: {step, ms} of the last build, the work of each step without the frame waits between them
var _building: bool = false  ## the build is still running: race, player, camera and the rest may be half made, so nothing reads them
var helper_wait_ms: int = 0  ## devtools: time the grid waited for the track's helpers at the end of the last spread build
var helpers_pending_at_ready: int = 0  ## devtools: helpers still not done when the wait ended (0 unless the cap was hit)
var _spread: bool = false  ## this build gives the frame back to the loading card between its steps (see _wants_spread)
var _pause_pending: bool = false  ## the app went to the background during the build: pause when it is done
var _prefetch: PackedStringArray = PackedStringArray()  ## paths with a threaded load started and not yet taken (_start_prefetch)
var _held: Dictionary = {}  ## path -> Resource taken from a threaded load: kept so the cache still has it when the build's load() asks
var _load_card: CanvasLayer = null  ## the loading picture over the build; RaceWarmup takes it over, else it is freed after the build
var _load_from: float = 0.0  ## where the card's bar stood when the loading screen handed over
var _track_packed: PackedScene = null  ## the track scene this race was built from, for retry()
var _step_t: int = 0  ## ticks_usec when the current step began
var _grid_t: float = 0.0
var _stone_audio: CarAudio
var _stone_span: Vector2
var _last_s: float = -1.0
var _names: PackedStringArray = PackedStringArray()
var _default_nitro_gap: float = 0.0
var _default_nitro_curvature: float = 0.0
var _reflection: PlanarReflection = null  ## wet road mirror; null unless High, or when the track has no wet asphalt
var _road_mats: Array[ShaderMaterial] = []
var _road_streak: float = 0.0  ## eased speed streak of the asphalt
var _road_streak_set: float = 0.0  ## the value the road materials hold
var _nitro_forced: bool = false
var _results_up: bool = false  ## results overlay showing: mirror off, HUD hidden
var _coach: OnboardingHints = null  ## guided first race (ui/hud/onboarding_hints.gd); null when it does not apply
var _thermal: ThermalGuard = null  ## thermal step-down monitor (core/thermal_guard.gd)
var _pursuit_busted: bool = false  ## police caught the player: no result, no reward
var _slip: Slipstream = null  ## draft push and its HUD sign
var _slow_mo: SlowMo = null  ## race moments' slow motion (knockdown, finish); lives under the World
var _stuck_t: float = 0.0  ## seconds the player has been wedged (see _check_stuck)
var _turned_t: float = 0.0  ## seconds the player has faced backwards at low speed
var stuck_resets: int = 0  ## automatic recoveries this race (wedged or pinned); not hidden, read by tests and the career bot


func _ready() -> void:
	config_used = config if config != null else _config_from_router()
	Settings.attach_viewport(get_viewport())
	_apply_mesh_lod()
	Settings.changed.connect(_on_settings_changed)
	Settings.thermal_load_changed.connect(_on_thermal_load_changed)
	_thermal = ThermalGuard.new()
	_thermal.name = "ThermalGuard"
	add_child(_thermal)
	_spread = _wants_spread()
	_step_t = Time.get_ticks_usec()
	load_steps.clear()
	if _spread:
		_start_prefetch([config_used.track_scene] if preloaded_track == null and _track_packed == null else [])  # while the card and the chrome are built
		_put_up_load_card()  # the first frame already shows the loading picture, not the frozen menu
		await _step("card", 0.02)
		if _build_gone():
			return  # the menu was reached during that frame: building on a scene that left the tree would leak a whole track
	_build_chrome()
	await _step("chrome", 0.06)
	if _build_gone():
		return
	await _build_race()


## The build gives the frame back between its steps only when a screen is there to show them: never in headless runs (hundreds
## of tests build a RaceScene and read it in the same frame), never in a capture (its scenarios wait for race and player,
## unless --spread-load asks for it), never online (NetRaceGlue needs the finished scene when the server message comes).
func _wants_spread() -> bool:
	if DisplayServer.get_name() == "headless" or config_used.net_hold_grid:
		return false
	return not _is_capture_run() or OS.get_cmdline_user_args().has("--spread-load")


## Spread build: starts reading files the build would read on the main thread (the track scene 0.1-0.4 s, the cars' scenes and the
## street picture in the paint, the first car spawn 0.4-0.7 s cold) on worker threads. _take_prefetched gets them before the use.
func _start_prefetch(paths: Array) -> void:
	for p: Variant in paths:
		var path: String = String(p)
		if path.is_empty() or _prefetch.has(path) or _held.has(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			_prefetch.append(path)


## Waits (frames pass, the loading card moves) for the threaded loads of these paths and keeps their resources; all pending when empty.
func _take_prefetched(paths: Array = []) -> void:
	for path: String in (_prefetch.duplicate() if paths.is_empty() else paths):
		var i: int = _prefetch.find(path)
		if i < 0:
			continue
		while is_inside_tree() and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		if not is_inside_tree():
			return  # left during the load: load_threaded_get would block the main thread until the file is read
		_prefetch.remove_at(i)
		var res: Resource = ResourceLoader.load_threaded_get(path)
		if res != null:
			_held[path] = res


## Everything the cars of this race read: the player's and the rivals' scenes (same picks as _spawn_cars), the car FX, the street picture.
func _car_files() -> Array:
	var files: Array = [config_used.car_scene, FX_CAR_SCENE]
	files.append_array(CAR_SHARED_FILES)
	if config_used.pursuit and (PursuitMode.ENABLED or config_used.pursuit_event):
		files.append_array([PursuitMode.PATROL_SCENE, PursuitMode.PATROL_SPEC, PursuitSiren.STREAM_PATH,
				PursuitMode.INTERCEPTOR_SCENE, PursuitMode.INTERCEPTOR_SPEC, PursuitMode.SUV_SCENE, PursuitMode.SUV_SPEC,
				Roadblock.KIT_BARRIER % 1, Roadblock.KIT_BARRIER % 2, Roadblock.BOARD_ATLAS])
	var opponents: int = 0 if config_used.net_hold_grid else clampi(config_used.opponent_count, 0, MAX_OPPONENTS)
	for rival: Dictionary in grid_models(config_used, opponents):
		files.append(rival["scene"])
	files.append(_night_pano_path() if (tod.is_night() or config_used.time_of_day == "sunset") else STREET_PANO_DAY)
	return files


## Black layer with the loading picture, over everything (RaceWarmup.CARD_LAYER), the bar going on from where the loading screen left it.
func _put_up_load_card() -> void:
	if is_instance_valid(_load_card):
		_load_card.queue_free()
	_load_from = LoadingScreen.warmup_from
	_load_card = RaceWarmup.make_card(config_used)
	add_child(_load_card)
	_load_progress(0.0)


## Bar position for a share (0..1) of the build: the build fills half of what the loading screen left, the warm-up the rest.
func _load_progress(share: float) -> void:
	var screen: LoadingScreen = _load_card.get_node_or_null(RaceWarmup.CARD_SCREEN_NAME) as LoadingScreen if is_instance_valid(_load_card) else null
	if screen != null:
		screen.set_progress(lerpf(_load_from, lerpf(_load_from, 1.0, LOAD_BAR_SHARE), share))


## One step of the build is done: records its time, moves the bar and, in a spread build, waits one frame so the card is
## drawn. Without a spread it never suspends, so `await _step()` keeps its caller synchronous.
func _step(step_name: String, share: float) -> void:
	var now: int = Time.get_ticks_usec()
	load_steps.append({"step": step_name, "ms": snappedf(float(now - _step_t) / 1000.0, 0.1)})
	if _spread and is_inside_tree():  # get_tree() is null once the scene was left: the caller's _build_gone() then stops the build
		_load_progress(share)
		await get_tree().process_frame
	_step_t = Time.get_ticks_usec()


## True when the scene left the tree while a spread build was waiting (the menu was reached, the app closed): stop building.
func _build_gone() -> bool:
	return _spread and not is_inside_tree()


## Re-reads the config for the first race. Router params are consumed here.
func _config_from_router() -> RaceConfig:
	var params: Dictionary = Router.take_params()
	var given: Variant = params.get(CONFIG_PARAM, null)
	if given is RaceConfig:
		return given as RaceConfig
	return RaceConfig.new()


func _process(delta: float) -> void:
	# Whatever camera is current (chase, replay, a capture camera) must not draw the mirror-only car copies.
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and (cam.cull_mask & CarLod.MIRROR_LAYER_BIT) != 0:
		cam.cull_mask &= ~CarLod.MIRROR_LAYER_BIT
	if race == null or _building or _results_up:
		return
	if hud != null:
		hud.set_slipstream(_slip.fill if is_instance_valid(_slip) else 0.0)
	if _post_fx != null and player != null:
		_post_fx.set_speed(player.speed_kmh, player.nitro_active)
	if player != null:
		var racing: bool = race.state == RaceManager.State.RACING and not get_tree().paused
		_set_road_streak(move_toward(_road_streak, road_streak_for(player.speed_kmh, player.nitro_active) if racing else 0.0, delta * 2.0))
	if player != null and Engine.get_process_frames() % 20 == 0:
		WheelSpray.update_nearest(cars, player, 0 if Settings.thermal_load_reduced else 2)
	if _warm_pending_key != "" and not RaceWarmup.last_stats.is_empty():
		_warmed_key = _warm_pending_key  ## the warm-up ran to its end (an aborted one leaves last_stats empty)
		_warm_pending_key = ""
	if race.state == RaceManager.State.GRID:
		_grid_t += minf(delta, GRID_DELTA_MAX_S)  # the frame that ended a long load must not eat the grid beat
		if _grid_t >= GRID_BEAT_S and not config_used.net_hold_grid:
			race.start_countdown()
			_start_grid_intro()


func _physics_process(delta: float) -> void:
	if _building or race == null or track == null or player == null:
		return
	if race.state != RaceManager.State.RACING:
		return
	if player.is_grounded:
		var progress: float = track.get_progress(player.global_position, _last_s)
		if not wrong_way:
			_last_s = progress
		if is_instance_valid(_stone_audio):
			var s: float = track.length - progress if track.is_reversed() else progress
			_stone_audio.on_setts = s >= _stone_span.x and s < _stone_span.y
	_follow_road_height(delta)
	_force_nitro_gate()
	_check_stuck(delta)


## Auto-recovery for a wedged player (a pile-up at 0 km/h with no pedal). The autopilot has its own stuck recovery.
func _check_stuck(delta: float) -> void:
	var racing_now: bool = race.state == RaceManager.State.RACING and not config_used.autopilot and _last_s >= 0.0 \
			and not config_used.pursuit and config_used.mode != RaceConfig.MODE_DRIFT  # turning round is part of a chase and of a drift session
	var wedged: bool = race.state == RaceManager.State.RACING and not config_used.autopilot and not wrong_way
	var pd := player.get_node_or_null("PlayerDriver") as PlayerDriver
	var touch_brake: float = 1.0 if pd != null and pd.touch_brake else 0.0  # the touch pedal sets no Input action
	var racing: bool = wedged
	wedged = wedged and is_wedged(player.speed_kmh, Input.get_action_strength("accelerate"), maxf(Input.get_action_strength("brake"), touch_brake))
	if not wedged and racing and player.speed_kmh < PINNED_SPEED_KMH:  # throttle held (auto-accelerate counts) but the car is stuck against a wall at a crawl
		# get_colliding_bodies() builds a new Array: asked only at a crawl, not on every physics tick of the race
		wedged = is_pinned(player.speed_kmh, player.input.throttle, player.input.brake, player.get_colliding_bodies().size() > 0)
	_stuck_t = stuck_timer_next(_stuck_t, delta, wedged)
	if _stuck_t >= STUCK_RESET_S:
		_stuck_t = 0.0
		stuck_resets += 1
		reset_player()
	_turned_t = stuck_timer_next(_turned_t, delta, racing_now and is_turned(-player.global_transform.basis.z, track.get_tangent_at(_last_s), player.speed_kmh))
	if _turned_t >= TURNED_RESET_S:
		_turned_t = 0.0
		stuck_resets += 1
		reset_player(false, TURNED_ROLL_KMH)


## True when the car faces back down the road at a low speed: a hard hit turned it round, and a phone has no reset button.
static func is_turned(forward: Vector3, road: Vector3, speed_kmh: float) -> bool:
	return speed_kmh < TURNED_SPEED_KMH and forward.dot(road) < TURNED_DOT


## True when the car is at a standstill and no pedal is held.
static func is_wedged(speed_kmh: float, accel: float, brake: float) -> bool:
	return speed_kmh < STUCK_SPEED_KMH and accel <= 0.0 and brake <= 0.0


## True when the throttle is held, the car crawls and its body touches something: pinned against a wall.
static func is_pinned(speed_kmh: float, throttle: float, brake: float, touching: bool) -> bool:
	return touching and throttle > 0.0 and brake <= 0.0 and speed_kmh < PINNED_SPEED_KMH


## Next wedge timer: counts up while wedged, else back to 0.
static func stuck_timer_next(t: float, delta: float, wedged: bool) -> float:
	return t + delta if wedged else 0.0


func _input(event: InputEvent) -> void:
	if _building and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()  # no pause menu under the loading card: its RESUME could not be reached


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_car") and not _building and race != null and race.state != RaceManager.State.FINISHED:
		reset_player()
		get_viewport().set_input_as_handled()


## Puts the player back on the racing line at its last progress, facing forward, at zero speed (or already
## rolling at roll_kmh).
func reset_player(refill_nitro: bool = true, roll_kmh: float = 0.0) -> void:
	if player == null or track == null:
		return
	var s: float = _last_s if _last_s >= 0.0 else track.get_progress(player.global_position)
	s = _clear_reset_s(s)
	var t: Vector3 = track.get_tangent_at(s)
	var p: Vector3 = track.get_point_at(s) + Vector3(-t.z, 0.0, t.x) * _reset_lateral(s)
	player.reset_to(Transform3D(Basis.looking_at(t, Vector3.UP), p + Vector3(0.0, CAR_RESET_HEIGHT_M, 0.0)), refill_nitro)
	player.linear_velocity = t * roll_kmh / 3.6
	_last_s = s


## The nearest spot to s (steps of RESET_STEP_M, at most RESET_STEPS either way, forward first) with no other car within
## RESET_CAR_CLEAR_M. A car put back into a rival or a traffic car lost 13 km/h of its roll speed in the first tick (2026-12-15).
func _clear_reset_s(s: float) -> float:
	var others: Array[Node3D] = []
	others.assign(cars.filter(func(c: ArcadeCar) -> bool: return c != player))
	others.append_array(_ambient)
	for k: int in range(0, RESET_STEPS * 2 + 1):
		var off: float = floorf(float(k + 1) * 0.5) * RESET_STEP_M * (1.0 if k % 2 == 1 else -1.0)
		var at: Vector3 = track.get_point_at(s + off)
		if others.all(func(c: Node3D) -> bool: return is_instance_valid(c) and Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() > RESET_CAR_CLEAR_M):
			return s + off
	return s


## Where across the road a reset puts the car: on the line, or in the wider free lane beside a fixed obstacle that stands on
## it here or just ahead. On the line a car that had hit the Taksim tram was put back in front of it, again and again.
func _reset_lateral(s: float) -> float:
	for o: Node3D in get_tree().get_nodes_in_group(AIDriver.STATIC_OBSTACLE_GROUP):
		var ahead: float = wrapf(float(o.get("s")) - s, -track.length * 0.5, track.length * 0.5)
		if track.is_ancestor_of(o) and ahead > -RESET_PAST_M and ahead < RESET_CLEAR_M:
			var lat: float = track.get_lateral_offset(o.global_position, float(o.get("s")))
			var span: Vector2 = track.get_road_span(s)
			return (lat + RESET_OBSTACLE_HALF_M + span.y) * 0.5 if span.y - lat >= lat - span.x else (lat - RESET_OBSTACLE_HALF_M + span.x) * 0.5
	return 0.0


## Touch pause button: opens or closes the pause menu. Nothing pauses after the finish.
func _on_touch_pause() -> void:
	if _building or pause_menu == null or race == null or race.state == RaceManager.State.FINISHED or _pursuit_busted:
		return
	if pause_menu.is_paused_menu_open():
		pause_menu.resume()
	else:
		pause_menu.pause()


## Background or lost focus: the race pauses itself. Only the RESUME button resumes it.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_OUT and what != NOTIFICATION_APPLICATION_PAUSED and what != NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		return
	if _is_capture_run():  # the capture harness opens an off-screen window that never has focus
		return
	if _building:
		_pause_pending = true  # paused when the build is done, as when the build used to hold the notification back
		return
	if pause_menu != null and race != null and race.state != RaceManager.State.FINISHED and not _pursuit_busted and not pause_menu.is_paused_menu_open():
		pause_menu.pause()


static func _is_capture_run() -> bool:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			return true
	return false


## Fresh race from the grid with the same config. Used by RETRY and by the pause menu's restart.
func retry() -> void:
	if config_used.net_hold_grid:
		return  ## online: the session is closed, so no new grid; NetRaceGlue leaves to the menu instead
	if _retry_pending or _building:
		return  ## a second RETRY tap while the old world is still being freed, or while the new one is still being built
	_release_reflection()
	_is_retry = true
	var old_world: Node3D = _world
	if old_world != null:
		old_world.queue_free()
	_world = null
	if _touch != null:
		_touch.queue_free()
		_touch = null
	race = null
	_slip = null
	_slow_mo = null
	player = null
	player_ai = null
	camera = null
	track = null
	cars.clear()
	results_screen.visible = false
	last_results.clear()
	release_preloaded_track()  ## a retry never uses a menu preload; a stale one would pin a whole track
	if old_world != null:
		# Gap audit row 2: queue_free deletes at the end of this frame. Building now would keep two worlds (two tracks,
		# two grids, two physics spaces' worth of bodies) alive at once, a memory spike on a phone. The new race is built
		# on the next frame, after the old world is gone (tree_exited fires in the delete flush; the frame after it the
		# memory is free). Both signals also fire while the tree is paused.
		_retry_pending = true
		await old_world.tree_exited
		if is_inside_tree():
			await get_tree().process_frame
		_retry_pending = false
		if not is_inside_tree():
			return
	load_steps.clear()
	_step_t = Time.get_ticks_usec()
	if _spread:
		_put_up_load_card()
	await _build_race()


## A race was left for the menus (called from _exit_tree): nothing of the track, the rivals or the traffic is needed until
## the next race, and the next race may be on another track. Without this the last track's materials, trees and their
## textures stayed resident (about 100 MB of texture memory on the desktop), and the menus and the next load sat on top of them.
## Not called by retry(): the same race builds again from these caches.
## The results camera and replay still render this world. Keep material owners until _release_when_freed.
static func release_race_caches() -> void:
	MaterialLibrary.clear_cache()
	Greenery.clear_cache()
	RailPanels.clear_cache()
	CarMaterials.clear_mesh_cache()
	CarWheelBatch.clear_cache()
	CarDrawMerge._cache.clear()
	TrafficModels._cache.clear()
	release_preloaded_track()
	release_track_caches_for("")


static func release_after_race() -> void:
	release_race_caches()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		release_root_buffers(tree)


## The root viewport keeps the 3D render buffers of the race it drew (the multisampled colour and depth, about 100 MB at
## 2556x1179 with 2x MSAA, measured on the desktop) while the menus draw their 3D into their own viewports. Setting the
## anti-aliasing off lets the renderer free them; it is restored two frames later unless something else set it meanwhile
## (the next race or the garage applies its own profile), and the next race allocates the buffers again.
static func release_root_buffers(tree: SceneTree) -> void:
	var root: Window = tree.root
	var msaa: Viewport.MSAA = root.msaa_3d
	if msaa == Viewport.MSAA_DISABLED:
		return
	root.msaa_3d = Viewport.MSAA_DISABLED
	await tree.process_frame
	await tree.process_frame
	if root.msaa_3d == Viewport.MSAA_DISABLED:
		root.msaa_3d = msaa


## release_after_race() once the race scene that left is really freed (Router frees it at the end of a later frame than
## the one it left in). Static: the scene itself is gone by the time this resumes.
static func _release_when_freed(tree: SceneTree, scene: WeakRef) -> void:
	await tree.process_frame
	while scene.get_ref() != null:
		await tree.process_frame
	if not tree.current_scene is RaceScene:
		release_after_race()


## Drops the loading screen's preloaded track (the static handover) when it is not going to be used.
static func release_preloaded_track() -> void:
	preloaded_track = null


## Capture and test hook: keeps the autopilot's nitro gate open so the player burns nitro whenever it has charge.
func force_player_nitro(on: bool) -> void:
	if player_ai == null or player == null:
		return
	if on:
		player_ai.nitro_min_gap_ms = FORCED_NITRO_GAP_MS
		player_ai.nitro_max_curvature = FORCED_NITRO_CURVATURE
		player.nitro_amount = 1.0
	else:
		player_ai.nitro_min_gap_ms = _default_nitro_gap
		player_ai.nitro_max_curvature = _default_nitro_curvature


func _build_chrome() -> void:
	hud = (load(HUD_SCENE) as PackedScene).instantiate() as RaceHUD
	add_child(hud)
	_overlay = CanvasLayer.new()
	_overlay.name = "Overlay"
	_overlay.layer = OVERLAY_LAYER
	add_child(_overlay)
	pause_menu = (load(PAUSE_SCENE) as PackedScene).instantiate() as PauseMenu
	_overlay.add_child(pause_menu)
	pause_menu.restart_requested.connect(retry)
	pause_menu.reset_requested.connect(reset_player)
	pause_menu.set_keeps_running(config_used.net_hold_grid)
	pause_menu.visibility_changed.connect(func() -> void:
		Settings.set_race_active(not pause_menu.visible and not _results_up and is_inside_tree())
		if pause_menu.visible:
			_set_road_streak(0.0))
	results_screen = (load(RESULTS_SCENE) as PackedScene).instantiate() as ResultsScreen
	_overlay.add_child(results_screen)
	results_screen.visible = false
	results_screen.retry_pressed.connect(retry)
	results_screen.menu_pressed.connect(_to_menu)
	results_screen.garage_pressed.connect(_to_garage)
	results_screen.replay_pressed.connect(start_replay)
	if not ResourceLoader.exists(GARAGE_SCENE):
		# shortcut: hides the private garage button until ResultsScreen exposes a visibility setter, upgrade then.
		var garage_btn: Button = results_screen.get("_garage_btn") as Button
		if garage_btn != null:
			garage_btn.visible = false
	# First career race only, once, and the "How to play" replay: the three-step coach (null for every other race).
	_coach = OnboardingHints.attach(self, config_used, results_screen)


func _build_race() -> void:
	_building = true
	set_physics_process(true)
	Settings.set_race_active(true)
	ThermalGuard.safe_point(self)  # the next race load is a safe point: the world below is built on the stepped tier
	_grid_t = 0.0
	_last_s = -1.0
	_stone_audio = null
	_ambient = []
	wrong_way = false
	_nitro_forced = false
	_results_up = false
	_pursuit_busted = false
	hud.visible = true
	_reflection = null
	_set_road_streak(0.0)  # shared materials: the next world starts with the road at rest
	_road_mats.clear()
	tod = TimeOfDay.preset(config_used.time_of_day, config_used.weather)
	if _spread:
		_start_prefetch(_car_files())  # the track builds for seconds meanwhile; the cars find their files read
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	await _take_prefetched([config_used.track_scene])
	if _build_gone():
		return
	track = _load_track()
	await _step("track_load", 0.03)
	if _build_gone():
		return
	var city: CityBuilder = track as CityBuilder
	if city != null and _spread:
		city.spread_build = true  # the heavy steps of its _ready run over many frames; the card keeps moving
	_world.add_child(track)
	while city != null and not city.is_built:  # a plain build is built when add_child returns
		_load_progress(lerpf(0.03, 0.72, city.build_progress))
		await get_tree().process_frame
		if _build_gone():
			return
	await _step("track_ready", 0.72)
	if _build_gone():
		return
	track.set_reversed(config_used.reverse_route)  ## route variant: line and grid run the other way
	_collect_road()
	_tag_mirror_skipped()
	_ensure_environment()
	TrackGrade.apply_to_world(_world, config_used.track_scene, tod.id)  # per-track colour grade on the hour's preset
	await _step("track_prep", 0.73)
	if _build_gone():
		return
	await _take_prefetched()
	if _build_gone():
		return
	await _spawn_cars()
	if _build_gone():
		return
	race = RaceManager.new()
	race.name = "RaceManager"
	race.total_laps = config_used.laps
	race.mode = config_used.mode
	race.time_limit_s = config_used.time_limit_s
	race.player_grid_slot = config_used.resolved_player_slot(cars.size() - 1)
	_world.add_child(race)
	race.setup(track, cars, player, _names)
	if config_used.net_hold_grid:
		NetRaceGlue.attach(self, _world)  ## online race: visuals for the others, countdown on the server start message
	if config_used.pursuit and (PursuitMode.ENABLED or config_used.pursuit_event):
		var pursuit := PursuitMode.new()
		pursuit.name = "PursuitMode"
		_world.add_child(pursuit)
		pursuit.setup(track, player, cars, race)
		if _spread:
			pursuit.prepare_patrols()
		pursuit.busted.connect(_on_pursuit_busted)
		pursuit.gap_guidance.connect(hud.set_gap_guidance)
	await _step("race_setup", 0.9)
	if _build_gone():
		return
	if config_used.traffic_enabled and not dev_track_used:
		var traffic := TrafficSystem.new()
		traffic.name = "Traffic"
		_world.add_child(traffic)
		traffic.setup(track, player, cars)
		_ambient = traffic.cars
		race.set_ambient_traffic(_ambient)
		var pm := _world.get_node_or_null("PursuitMode") as PursuitMode
		if pm != null:
			pm.ambient_traffic = _ambient
			traffic.pursuit = pm
	elif not dev_track_used:  # TrafficSystem brings the city's sound; a race without traffic needs its own
		var city_sound := WorldAudio.new()
		city_sound.name = "WorldAudio"
		_world.add_child(city_sound)
		city_sound.setup([], player, WorldAudio.hint_for(track), Settings.get_preset_id(), track)
	await _step("traffic", 0.9)
	if _build_gone():
		return
	# before the Low gate: district photo trees (Yildirim dressing) use the same material on Low, and a 0 fill lit them as at night by day
	Greenery.set_shade_fill(0.0 if tod.is_night() else (0.15 if config_used.time_of_day == "sunset" else 0.28))
	if not dev_track_used and Settings.get_preset_id() != "low":  # Low budget is 250 draws: trees cost about 30
		var greenery := Greenery.new()
		greenery.name = "Greenery"
		_world.add_child(greenery)
		greenery.keep_open_view = config_used.track_scene.contains(BOGAZ_TRACK_KEY)
		greenery.setup(track)
	await _step("greenery", 0.9)
	if _build_gone():
		return
	# Bosphorus coast: the bridge, the far shore, the ferry and their reflections (they replace the flat bridge card).
	if not dev_track_used and config_used.track_scene.contains(BOGAZ_TRACK_KEY):
		var far := FarScenery.new()
		far.name = "FarScenery"
		_world.add_child(far)
		far.setup(track, config_used.time_of_day)
		await _frame_if_spread()  # far scenery and landmarks were one 0.3 s frame
		if _build_gone():
			return
		var landmark := Landmarks.new()
		landmark.name = "Landmarks"
		_world.add_child(landmark)
		landmark.setup(track)
		landmark.set_night(1.0 if tod.is_night() else (0.3 if config_used.time_of_day == "sunset" else 0.0))  # sunset: floodlights just on; at 0.6 the photo walls glowed flat yellow-white over the water
		await _step("bogaz_scenery", 0.92)
		if _build_gone():
			return
		# Licensed street fronts (CC BY models) replace the kit houses on the land side when the module is present.
		var fronts_script: String = PHOTO_FRONTS_SCRIPT if ResourceLoader.exists(PHOTO_FRONTS_SCRIPT) else STREET_FRONTS_SCRIPT
		if ResourceLoader.exists(fronts_script):
			var fronts: Node3D = (load(fronts_script) as GDScript).new() as Node3D
			fronts.name = "StreetFronts"
			_world.add_child(fronts)
			await fronts.call("setup", track, config_used.time_of_day)  # PhotoFronts gives frames back in a spread load
			if _build_gone():
				return
			await _step("fronts", 0.925)
			if _build_gone():
				return
			_skip_mirror_named(fronts, "Shops_")
		var dressing := EventDressing.new()  # race barriers with banners, flags, spectators, cafe terraces
		if Settings.get_preset_id() == "low":
			dressing.barriers_only = true  # Low: barriers and boards only, near range (draw budget)
			dressing.barrier_range_m = EVENT_BARRIER_RANGE_LOW_M
			dressing.low_life = true  # spectators and flags on the quay too, inside the same range
		dressing.open_side = -1.0  # the Bosphorus is on the left of the race direction: no barrier row along the open quay
		dressing.open_both = true  # nor along the cafe row on the land side: the boards hid the shop fronts
		dressing.open_keep_after_m = 0.0  # Bogaz: the mosque quay right after the start line stays open: a sponsor board stood in the mosque view (score 2026-12-11)
		dressing.name = "EventDressing"
		dressing.spread = _spread  # its ray placement and node builds then give physics frames back (the grid hold and countdown cover them)
		_world.add_child(dressing)
		dressing.setup(track, config_used.time_of_day)
	elif not dev_track_used and config_used.track_scene.contains(GalataDistrict.TRACK_KEY):
		await GalataDistrict.dress(_world, track, config_used.time_of_day, tod.is_night())
	elif not dev_track_used and PhotoFronts.has_set(config_used.track_scene):
		var rows := PhotoFronts.new()  # photo-textured rows replace the low kit buildings of the city tracks
		rows.name = "StreetFronts"
		_world.add_child(rows)
		await rows.setup(track, config_used.time_of_day)
	await _step("dressing", 0.93)
	if _build_gone():
		return
	ContactShadow.set_time_of_day(config_used.time_of_day)
	if _post_fx == null:
		_post_fx = PostFx.new()
		_post_fx.name = "PostFx"
		add_child(_post_fx)
	_post_fx.set_time_of_day(config_used.time_of_day)
	var race_env: WorldEnvironment = _world_environment()
	_post_fx.set_environment(race_env.environment if race_env != null else null)
	recorder = ReplayRecorder.new()
	recorder.name = "ReplayRecorder"
	_world.add_child(recorder)
	recorder.setup(cars)
	replay = null
	_apply_opponent_skills()
	_setup_player_driver()
	_make_camera()
	_make_near_miss()
	_make_moments()
	_apply_reflection()
	await _step("wire", 0.94)
	if _build_gone():
		return
	race.race_started.connect(_on_race_started)
	race.countdown_tick.connect(_on_countdown_tick)
	race.player_crossed.connect(_on_player_crossed)
	race.race_finished.connect(_on_race_finished)
	race.wrong_way_changed.connect(_on_wrong_way)
	_thermal.watch(race)
	hud.bind(player, race, track)
	hud.wait_for_countdown()
	if not is_instance_valid(_coach) and config_used.tutorial:
		_coach = OnboardingHints.attach(self, config_used, results_screen)  # How to play: a retry coaches again
	if is_instance_valid(_coach):
		_coach.bind(player, track)
	if dev_track_used:
		_ensure_watermark()
	_attach_optional()
	camera.snap()
	await _step("hud", 0.98)
	if _build_gone():
		return
	_preload_audio()
	await _step("audio", 1.0)
	if _build_gone():
		return
	await _hold_for_helpers()
	if _build_gone():
		return
	_building = false
	var key: String = warm_key(config_used)
	var headless: bool = DisplayServer.get_name() == "headless"
	var warm: bool = warmup_enabled and not headless and warm_needed(key, _warmed_key)
	_warm_pending_key = key if warm else ""
	if not warm:
		LoadingScreen.warmup_from = 0.0  # no warm-up card goes on from the loading bar this time
	elif _spread:
		LoadingScreen.warmup_from = lerpf(_load_from, 1.0, LOAD_BAR_SHARE)  # the warm-up goes on from where the build bar ended
	if warm:
		RaceWarmup.last_stats = {}
		RaceWarmup.start(self, track, self)  # route fly-through under the real lamps; holds the grid timer meanwhile
	elif _is_retry and not config_used.net_hold_grid:
		_grid_t = retry_grid_t()  ## a retry with no warm-up to run: short grid beat, then the countdown
	_is_retry = false
	if _pause_pending:
		_pause_pending = false
		_notification(NOTIFICATION_APPLICATION_PAUSED)
	if _spread and not warm:
		for _i: int in LOAD_CARD_HOLD_FRAMES:  # the card stays over the first pictures, as the warm-up's does
			if not is_inside_tree():
				return
			await get_tree().process_frame
		if is_instance_valid(_load_card):
			_load_card.queue_free()


## Spread build: waits (behind the card) until the track's helpers (street dressing, crowd, tram, guard wall...) finished their
## work, so no street pops in after GO and the warm-up sees the finished street. Capped: a helper that never ends must not hold the race.
func _hold_for_helpers() -> void:
	var city: CityBuilder = track as CityBuilder
	if city == null or not _spread or OS.get_cmdline_user_args().has("--no-helper-hold"):  # the switch is for before/after measurements
		return
	var t0: int = Time.get_ticks_msec()
	var saved_budget: int = CityBuilder.helper_budget_us
	CityBuilder.helper_budget_us = maxi(saved_budget, HELPER_HOLD_BUDGET_US)  # nothing else needs the frames now: the helpers take more of each
	while is_inside_tree() and not city.helpers_idle() and Time.get_ticks_msec() - t0 < HELPER_HOLD_MAX_MS:
		await get_tree().process_frame
	CityBuilder.helper_budget_us = saved_budget
	helper_wait_ms = Time.get_ticks_msec() - t0
	await _step("helpers_wait", 1.0)  # records the wait in load_steps
	helpers_pending_at_ready = city.helpers_pending + city.helper_holds
	if helpers_pending_at_ready > 0:
		push_warning("RaceScene: %d helpers still building after %d ms, starting anyway" % [helpers_pending_at_ready, helper_wait_ms])


## Grid timer a retry starts with: only RETRY_BEAT_S of the normal beat is left.
static func retry_grid_t() -> float:
	return GRID_BEAT_S - RETRY_BEAT_S


## What the warm-up compiles depends on these: the route, its direction, the hour and weather, the cars on the grid.
static func warm_key(c: RaceConfig) -> String:
	return "%s|%s|%s|%s|%s|%d" % [c.track_scene, c.reverse_route, c.time_of_day, c.weather, c.car_scene, c.opponent_count]


## True when a warm-up still has to run: nothing finished yet for this key.
static func warm_needed(key: String, warmed: String) -> bool:
	return key != warmed


## Per-track material and tree caches (textures) are kept while races repeat the same track (retry, day then night: the
## time-of-day apply/restore relies on the shared materials) and dropped when another track is built, so only one track's
## textures stay resident (mem_cross_track_x10: they rose by one track per new track).
static var _cached_track: String = ""


static func release_track_caches_for(track_scene: String) -> void:
	# Direct scene previews can populate caches before a race has registered a track.
	if track_scene.is_empty() or _cached_track != track_scene:
		MaterialLibrary.clear_cache()
		Greenery.clear_cache()
		RailPanels.clear_cache()
	_cached_track = track_scene


## The track scene when it exists and is a Track, else the development circuit.
func _load_track() -> Track:
	release_track_caches_for(config_used.track_scene)
	var given: PackedScene = preloaded_track if preloaded_track != null and preloaded_track.resource_path == config_used.track_scene else null
	preloaded_track = null  # used or not, the handover is released here
	if ResourceLoader.exists(config_used.track_scene):
		var packed: PackedScene = given if given != null else _track_packed if _track_packed != null and _track_packed.resource_path == config_used.track_scene else load(config_used.track_scene) as PackedScene
		_track_packed = packed  # kept while this scene lives: a retry would otherwise read the track from disk again (8 s on the desktop)
		if packed != null:
			var inst: Node = packed.instantiate()
			var t: Track = inst as Track
			if t != null:
				if "time_of_day" in t:
					t.set("time_of_day", tod.id)  # before _ready builds the environment
					if "weather" in t:
						t.set("weather", config_used.weather)
				dev_track_used = false
				return t
			inst.free()
			push_error("RaceScene: %s is not a Track scene, using the development circuit" % config_used.track_scene)
	dev_track_used = true
	return DevTrack.build()


## Keeps the track's own WorldEnvironment when it has one, else adds a plain dark one. Both get Settings applied.
func _ensure_environment() -> void:
	var existing: WorldEnvironment = track.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if existing != null and existing.environment != null:
		Settings.apply_to_environment(existing.environment)
		tod.apply_after_settings(existing.environment)
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ENV_BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ENV_AMBIENT
	env.ambient_light_energy = ENV_AMBIENT_ENERGY
	var we := WorldEnvironment.new()
	we.name = "DefaultEnvironment"
	we.environment = env
	_world.add_child(we)
	Settings.apply_to_environment(env)


## The spec a rival drives: a private copy with the loose-car settings floored at the lowest values the other cars use.
## The AI never asks for a drift, and a car that drifts at 14 degrees of slip with little yaw damping (the Blackridge
## Ironclad: a drift car for the player) spun and was reset 10 to 21 times in a three-lap city race (career bot log,
## 2026-11-29); with the floors it is 1 to 2. The player's own car is never passed through here.
static func rival_spec(spec: CarSpec) -> CarSpec:
	var out: CarSpec = spec.duplicate() as CarSpec
	out.yaw_damping = maxf(out.yaw_damping, RIVAL_YAW_DAMPING_MIN)
	out.drift_entry_slip_deg = maxf(out.drift_entry_slip_deg, RIVAL_DRIFT_ENTRY_SLIP_MIN_DEG)
	out.drift_entry_speed_kmh = maxf(out.drift_entry_speed_kmh, RIVAL_DRIFT_ENTRY_SPEED_MIN_KMH)
	return out


## Reserve the actual driver's car and the leader before filling the other seats.
static func grid_models(cfg: RaceConfig, count: int) -> Array[Dictionary]:
	var grid: Array[Dictionary] = []
	if count <= 0:
		return grid
	var player_id := CarCatalog.race_car_id()
	for entry: Dictionary in CarCatalog.cars:
		if CarCatalog.scene_path(entry["id"]) == cfg.car_scene:
			player_id = entry["id"]
			break
	var classes := cfg.rival_class
	if classes.is_empty() and player_id == CarCatalog.STARTER:
		classes = "street,muscle"
	var seed_value := hash(cfg.event_id)
	var planned := CarCatalog.rival_models(count, seed_value, classes, player_id)
	var ids: Array[String] = []
	for option: Dictionary in planned + CarCatalog.rival_models(5, seed_value, "", player_id):
		var id: String = option["id"]
		if id != player_id and not ids.has(id):
			ids.append(id)
	for id: String in CarCatalog.available_ids():
		if id != player_id and not ids.has(id):
			ids.append(id)
	if not cfg.boss_rival_key.is_empty():
		var boss := DistrictCatalog.boss_setup(cfg.event_id)
		if not boss.is_empty():
			var leader: String = boss["car"]
			if not ids.has(leader):
				leader = ids[0]
			ids.erase(leader)
			grid.append({"id": leader, "scene": CarCatalog.scene_path(leader), "spec": CarCatalog.spec_path(leader), "tune": boss["tune"]})
	if cfg.rival_mix:
		var seat := grid.size()
		for i: int in range(seat, count):
			var id := ids[(i - seat) % ids.size()]
			grid.append({"id": id, "scene": CarCatalog.scene_path(id), "spec": CarCatalog.spec_path(id), "pace": planned[i]["spec"]})
	return grid


func _spawn_cars() -> void:
	var spec: CarSpec = load(config_used.car_spec_path) as CarSpec
	cars.clear()
	_car_paint.clear()
	_names = PackedStringArray()
	var opponents: int = 0 if config_used.net_hold_grid else clampi(config_used.opponent_count, 0, MAX_OPPONENTS)  ## net: remote players are spawned by NetRaceGlue
	var rivals := grid_models(config_used, opponents)
	var worn: Array[Color] = [_player_paint()]
	for i: int in opponents:
		var r_scene: String = config_used.car_scene
		var r_spec: CarSpec = spec
		if i < rivals.size():
			var loaded: CarSpec = load(str(rivals[i]["spec"])) as CarSpec
			if loaded != null:
				r_scene = str(rivals[i]["scene"])
				r_spec = loaded
				if rivals[i].has("tune"):
					var lv: int = rivals[i]["tune"]
					r_spec = GarageStats.tuned_spec(loaded, {"engine": lv, "tires": lv, "nitro": lv, "weight": lv})
				elif rivals[i]["pace"] != rivals[i]["spec"]:
					# A wider selection must not put a full-power hypercar in the starter field.
					var pace := load(rivals[i]["pace"]) as CarSpec
					# Geared cars use torque and ratios, not engine_force. Keep the seat's full tuning.
					r_spec = pace.duplicate() as CarSpec
					r_spec.display_name = loaded.display_name
					r_spec.body_size = loaded.body_size
					r_spec.wheelbase = loaded.wheelbase
					r_spec.track_front = loaded.track_front
					r_spec.track_rear = loaded.track_rear
					r_spec.wheel_radius_front = loaded.wheel_radius_front
					r_spec.wheel_radius_rear = loaded.wheel_radius_rear
		var r_paint: Color = config_used.opponent_paint(i)
		if i < rivals.size():
			r_paint = BrandPaint.apart(BrandPaint.maker_paint(str(rivals[i]["id"]), r_paint), worn)  # rivals wear their maker's colours
		worn.append(r_paint)
		var car: ArcadeCar = CarFactory.create(r_scene, rival_spec(r_spec), r_paint)
		_car_paint[car] = r_paint
		_add_car(car)
		await _frame_if_spread()  # entering the tree builds the model (first car 0.35 s cold): its dressing gets the next frame
		if _build_gone():
			return
		_dress_car(car, true)
		_names.append(_opponent_name(i))
		await _step("car_%d" % i, 0.73 + 0.15 * float(i + 1) / float(opponents + 1))
		if _build_gone():
			return
	# Apply purchased upgrades only to the actual selected, owned player car, never to rivals or dev mules.
	var selected: String = GameState.get_selected_car()
	var use_setup: bool = config_used.use_garage_paint and GameState.has_car(selected) and config_used.car_scene == CarCatalog.scene_path(selected) and config_used.car_spec_path == CarCatalog.spec_path(selected)
	var player_spec: CarSpec = spec
	if use_setup and not config_used.net_hold_grid and spec != null:
		player_spec = GarageStats.tuned_spec(spec, GameState.get_setup(selected)["upgrades"])
	player = CarFactory.create(config_used.car_scene, player_spec, _player_paint())
	_car_paint[player] = _player_paint()
	_add_car(player)
	await _frame_if_spread()
	if _build_gone():
		return
	_dress_car(player, false)
	Cockpit.attach(player)
	if use_setup:
		var setup: Dictionary = GameState.get_setup(selected)
		CarMaterials.set_rim_color(player, Color.from_string(str(setup["rim_color"]), CarMaterials.DEFAULT_RIM))
	var pname: String = config_used.player_name
	if pname == GameState.DEFAULT_DRIVER_NAME:  # the profile name (set in the main menu) replaces the config default
		pname = GameState.get_driver_name()
	_names.append(pname)
	dev_car_used = bool(player.get_meta("dev_car", false))
	await _step("car_player", 0.9)


## One frame in a spread build, nothing otherwise (a plain build stays synchronous).
func _frame_if_spread() -> void:
	if _spread and is_inside_tree():
		await get_tree().process_frame


func _add_car(car: ArcadeCar) -> void:
	_world.add_child(car)
	if _spread:
		car.set_frozen_for_grid(true)  # frames pass before RaceManager.setup puts it on the grid: it must not fall meanwhile
	cars.append(car)


## What a car gets after it entered the tree: plate, LOD switch distances, paint layers, audio, FX.
func _dress_car(car: ArcadeCar, rival: bool) -> void:
	for key: String in CITY_PLATES:
		if config_used.track_scene.contains(key):
			CarMaterials.set_plate_picture(car, load(String(CITY_PLATES[key]) % ((cars.size() - 1) % 8)) as Texture2D)
	var lod: CarLod = _car_lod(car)
	if lod != null:
		var phone: bool = GraphicsPreset.is_phone_profile()
		if rival:
			lod.lod1_start_m = config_used.rival_lod1_start_m
			lod.lod2_start_m = config_used.rival_lod2_start(Settings.get_preset_id(), phone)
			if Settings.get_preset_id() == "low":
				lod.lod1_start_m = config_used.rival_lod1_start_low_m
				lod.lod3_start_m = config_used.rival_lod3_start_low_m
		if Settings.get_preset_id() == "low":
			# Low: hard switches, so one car never draws two LODs. Rivals skip LOD0 (74-112k triangles; LOD1 is 20-28k).
			# The player keeps LOD0 (its LOD1 loses the plate, the carbon and the round exhaust in the chase view).
			# Every car takes its imported mesh LODs sooner (the player body 25k -> 12.5k at chase distance); off the phone
			# profile the player does not: the hero car fills the chase view and a desktop GPU has room for it.
			# Script switching: one LOD root per car, chosen from the car origin (engine ranges switch each mesh on its own centre).
			lod.fade_margin_m = 0.0
			lod.script_switch = true
			if rival or phone:
				lod.mesh_lod_bias = CAR_MESH_LOD_BIAS_LOW
			if rival:
				lod.min_lod = 1
		elif rival and phone:
			# Phone profile, Medium/High: rivals switch like on Low, one LOD root at a time from the car origin. The 2 m dither
			# band drew a rival's LOD1 and LOD2 together (Bogaz High launch: the 22 m grid rival, fx/perf).
			lod.fade_margin_m = 0.0
			lod.script_switch = true
			lod.lod3_start_m = config_used.rival_lod3_start_phone_m
		lod.mirror_lod3 = rival and phone  # the road mirror shows rivals from LOD2 (near) and LOD3, not LOD1 and LOD2
		lod.set_forced(lod.force_lod)  # rewrites the visibility ranges with the new switch distances
		lod.build_mirror_lod()
		if not rival:
			_cheap_player_mirror(lod)
		# The mirror-only copies are never drawn by the race camera: they must not cast a second sun shadow beside the real LOD.
		for n: Node in lod.find_children("*", "MeshInstance3D", true, false):
			var cm: MeshInstance3D = n as MeshInstance3D
			if cm.layers == CarLod.MIRROR_LAYER_BIT and cm.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:  # not a shadow proxy
				cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod != null and not tod.is_night() and tod.sun_shadows and Settings.get_preset_id() != "low":
		lod.add_shadow_proxy()  # sun shadow from the 7k-triangle LOD2: every LOD0 cast cost about 25k primitives per car
	if lod != null and tod.rain:
		CarMaterials.set_wet(lod, true, Settings.get_preset_id() == "low")  # rain beads on the clear coat
	if lod != null and Settings.get_preset_id() == "low" and tod.is_night():
		CarMaterials.set_edge_sheen(lod, CarMaterials.EDGE_SHEEN_LOW)  # no mirror pass on Low: a one-pass grazing sheen instead
	var pano_path: String = _night_pano_path() if (tod.is_night() or config_used.time_of_day == "sunset") else STREET_PANO_DAY
	if lod != null and ResourceLoader.exists(pano_path):
		# the street in the paint (TimeOfDay per hour), folded into the paint's own pass so Low has it too (no second draw of the body)
		CarMaterials.layer_paint(lod, load(pano_path) as Texture2D, tod.car_reflection, 2.5, tod.car_reflection_highlight, 0.0, CarMaterials.STREET_STRIP if tod.is_night() else 0.0, CarMaterials.STREET_ROAD_DAMP if tod.is_night() else 1.0,
				CarMaterials.PAINT_DEPTH, CarMaterials.PAINT_FLAKE_STRENGTH, CarMaterials.STREET_TINT, tod.car_sun_glare)
	if lod != null and not rival and config_used.use_garage_paint:
		var finish := GameState.get_paint_finish(GameState.get_selected_car())
		if finish != "gloss":
			CarMaterials.set_finish(lod, finish)
	elif lod != null and not rival and config_used.event_id == RaceConfig.STORE_DRIVE_ID and IapCatalog.is_vip_paint(config_used.player_paint):
		CarMaterials.set_finish(lod, "metallic")
	# Engine, tyres, nitro and impacts; rivals get the cheaper, quieter positional set.
	var audio := CarAudio.new()
	audio.name = "CarAudio"
	audio.is_player = not rival
	ContactShadow.attach(car, true)  # soft grounding blob: the Mobile renderer has no ambient occlusion
	if Settings.get_preset_id() != "low":
		var spray := WheelSpray.new()  # tyre spray on the wet road; only the player and the two nearest rivals emit
		spray.name = WheelSpray.NODE_NAME
		car.add_child(spray)
		spray.set_wetness(tod.audio_wetness)
		var glow := Underglow.new()
		glow.name = "Underglow"
		glow.player_light = not rival
		if rival:
			glow.color = UNDERGLOW_RIVAL[cars.size() % UNDERGLOW_RIVAL.size()]
		car.add_child(glow)
		glow.apply_time_of_day(config_used.time_of_day)
	audio.wetness = tod.audio_wetness  # night: the city road is always wet (rain or not, the asphalt shader is wet)
	# Authored control_offsets_m at cobble_cp in the two road meshes. TaksimStreet swaps every section.
	if not rival:
		match config_used.track_scene:
			EventCatalog.TRACK_GALATA:
				_stone_span = Vector2(987.083, 1437.617)
				_stone_audio = audio
			EventCatalog.TRACK_BOGAZ:
				_stone_span = Vector2(908.224, 1521.416)
				_stone_audio = audio
			EventCatalog.TRACK_TAKSIM:
				audio.on_setts = true
	car.add_child(audio)
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		# Not the mirror-only copy: bit 19 would put it in the main camera's view. The fill lights see its own layer instead.
		if mi.layers & CarLod.MIRROR_LAYER_BIT == 0:
			mi.layers = mi.layers | (1 << CAR_FILL_LAYER)
	if ResourceLoader.exists(FX_CAR_SCENE):
		var fx: Node = (load(FX_CAR_SCENE) as PackedScene).instantiate()
		if fx is CarFx:
			var cfx: CarFx = fx as CarFx
			cfx.lamp_pools = rival  # rivals light the wet road with pools, the player keeps two spots
			cfx.headlights_on = tod.headlights_on and (not rival or Settings.get_preset_id() != "low")  # sunset and night; no rival lamps on Low
			cfx.wet_road = tod.audio_wetness > 0.0  # night roads are wet: the nitro pool is full only there
		car.add_child(fx)
		# Smoke, sparks and flames are particles: they must not be drawn again in the sun's shadow pass.
		for g: Node in fx.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _car_lod(car: ArcadeCar) -> CarLod:
	var visual: Node = car.get_node_or_null(CarFactory.VISUAL_NAME)
	if visual == null:
		return null
	for c: Node in visual.get_children():
		if c is CarLod:
			return c as CarLod
	return null


## Boss races: the boss rival holds seat 0. The other seats take the name list rotated by the event id, so a grid keeps
## its order on a retry but two events do not start with the same names in the same order.
func _opponent_name(index: int) -> String:
	var boss: bool = not config_used.boss_rival_key.is_empty()
	if boss and index == 0:
		return I18n.t(config_used.boss_rival_key)
	var names: PackedStringArray = ISTANBUL_NAMES if config_used.track_scene.contains("istanbul") else config_used.opponent_names
	if names.is_empty():
		return "Driver %d" % (index + 1)
	var seat: int = index - 1 if boss else index
	return names[posmod(seat + posmod(hash(config_used.event_id), names.size()), names.size())]


## Settings.difficulty_mult() scales the opponents' skill (one table, in Settings), capped at SKILL_CAP.
## Personalities are derived per driver from its noise seed: same skill, different line, risk, nitro and defence.
func _apply_opponent_skills() -> void:
	var mult: float = Settings.difficulty_mult()
	for i: int in cars.size() - 1:
		var d: AIDriver = cars[i].get_node_or_null(AI_NAME) as AIDriver
		if d != null:
			var ev: Dictionary = EventCatalog.find(config_used.event_id)
			# Keep full grids in lane through the first bend. Traffic needs room to pass earlier.
			if not config_used.reverse_route and cars.size() >= 6 and not config_used.traffic_enabled:
				match config_used.track_scene:
					EventCatalog.TRACK_TAKSIM:
						d.grid_hold_m = 250.0
					EventCatalog.TRACK_DOLAPDERE:
						d.grid_hold_m = 300.0
			configure_rival(d, config_used.opponent_skill(i) * mult, EventCatalog.is_boss(config_used.event_id), float(ev.get("rubber", 0.0)), float(ev.get("rubber_gap", 0.0)), float(ev.get("lead_ease", BOSS_LEAD_EASE)), ev)


## The production setup of one rival driver: the scaled skill, a personality from its noise seed, the cover move,
## launch room, a wider pass and the held-car pass rule. The boss keeps its own rubber band. Static so a test can
## drive the same setup without building a whole RaceScene.
## "tune" is the event row: its optional keys (leader_ease, hunt, pack_end, chase_speed, defence_shift, defence_hold) switch on the race-tension
## settings of the first three career races (directive #055 B); a row without them keeps the base behaviour. Bosses ignore them.
static func configure_rival(d: AIDriver, skill: float, boss: bool = false, rubber: float = 0.0, rubber_gap: float = 0.0, lead_ease: float = BOSS_LEAD_EASE, tune: Dictionary = {}) -> void:
	d.skill = minf(skill, SKILL_CAP)
	d.personality = true
	d.defence_shift = RIVAL_DEFENCE_SHIFT
	d.start_gap_m = RIVAL_START_GAP_M
	d.overtake_shift = RIVAL_OVERTAKE_SHIFT
	d.chase_far_gain = RIVAL_CHASE_FAR_GAIN
	d.attack_s = RIVAL_ATTACK_S
	# A rival held to the speed of the car ahead still sees it as slower when it is below the lap's target speed:
	# without this the follower matches the queue's speed and never pulls out.
	d.pass_held = true
	d.derive_personality()
	if boss:
		d.attack_s = BOSS_ATTACK_S
		d.rubber_band_max = BOSS_RUBBER_BAND_MAX
		d.lead_ease_max = lead_ease
	elif rubber > 0.0:
		# skill x band stays under 0.98 of the planned speed (before the 2 % early pack boost, which fades by 14 s): a catching rival stays beatable by a clean lap
		d.rubber_band_max = clampf(minf(rubber, 0.98 / maxf(d.skill, 0.01) - 1.0), 0.0, rubber)
		if rubber_gap > 0.0:
			d.rubber_band_gap = rubber_gap
	if not boss:
		if tune.is_empty():
			tune = RIVAL_DEFAULT_TUNE
			d.skill = minf(d.skill * RIVAL_DEFAULT_SKILL, SKILL_CAP)  # no event row (quick race, test and capture setups): the same bounded tension as the first three races
		d.leader_ease_max = float(tune.get("leader_ease", 0.0))
		d.hunt_gain = float(tune.get("hunt", 0.0))
		d.hunt_from_s = float(tune.get("hunt_from", d.hunt_from_s))
		d.hunt_range_m = float(tune.get("hunt_range", d.hunt_range_m))
		d.pack_end_s = float(tune.get("pack_end", d.pack_end_s))
		d.chase_speed = minf(d.chase_speed, float(tune.get("chase_speed", d.chase_speed)))  # 0.98: with the 2 % pack boost a chasing rival stays at or under its planned speed
		d.defence_shift = float(tune.get("defence_shift", d.defence_shift))
		d.defence_hold_s = float(tune.get("defence_hold", d.defence_hold_s))


## Autopilot: an AIDriver on the player. Otherwise keyboard, controller and touch through PlayerDriver.
func _setup_player_driver() -> void:
	player_ai = null
	if config_used.autopilot:
		player_ai = AIDriver.new()
		player_ai.name = AI_NAME
		player_ai.skill = config_used.autopilot_skill
		player_ai.pass_held = true  # a stand-in for a person who goes for places: cars held to a pace still get passed
		player_ai.grid_hold_m = AUTOPILOT_GRID_HOLD_M
		player_ai.launch_react_max_s = 0.0  # the rivals' launch variance is theirs; the stand-in launches clean
		player_ai.launch_grip_var = 0.0
		player.add_child(player_ai)
		player_ai.setup(track)
		player_ai.set_traffic(cars)
		player_ai.set_ambient(_ambient)
		_default_nitro_gap = player_ai.nitro_min_gap_ms
		_default_nitro_curvature = player_ai.nitro_max_curvature
		return
	if config_used.traffic_enabled and not config_used.net_hold_grid:
		_align_player_grid()
	var pd := PlayerDriver.new()
	pd.name = "PlayerDriver"
	player.add_child(pd)
	pd.set_track(track)
	# reset_car is handled once, in _unhandled_input, for both driver paths (PlayerDriver's signal is not wired).
	if ResourceLoader.exists(TOUCH_SCENE):
		_touch = (load(TOUCH_SCENE) as PackedScene).instantiate()
		hud.add_child(_touch)
		(_touch as TouchControls).bind(pd)
		(_touch as TouchControls).pause_pressed.connect(_on_touch_pause)


## On a curved grid a tangent can point out of the starting column into oncoming traffic.
## Aim one grid row beyond the stripe so both launch timings clear it. Never steer after GO.
func _align_player_grid() -> void:
	var origin := player.global_position
	var lat := track.get_lateral_offset(origin)
	var exit_s := track.get_finish_s() + 15.0
	var right := track.get_tangent_at(exit_s).cross(Vector3.UP).normalized()
	var along := track.get_point_at(exit_s) + right * lat - origin
	along.y = 0.0
	var forward := -player.global_basis.z
	# Keep the authored heading for a straight, an inward drift or a sharp corner.
	if lat * along.dot(player.global_basis.x) >= 0.0 or forward.angle_to(along) > deg_to_rad(5.0):
		return
	player.global_basis = Basis.looking_at(along)
	player.reset_physics_interpolation()


## Gap audit row 15: close rival passes at speed whoosh and give a buzz (race/near_miss.gd).
func _make_near_miss() -> void:
	var nm := NearMiss.new()
	nm.name = "NearMiss"
	_world.add_child(nm)
	var rivals: Array[Node3D] = []
	for c: ArcadeCar in cars:
		if c != player:
			rivals.append(c)
	for t: TrafficCar in _ambient:
		rivals.append(t)
	nm.setup(player, rivals, race)
	nm.near_miss.connect(_on_near_miss)


## Race moments (race/knockdown.gd, slipstream.gd, slow_mo.gd). Never online, never in a pursuit (police are not rivals).
func _make_moments() -> void:
	_slow_mo = SlowMo.new()
	_slow_mo.name = "SlowMo"
	_world.add_child(_slow_mo)
	if config_used.net_hold_grid:
		return
	var rivals: Array[ArcadeCar] = []
	for c: ArcadeCar in cars:
		if c != player:
			rivals.append(c)
	var slip := Slipstream.new()
	slip.name = "Slipstream"
	_world.add_child(slip)
	slip.setup(player, rivals, race)
	_slip = slip
	if config_used.pursuit:
		return
	var kd := Knockdown.new()
	kd.name = "Knockdown"
	_world.add_child(kd)
	kd.setup(player, rivals, track, race)
	kd.knocked_down.connect(_on_knockdown)


## The player flattened a rival: its name on the call-out band, then a short slow motion.
func _on_knockdown(rival: ArcadeCar, _contact: Vector3) -> void:
	var i: int = cars.find(rival)
	var who: String = _names[i] if i >= 0 and i < _names.size() else I18n.t("hud.rival")
	hud.show_moment(I18n.t("hud.knockdown") % who.to_upper())
	_slow_mo.trigger(KNOCKDOWN_SLOW_SCALE, KNOCKDOWN_SLOW_S)


## A close pass pays a little nitro; the HUD says so.
func _on_near_miss(_car: Node3D, _lateral_m: float) -> void:
	player.nitro_amount = minf(player.nitro_amount + NEAR_MISS_NITRO, 1.0)
	hud.show_near_miss()


## Orbit over the grid, chase at GO. The chase camera follows the player only.
func _make_camera() -> void:
	camera = ChaseCamera.new()
	camera.name = "ChaseCamera"
	_world.add_child(camera)
	camera.set_target(player)
	camera.set_mode(ChaseCamera.Mode.ORBIT)
	camera.cull_mask &= ~CarLod.MIRROR_LAYER_BIT
	camera.make_current()
	# Cars are dark silhouettes at night without this. Cool, low, no shadow; it sees only the car layer.
	var fill := OmniLight3D.new()
	fill.name = FILL_LIGHT_NAME
	fill.light_color = tod.car_fill_color if tod.car_fill_color.a > 0.0 else config_used.car_fill_color
	fill.light_energy = config_used.car_fill_energy * tod.car_fill_scale
	fill.omni_range = config_used.car_fill_range_m
	if tod.is_night():
		fill.omni_attenuation = 0.1  # Keep dark bodywork visible at chase distance.
		fill.light_specular = 0.12  # Preserve the street reflections without a camera hotspot.
	fill.light_cull_mask = CAR_LIGHT_MASK
	fill.shadow_enabled = false
	camera.add_child(fill)
	# Directional, camera-relative: shines from beyond the car toward the lens and down, on the car layer only.
	var rim := DirectionalLight3D.new()
	rim.name = RIM_LIGHT_NAME
	rim.light_color = tod.car_rim_color if tod.car_rim_color.a > 0.0 else config_used.car_rim_color
	rim.light_energy = config_used.car_rim_energy * tod.car_rim_scale
	rim.light_specular = 0.0  # diffuse only, as the garage's fill: even at 0.25 its mirror image burned a white spot into the player's roof all night
	rim.light_cull_mask = CAR_LIGHT_MASK
	rim.shadow_enabled = false
	var el: float = deg_to_rad(config_used.car_rim_elevation_deg)
	rim.basis = Basis.looking_at(Vector3(0.0, -sin(el), cos(el)), Vector3.UP)
	camera.add_child(rim)


## Bogaz: the near-field 3D storefronts leave the wet-road mirror. The facade picture's own shop band (with its night
## glow map) still reflects. Measured at the race-start peak (draw_breakdown --track=bogaz --at=1, High desktop,
## 2026-12-08): the street fronts' mirror share went 13.4k -> 12.1k primitives.
func _skip_mirror_named(root: Node, prefix: String) -> void:
	for n: Node in root.find_children(prefix + "*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		gi.layers = (gi.layers & ~1) | MIRROR_SKIP_BIT


## Small street furniture, dressing and parked cars move from the default layer to the mirror-skip layer (the real cameras see both).
## Signs, lamps, buildings and cars stay in the mirror: the neon streaks on the wet road are the look.
func _tag_mirror_skipped() -> void:
	for n: Node in track.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		var skip: bool = false
		for part: String in MIRROR_SKIP_PROPS:
			if gi.name.contains(part):
				skip = true
				break
		for part: String in MIRROR_KEEP_PROPS:
			if gi.name.contains(part):
				skip = false
		if not skip:
			var root: Node = gi.get_parent()
			while root != null and root != track and not skip:
				skip = MIRROR_SKIP_ROOTS.has(String(root.name))
				root = root.get_parent()
		if skip:
			gi.layers = (gi.layers & ~1) | MIRROR_SKIP_BIT  # a mirror camera skipping this bit must find no other it includes
			continue
		# Buildings: the mirror never needs the detailed LOD0 (it doubled 8 000 triangles per near house). LOD0 leaves the
		# mirror and a mirror-only copy of LOD1 covers the near range instead.
		var lod_name: String = _lod_ancestor(gi)
		if lod_name == "LOD0":
			gi.layers = (gi.layers & ~1) | MIRROR_SKIP_BIT
		elif lod_name == "LOD1" and gi is MeshInstance3D and gi.visibility_range_begin > 0.0:
			var copy: MeshInstance3D = gi.duplicate() as MeshInstance3D
			copy.name = String(gi.name) + "_mirror"
			copy.layers = CarLod.MIRROR_LAYER_BIT
			copy.visibility_range_end = gi.visibility_range_begin
			copy.visibility_range_begin = 0.0
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gi.get_parent().add_child(copy)


## The player car in the wet road mirror: the 7k-tri LOD2 copy at every distance. The LOD1 copy (about 20k primitives)
## only showed a blurred reflection of the car 5 m behind the camera. Rivals keep the mirror LOD1/LOD2 split.
func _cheap_player_mirror(lod: CarLod) -> void:
	var copy1: Node3D = lod.get_mirror_lod()
	var copy2: Node3D = lod.find_child(CarLod.MIRROR_LOD2_NAME, true, false) as Node3D
	if copy1 == null or copy2 == null:
		return
	copy1.visible = false
	copy2.visible = true
	for n: Node in copy2.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		mi.visibility_range_begin = 0.0
		mi.visibility_range_end = lod.lod2_start_m


## "LOD0" / "LOD1" / "LOD2" when the node is a building LOD mesh or sits under one, else "".
func _lod_ancestor(n: Node) -> String:
	var p: Node = n  # the builder names the mesh itself LOD0/LOD1; split pieces sit under it
	while p != null and p != track:
		var nm: String = p.name
		if nm.length() == 4 and nm.begins_with("LOD"):
			return nm
		p = p.get_parent()
	return ""


## Wet road meshes (M_Asphalt on wet_asphalt.gdshader) go on the road layer, which the mirror skips. MultiMeshes too: the
## Bogaz tram rail props (a MultiMesh per kit piece, M_Cobble bed) stayed on layer 0, so the High mirror drew a material
## that samples its own render target ("same texture in framebuffer attachment and a uniform", 33 times per warm-up).
func _collect_road() -> void:
	for n: Node in track.find_children("*", "GeometryInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
		var mesh: Mesh = mi.mesh if mi != null else (mmi.multimesh.mesh if mmi != null and mmi.multimesh != null else null)
		if mesh == null:
			continue
		var gi: GeometryInstance3D = n as GeometryInstance3D
		var is_road: bool = false
		for s: int in mesh.get_surface_count():
			var mat: Material = mi.get_surface_override_material(s) if mi != null else null
			if mat == null:
				mat = gi.material_override if gi.material_override != null else mesh.surface_get_material(s)
			if _is_asphalt(mat):
				is_road = true
				if not _road_mats.has(mat):
					_road_mats.append(mat as ShaderMaterial)
		if is_road:
			gi.layers = ROAD_LAYER_BIT


## Share of the asphalt's speed streak (wet_asphalt speed_streak): 0 up to 85 km/h (65 until the night of 2026-12-14: with nitro the
## road was all lines at 84 km/h in the bumper view), full at 162: clear at the
## 130 of the first race, all of it at 170; burning nitro
## counts as 25 km/h more. None with reduced motion "off".
static func road_streak_for(speed_kmh: float, nitro: bool = false) -> float:
	return 0.0 if Settings.reduced_motion == "off" else smoothstep(85.0, 162.0, speed_kmh + (25.0 if nitro else 0.0))


## Strength of the road streak at its full value: 1.0 until 2026-12-15, when the owner found the game too fast on the iPhone.
const ROAD_STREAK_GAIN: float = 0.35


## Writes the streak to the road materials (one or two, shared by every piece) in steps of 2 %, not every frame.
func _set_road_streak(v: float) -> void:
	_road_streak = v
	var q: float = snappedf(v, 0.02)
	if q == _road_streak_set:
		return
	_road_streak_set = q
	for m: ShaderMaterial in _road_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("speed_streak", q * ROAD_STREAK_GAIN)


func _is_asphalt(mat: Material) -> bool:
	var sm: ShaderMaterial = mat as ShaderMaterial
	return sm != null and (sm.resource_name == ASPHALT_MATERIAL_NAME or sm.resource_name == "M_Cobble") and sm.shader != null and sm.shader.resource_path == ASPHALT_SHADER_PATH


## High only. Medium has no mirror: it relies on the GGX lamp streaks and reflection probes of wet_asphalt.
## The mirror on High re-renders every second frame (the road reflection is stable between frames).
func _apply_reflection() -> void:
	var preset_id: String = Settings.get_preset_id()
	if preset_id != "high" or _road_mats.is_empty() or not tod.road_mirror:
		_release_reflection()
		_apply_low_road_pano(preset_id == "low")
		return
	_apply_low_road_pano(false)
	if _reflection == null:
		_reflection = PlanarReflection.new()
		_reflection.name = REFLECTION_NAME
		_world.add_child(_reflection)
		for m: ShaderMaterial in _road_mats:
			_reflection.add_target_material(m)
	_reflection.resolution_fraction = config_used.reflection_fraction_high
	_reflection.max_distance_m = config_used.reflection_max_distance_phone_m if GraphicsPreset.is_phone_profile() else config_used.reflection_max_distance_m
	_reflection.mesh_lod_threshold = config_used.reflection_mesh_lod_threshold_high
	_reflection.every_second_frame = true
	_on_thermal_load_changed(Settings.thermal_load_reduced)


func _on_thermal_load_changed(reduced: bool) -> void:
	if is_instance_valid(_reflection):
		_reflection.set_enabled(not _results_up and not reduced)
	if not _results_up and is_instance_valid(player):
		WheelSpray.update_nearest(cars, player, 0 if reduced else 2)


## The night street picture (street_pano_<track>_night.jpg when the district has one).
func _night_pano_path() -> String:
	var district_pano: String = "res://assets/vehicles/shared/street_pano_%s_night.jpg" % config_used.track_scene.get_file().get_basename()
	return district_pano if ResourceLoader.exists(district_pano) else STREET_PANO


## Loads the music GO will start (and the chase track when police can join) and the car one-shots behind the card, not
## in the racing frames (docs/release/STARTUP_HITCH_AUDIT_2026-12-08.md, 2b).
func _preload_audio() -> void:
	for id: StringName in [&"countdown_beep", &"countdown_go", &"ui_confirm", &"cash_tick", &"race_finish_sting"]:
		AudioLib.get_stream(id)
	var mp: MusicPlayer = MusicPlayer.get_instance()
	if mp != null:
		mp.prepare_race()
	if config_used.pursuit:
		AudioLib.get_stream(MusicPlayer.PURSUIT_TRACK)
	for id: StringName in CarAudio.ONE_SHOTS:
		AudioLib.get_stream(id)


## Low preset, wet night: the road has no mirror, so it reflects the night street picture instead (wet_asphalt pano_strength).
func _apply_low_road_pano(on: bool) -> void:
	on = on and tod.is_night() and tod.road_wetness > 0.0
	var pano: Texture2D = load(_night_pano_path()) as Texture2D if on else null
	for m: ShaderMaterial in _road_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("pano_reflection", pano)
			m.set_shader_parameter("pano_strength", LOW_NIGHT_PANO_STRENGTH if pano != null else 0.0)
	# the real lamps, shop fronts and tail lamps in view streak on the film (wet_asphalt road_light_*): no draw
	var feed: RoadLightFeed = _world.get_node_or_null("RoadLightFeed") as RoadLightFeed if _world != null else null
	if pano != null and feed == null and _world != null:
		feed = RoadLightFeed.new()
		feed.name = "RoadLightFeed"
		_world.add_child(feed)
		feed.setup(track, _world, cars, _road_mats)
	elif pano == null and feed != null:
		feed.queue_free()  # its _exit_tree switches the streaks off


func _release_reflection() -> void:
	for m: ShaderMaterial in _road_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("planar_enabled", 0.0)
	if _reflection != null:
		_reflection.set_enabled(false)
		_reflection.get_parent().remove_child(_reflection)  ## out of the tree now, so it is gone at once
		_reflection.queue_free()
	_reflection = null


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GRAPHICS:
		_apply_mesh_lod()
	if section == Settings.SECTION_GRAPHICS and track != null and _world != null:
		_apply_reflection()
		# Bloom option from the pause menu: re-apply the glow (absolute from the preset, so repeating it is safe).
		var we: WorldEnvironment = _world_environment()
		if we != null and we.environment != null:
			Settings.apply_to_environment(we.environment)
			if we.get_parent() != _world:
				tod.apply_after_settings(we.environment)


## The race's WorldEnvironment: the track's own, else the default one _ensure_environment adds.
func _world_environment() -> WorldEnvironment:
	var we: WorldEnvironment = track.find_child("WorldEnvironment", true, false) as WorldEnvironment
	return we if we != null else _world.get_node_or_null("DefaultEnvironment") as WorldEnvironment


## The race camera takes the preset's mesh LOD error (GraphicsPreset.race_mesh_lod_threshold); menus and the garage
## share the root viewport, so leaving the race puts the engine default back.
func _apply_mesh_lod() -> void:
	get_viewport().mesh_lod_threshold = Settings.get_preset().race_mesh_lod_threshold


func _exit_tree() -> void:
	Settings.set_race_active(false)
	_set_road_streak(0.0)  # the menus draw the same shared asphalt
	release_preloaded_track()
	# Wheel batches pin source meshes by instance ID. A fresh grid gets new IDs,
	# so keep the batches for retries only. Live wheels retain their own meshes.
	if config_used != null:
		CarWheelBatch.clear_cache()
		if release_on_exit:
			# leaving the race: the track's textures go with it once this scene is freed, not before (cleared while its nodes
			# still existed, a material's last reference was a node being freed, and the renderer met the freed material while
			# it freed that node's instance: engine errors in CI); and not when the next race is already the current scene
			# (Router.reload), which keeps the caches the way an in-scene retry does
			var tree: SceneTree = get_tree()
			if tree != null:
				_release_when_freed(tree, weakref(self))
	if get_viewport() != null:
		get_viewport().mesh_lod_threshold = 1.0


## Mirror plane eases to the road height under the car (ray down from the car, world layer only).
func _follow_road_height(delta: float) -> void:
	if _reflection == null or not _reflection.is_enabled():
		return
	var from: Vector3 = player.global_position + Vector3.UP * PLANE_PROBE_UP_M
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * PLANE_PROBE_DOWN_M, WORLD_LAYER_MASK)
	q.exclude = [player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var k: float = 1.0 - exp(-PLANE_FOLLOW_RATE * delta)
	_reflection.plane_height = lerpf(_reflection.plane_height, (hit["position"] as Vector3).y, k)


## Capture only: with force_nitro_above_kmh set, the autopilot's nitro gate opens once the car is that fast.
func _force_nitro_gate() -> void:
	var threshold: float = config_used.force_nitro_above_kmh
	if threshold <= 0.0 or player_ai == null:
		return
	var want: bool = player.speed_kmh >= threshold
	if want != _nitro_forced:
		_nitro_forced = want
		force_player_nitro(want)


func _attach_optional() -> void:
	if not tod.is_night() and not tod.rain and track != null and track.scene_file_path.contains("istanbul_bogaz") and get_node_or_null("Petals") == null:
		var petals := Petals.new()  # erguvan petals from the blossom rows, day and sunset on the Ortakoy route
		petals.name = "Petals"
		_world.add_child(petals)
	if tod.rain and ResourceLoader.exists(FX_RAIN_SCENE):
		_world.add_child((load(FX_RAIN_SCENE) as PackedScene).instantiate())
		var rain := AudioStreamPlayer.new()  # under the world: a retry or leaving the race stops it, the pause holds it
		rain.name = "RainLoop"
		rain.bus = AudioLib.BUS_SFX
		rain.stream = AudioLib.get_stream(&"rain_loop")
		rain.volume_db = RAIN_DB
		rain.autoplay = true
		_world.add_child(rain)
	# No RainOnLens in races (2026-12-01): its sliding drops bent kerbs and cobbles at the screen edges and the owner
	# read them as broken geometry ("o kÄ±rÄ±k hep var oynanÄ±ÅŸta"). The class stays for the wetfx_demo scenario.


func _ensure_watermark() -> void:
	if _watermark != null:
		return
	var tint: Color = Color(MSTheme.TEXT.r, MSTheme.TEXT.g, MSTheme.TEXT.b, WATERMARK_ALPHA)
	_watermark = MSTheme.make_label(DEV_WATERMARK, "bold", WATERMARK_PX, tint, true)
	_watermark.name = "DevWatermark"
	_watermark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_watermark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_watermark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Own layer above the overlay, so the results and pause screens cannot cover it.
	var layer := CanvasLayer.new()
	layer.name = "DevWatermarkLayer"
	layer.layer = OVERLAY_LAYER + 1
	add_child(layer)
	layer.add_child(_watermark)


## Online race: the server start message starts the countdown (NetRaceGlue calls this). Local races never need it.
func start_net_countdown() -> void:
	if race == null or race.state != RaceManager.State.GRID:
		return
	race.start_countdown()
	_start_grid_intro()


## Countdown camera: from low beside the player car, away from its neighbours, to the chase pose at GO (see ChaseCamera).
func _start_grid_intro() -> void:
	var c: Vector3 = player.global_position  # the pack centre framed a rival at the lens and left the player small and far
	var s: float = track.get_progress(c)
	var fwd: Vector3 = track.get_tangent_at(s)
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)
	var crowd: float = 0.0  # signed lateral sum of the rivals near the player: the intro starts on the other side
	for car: ArcadeCar in cars:
		var d: Vector3 = car.global_position - c
		if car != player and absf(d.dot(fwd)) < GRID_INTRO_RIVAL_RANGE_M:
			crowd += d.dot(right)
	var side: float = -1.0 if crowd > 0.0 else 1.0
	var span: Vector2 = track.get_road_span(s)
	var room: float = (span.y if side > 0.0 else -span.x) - side * track.get_lateral_offset(c, s)  # to the kerb
	var out_m: float = clampf(room - 0.5, 0.0, GRID_INTRO_SIDE_M)
	var from_pos: Vector3 = c - fwd * GRID_INTRO_BACK_M + right * (side * out_m) + Vector3.UP * GRID_INTRO_UP_M
	var look: Vector3 = c + fwd * GRID_INTRO_LOOK_AHEAD_M + Vector3.UP * GRID_INTRO_LOOK_UP_M
	camera.start_grid_intro(from_pos, look, float(race.countdown_seconds))


## Replay after the race: results and HUD hide, the replay player takes the camera. Leaving it shows the results.
func start_replay() -> void:
	if recorder == null or not recorder.has_data() or replay != null:
		return
	results_screen.visible = false
	hud.visible = false
	if _touch != null:
		_touch.visible = false
	replay = ReplayPlayer.new()
	replay.name = "Replay"
	_world.add_child(replay)
	replay.setup(recorder, cars, track, player)
	_set_results_up(false)  # the replay shows the wet road
	replay.exited.connect(end_replay)


func end_replay() -> void:
	if replay == null:
		return
	replay.queue_free()
	replay = null
	camera.make_current()
	camera.snap()
	results_screen.visible = true
	_set_results_up(true)


func _on_countdown_tick(seconds_left: int) -> void:
	UiSounds.countdown(seconds_left)
	if seconds_left == 1 and player_ai != null:
		player_ai.grid_throttle = true  # the stand-in plays the start as a good player does: throttle down on the red lamp


## Haptic tick (Settings.buzz, gated by the haptics setting): GO, the finish and a bust.
func _pulse() -> void:
	Settings.buzz(40)


func _on_race_started() -> void:
	if not config_used.net_hold_grid and not config_used.autopilot:
		_slow_mo.set_pace(SlowMo.OFFLINE_PACE)
	_pulse()
	MusicPlayer.get_instance().play_race()
	if recorder != null:
		recorder.start()
	camera.set_mode(ChaseCamera.Mode.CHASE)
	camera.launch()
	if player_ai != null:
		player_ai.set_racing(true)


## Police caught the player: the race stops and the BUSTED banner shows, then the results screen with no time, no
## reward and no record, so the event can be retried.
func _on_pursuit_busted() -> void:
	if _pursuit_busted or race.state == RaceManager.State.FINISHED:
		return
	_pursuit_busted = true
	_pulse()
	race.set_physics_process(false)
	if player_ai != null:
		player_ai.set_racing(false)  # autopilot stops with the race, as on a finish
	get_tree().create_timer(PURSUIT_BUST_SHOW_S).timeout.connect(_show_busted)


func _show_busted() -> void:
	if not _pursuit_busted:
		return  ## retried or left before the banner ended
	FlightLog.finish_step("finish")
	last_results.clear()
	results_screen.set_replay_enabled(false)
	results_screen.show_results([], {})
	results_screen.get("_subtitle").set_text(I18n.t("pursuit.busted.result"))
	results_screen.visible = true
	_set_results_up(true)


## The finish beat lands on the line, not when the results cut in.
func _on_player_crossed(_total_time: float) -> void:
	if config_used.net_hold_grid or _pursuit_busted:
		return
	_pulse()
	UiSounds.finish()
	if _slow_mo != null:
		_slow_mo.trigger(FINISH_SLOW_SCALE, FINISH_SLOW_S, 0.25, true)  # the place is already large on the HUD


func _on_race_finished(results: Array[Dictionary]) -> void:
	if race == null or not last_results.is_empty():
		return  # Replay hides the overlay, but only retry clears the settled standings.
	if config_used.net_hold_grid:
		return  ## online: NetRaceGlue shows the server results instead
	if _pursuit_busted:
		return  ## busted: the result screen is already up with no reward
	FlightLog.finish_step("finish")
	last_results = results
	MusicPlayer.get_instance().duck(-10.0, 0.15)
	get_tree().create_timer(2.5).timeout.connect(func() -> void: MusicPlayer.get_instance().unduck(1.0))
	var rewards: Dictionary = {}
	for r: Dictionary in results:
		if bool(r.get("is_player", false)) and not config_used.tutorial and config_used.event_id != RaceConfig.STORE_DRIVE_ID:
			var completed := race.player_finished() if config_used.mode == RaceConfig.MODE_RACE else int(r.get("out_lap", 0)) == 0
			rewards = GameState.record_result(config_used.event_id, float(r.get("total_time", 0.0)), int(r.get("position", 0)), float(r.get("score", -1.0)), completed and not config_used.autopilot, true)
			break
	rewards["mode"] = config_used.mode  # the results screen labels the mode and shows the drift score
	for r: Dictionary in results:
		if _car_paint.has(r.get("car")):
			r["paint"] = _car_paint[r["car"]]  # the chip beside each driver name
	var pursuit_node: PursuitMode = _world.get_node_or_null("PursuitMode") as PursuitMode
	if pursuit_node != null and pursuit_node.evade_bonus() > 0:
		rewards["evade_bonus"] = pursuit_node.evade_bonus()  # cash already paid on ESCAPED: shown, not added again
	if player_ai != null:
		player_ai.set_racing(false)
	if camera != null:
		camera.h_offset = FINISH_SHIFT_M
		camera.start_finish_orbit()  # include the results panel offset in the clearance test
		FlightLog.finish_step("orbit")
	results_screen.set_replay_enabled(recorder != null and recorder.has_data())
	if config_used.event_id == RaceConfig.STORE_DRIVE_ID:
		results_screen.show_drive(player.spec.display_name, race.race_time)
	else:
		results_screen.show_results(results, rewards)
	results_screen.visible = true
	_set_results_up(true)


## Results up: no mirror pass and no race HUD behind the panel. The replay and a retry bring both back.
func _set_results_up(on: bool) -> void:
	_results_up = on
	Settings.set_race_active(not on)
	set_physics_process(not on)
	if not config_used.net_hold_grid and not config_used.autopilot:
		if on:
			var driver := player.get_node_or_null("PlayerDriver") as PlayerDriver
			if driver != null:
				driver.race_over = true  # replay hides the overlay, only retry creates a live driver
		if _slow_mo != null:
			_slow_mo.set_pace(1.0 if on else SlowMo.OFFLINE_PACE)
	hud.visible = not on and replay == null
	if _touch != null and replay == null:  # the pads are a nested CanvasLayer, so hud.visible does not reach them; covers the bust path too
		(_touch as TouchControls).set_race_over(on)
	_on_thermal_load_changed(Settings.thermal_load_reduced)
	for car: ArcadeCar in cars:
		var ca := car.get_node_or_null("CarAudio") as CarAudio
		if ca != null and not ca.is_player:
			ca.set_enabled(not on)
		if on:
			# The results orbit follows the car. Coast to rest before it leaves the finish straight.
			car.linear_damp = 1.6
			var spray := car.get_node_or_null(WheelSpray.NODE_NAME) as WheelSpray
			if spray != null:
				spray.set_active(false)
	if on:
		if recorder != null:
			recorder.stop()
		_set_road_streak(0.0)
		if _post_fx != null and player != null:
			_post_fx.set_speed(0.0, false)
		# Let brakes settle first. Binding the delay to this world cancels it on retry.
		_world.create_tween().tween_interval(3.0).finished.connect(_rest_finished_world)
		FlightLog.finish_step("results")


func _rest_finished_world(attempt: int = 0) -> void:
	if not _results_up:
		return
	for id: String in ["Traffic", "PursuitMode", "NearMiss", "Slipstream", "Knockdown"]:
		var system := _world.get_node_or_null(id)
		if system != null:
			system.set_physics_process(false)
	var settling := false
	for car: ArcadeCar in cars:
		if not car.is_physics_processing():
			continue
		if not car.is_grounded:
			settling = true
			continue
		car.set_frozen_for_grid(true)
		car.input.clear()
		car.speed_kmh = 0.0
		car.forward_speed = 0.0
		car.rpm_norm = 0.0
		car.nitro_active = false
		car.set_physics_process(false)
		for driver: Node in car.get_children():
			if driver is AIDriver or driver is PlayerDriver:
				driver.set_physics_process(false)
	if settling and attempt < 6:
		_world.create_tween().tween_interval(0.5).finished.connect(_rest_finished_world.bind(attempt + 1))


func _on_wrong_way(is_wrong: bool) -> void:
	wrong_way = is_wrong


func _to_menu() -> void:
	Router.goto(MENU_SCENE)


func _to_garage() -> void:
	if ResourceLoader.exists(GARAGE_SCENE):
		Router.goto(GARAGE_SCENE, {"upgrade": true})


## The paint chosen in the garage for the selected car, else the config's default.
func _player_paint() -> Color:
	if not config_used.use_garage_paint:
		return config_used.player_paint
	var setup: Dictionary = GameState.get_setup(GameState.get_selected_car())
	if not GameState.has_chosen_paint(GameState.get_selected_car()) and CarBrands.brand_id(GameState.get_selected_car()) != "":
		return BrandPaint.for_car(GameState.get_selected_car())
	var c: Variant = setup.get("paint_color")
	if c is Color:
		return c
	if c is String and Color.html_is_valid(c):
		return Color.html(c)
	return config_used.player_paint
