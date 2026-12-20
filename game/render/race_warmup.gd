class_name RaceWarmup
extends Node
## Pre-race pipeline warm-up (docs/design/HITCHES.md). The Mobile renderer specialises every material on how many omni
## lights, spot lights and reflection probes touch each mesh (each count clamps at 2), so a mesh meets a new pipeline
## the first time it sits under a new light combination. Measured on Bogaz, 30 s after GO: 862 compiles; without the
## car lights 305, without the reflection probes 516.
## Fix: before the countdown the main camera flies the route behind a black card, one view per frame. A "ghost rig"
## rides with the camera: copies of the real cars' meshes and of the player's lamps (headlights, underglow, nitro light,
## the camera's car fill light), switched through the light states the race produces. Every pipeline the race will ask
## for is then compiled while the grid is held. It draws in the main viewport on purpose: a SubViewport compiled
## measurably fewer of the same pipelines (see the doc). The grid timer is held meanwhile and the time spent is
## credited against the grid beat (RaceScene), so the countdown does not start much later.

const STEP_M: float = 60.0  ## route metres between two views
const CARD_AFTER_FRAMES: int = 3  ## the card stays over the race camera's first pictures: the shop fronts were missing in the first one
const FADE_TRANSPARENCY := 0.5  ## instance transparency of the translucent ghost set (see _build_rig)
const MAX_STEPS: int = 400  ## cap whatever the track length
const REACH_SCALE: float = 2.0  ## ghost lamps reach this much further than the real ones
const CAM_BACK_M: float = 9.0
const CAM_UP_M: float = 2.6
const LOOK_AHEAD_M: float = 30.0
const RIG_UP_M: float = 0.5
const CAM_FAR_M: float = 900.0
const HOLD_VALUE: float = -1.0e9  ## RaceScene._grid_t while holding
const MIN_BEAT_S: float = 0.5  ## grid beat left after the warm-up
const CARD_LAYER: int = 120
const CARD_SCREEN_NAME: String = "LoadingCard"  ## the loading picture inside the card layer
const AHEAD_M: float = 5.0  ## second ghost set this far ahead of the rig (a rival in the player's beam)
const EXTRA_MAX: int = 12## extra views (each x light states) for classes the centre-line pass misses
const EXTRA_STEP_M: float = 8.0  ## route spacing of the class survey
const EXTRA_LANES: Array[float] = [-3.5, 0.0, 3.5]  ## lateral offsets surveyed (m, + = right of travel)
const SURVEY_Y_M: float = 0.7  ## height of the surveyed car centre over the road
## Surveyed car points (x, y, z in car space, w = reach): the whole car (a big mesh such as the body touches the most
## lights), then a small part that touches fewer. More points were tried (nose, tail, flanks): 105 patterns missed on
## Bogaz, far more than the extra views can cover, and no fewer compiles (docs/design/HITCHES.md).
const SURVEY_POINTS: Array[Vector4] = [Vector4(0, 0, 0, 2.7), Vector4(0, 0, 0, 0.6)]

## Views kept of the STEP_M grid: every thin_stride-th one, plus any other whose light-class pattern (_pattern: what the car's big and small
## parts touch) none of the kept views has. 1 = every view as before. A route has 25-43 views but only 5-11 distinct patterns, and four
## times the views removed only 5-24 % of the residual compiles (HITCHES.md), so the in-between views repeat what a kept one compiled.
static var thin_stride: int = 2
static var guard_s: float = 4.0  ## never hold the grid longer than this (devtools may raise it)
static var diag_no_cars: bool = false  ## devtools: lamps only, no ghost cars
static var diag_states: int = 0  ## devtools: use only the first n light states (0 = all)
static var diag_step_m: float = 0.0  ## devtools: override STEP_M
static var diag_keep_vsync: bool = false  ## devtools: keep vsync on during the warm-up
static var far_sets: PackedFloat32Array = PackedFloat32Array()  ## extra ghost sets this many m ahead of the rig (a rival at LOD2/LOD3 distance, under other street lamps); devtools --far=30,70
static var mirror_ghosts: bool = false  ## devtools --mirror: the rig also draws the mirror-only LOD copies (round 4 test, no gain)
static var ahead_set: bool = true  ## devtools A/B (--noahead): the ghost cars only at the rig, as before round 3
static var extra_enabled: bool = false  ## survey extras (lane and class views): measured too small a gain for their time, so off (HITCHES.md)
static var plan_info: Dictionary = {}  ## devtools: class patterns the base pass covers / the survey found beyond it
static var last_stats: Dictionary = {}  ## devtools: views, jobs, extra views, survey ms, elapsed of the last warm-up

var steps_visited: PackedFloat32Array = PackedFloat32Array()  ## route offsets with a job issued (tests read this)
var jobs_done: int = 0
var finished: bool = false
var elapsed_s: float = 0.0

var _track: Object = null
var _scene: Object = null  ## owner of the grid hold (RaceScene), may be null in tests
var _offsets: PackedFloat32Array = PackedFloat32Array()
var _states: Array[Vector4i] = []
var _cam: Camera3D = null
var _rig: Node3D = null
var _lamps: Array = []
var _card: CanvasLayer = null
var _canvas_ghost: CanvasLayer = null  ## draw commands hidden under the card (_add_canvas_ghost)
var _screen: LoadingScreen = null  ## the loading screen's picture on the card; its bar shows the jobs
var _after: int = CARD_AFTER_FRAMES
var _from: float = 0.0  ## of the bar, filled by the loading screen before the race scene opened
var _job: int = 0
var _job_s: PackedFloat32Array = PackedFloat32Array()  ## route offset of each job
var _job_lat: PackedFloat32Array = PackedFloat32Array()  ## lateral offset of each job (0 on the centre line)
var _base_jobs: int = 0  ## jobs of the regular route pass, the survey extras come after
var _extra: Array[Vector2] = []  ## (route offset, lateral) of the survey extras
var _survey_ms: float = 0.0
var _job_state: Array[Vector4i] = []  ## light state of each job
var _vsync: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED
var _max_fps: int = -1
var _saved: bool = false


## Route offsets to visit: every step_m along length, thinned evenly to at most max_steps.
static func plan(length: float, step_m: float = STEP_M, max_steps: int = MAX_STEPS) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if length <= 0.0 or step_m <= 0.0 or max_steps <= 0:
		return out
	var n: int = mini(max_steps, maxi(1, ceili(length / step_m)))
	for k: int in n:
		out.append(length * float(k) / float(n))
	return out


## Light states worth drawing, x spots (0..2), y underglow, z nitro light, w the camera's car fill light. The player's
## own state with and without nitro, the rivals' idle state, a nitro rival near the camera, and the in-between counts
## (one spot, one or two omni) that decide a mesh's light class at the edge of a headlight cone. Lamps that do not
## exist (day races: no spots, no underglow) are left out.
static func states_for(spots_on: bool, underglow_on: bool, fill_on: bool, spot_count: int = 2) -> Array[Vector4i]:
	var sp: int = spot_count if spots_on else 0
	var ug: int = int(underglow_on)
	var fl: int = int(fill_on)
	var all: Array[Vector4i] = [Vector4i(sp, ug, 0, fl), Vector4i(sp, ug, 1, fl), Vector4i(0, 0, 0, 0), Vector4i(0, 0, 1, fl),
		Vector4i(mini(sp, 1), 0, 0, 0), Vector4i(mini(sp, 1), ug, 1, 0)]
	var out: Array[Vector4i] = []
	for s: Vector4i in all:
		if not out.has(s):
			out.append(s)
	return out


## Adds the warm-up under host and holds scene._grid_t until it is done. track needs length, get_point_at and
## get_point_ahead (Track). scene may carry cars (Array[ArcadeCar]), player (ArcadeCar) and camera for the ghost rig.
static func start(host: Node, track: Object, scene: Object = null) -> RaceWarmup:
	for old: Node in host.get_children():  ## a restart during a warm-up: end the old one now so its restore runs first
		if old is RaceWarmup:
			host.remove_child(old)
			old.queue_free()
	var w := RaceWarmup.new()
	w.name = "RaceWarmup"
	w._track = track
	w._scene = scene
	w._offsets = plan(float(track.get("length")), diag_step_m if diag_step_m > 0.0 else STEP_M)
	host.add_child(w)
	return w


func _ready() -> void:
	var cars: Array = []
	var player: Node3D = null
	var cam_node: Node3D = null
	if _scene != null:
		cars = _scene.get("cars") as Array
		player = _scene.get("player") as Node3D
		cam_node = _scene.get("camera") as Node3D
	var lamps: Array[Light3D] = _player_lamps(player, cam_node)
	var spots_on: bool = false
	var under_on: bool = false
	var fill_on: bool = false
	var spot_count: int = 0
	for l: Light3D in lamps:
		var on: bool = l.is_visible_in_tree()
		match _lamp_kind(l):
			"head":
				spots_on = spots_on or on
				spot_count += 1
			"under":
				under_on = under_on or on
			"fill":
				fill_on = fill_on or on
	_states = states_for(spots_on, under_on, fill_on, clampi(spot_count, 1, 2))
	if diag_states > 0:
		_states = _states.slice(0, diag_states)
	if _offsets.is_empty():
		_finish()
		return
	if extra_enabled:
		var t0: int = Time.get_ticks_usec()
		var world: Node = get_parent()
		if world != null:
			_extra = plan_extra(_track, _world_omnis(world), _world_probes(world), _offsets, EXTRA_MAX, _world_spots(world))
		_survey_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	_thin_views()
	_plan_jobs()
	_rig = Node3D.new()
	_rig.name = "Rig"
	var ambient: Array = (_scene.get("_ambient") as Array) if _scene != null and _scene.get("_ambient") != null else []
	_build_rig(_rig, _ghost_specs([] if diag_no_cars else cars, [] if diag_no_cars else ambient), lamps, player)
	add_child(_rig)
	_lamps = _rig_lamps(_rig)
	var fx := FxWarm.new()  ## the player's car FX emit on the rig, so the first nitro and hit compile nothing
	fx.body_layers = body_layers_of(player)
	_rig.add_child(fx)
	_add_canvas_ghost()
	_cam = Camera3D.new()
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # render-frame cuts behind the card
	if not mirror_ghosts:
		_cam.cull_mask &= ~CarLod.MIRROR_LAYER_BIT
	_cam.fov = 85.0
	_cam.far = CAM_FAR_M
	add_child(_cam)
	_cam.current = true
	var early: CanvasLayer = _scene.get("_load_card") as CanvasLayer if _scene != null else null  ## RaceScene put the card up before it built the race
	if is_instance_valid(early):
		_card = early  ## stays under the scene: freed with this node, see _exit_tree
	else:
		_card = make_card(_scene.get("config_used") as RaceConfig if _scene != null else null)  ## black card: the fly-through is never seen
		add_child(_card)
	_from = LoadingScreen.warmup_from
	LoadingScreen.warmup_from = 0.0
	_screen = _card.get_node_or_null(CARD_SCREEN_NAME) as LoadingScreen
	if diag_keep_vsync:
		return
	_saved = true
	Settings.hold_dynamic = true
	if Settings.thermal_load_reduced or not Settings.race_active():
		return
	_vsync = DisplayServer.window_get_vsync_mode()
	_max_fps = Engine.max_fps
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  ## one view per frame: do not wait for the display


## Render layers CarFx gives the FX of a car: those of its first mesh (the fill-light bit included, the mirror-only bit
## never), so a ghost FX meets the same lights as the real one.
static func body_layers_of(car: Node3D) -> int:
	if car != null:
		for n: Node in car.find_children("*", "MeshInstance3D", true, false):
			var l: int = (n as MeshInstance3D).layers & ~CarLod.MIRROR_LAYER_BIT
			if l != 0:
				return l
	return 1


## Draw commands of the kinds the HUD finish banner and the results screen use, one frame each, on a canvas layer just
## under the black card (the card hides them, but a canvas item under an opaque one is still drawn and its pipeline
## compiled). The soak counted 2-3 "canvas" compiles at the finish that no frame before it asked for.
func _add_canvas_ghost() -> void:
	if not MSTheme._still():
		# Cache the two largest number runs behind the loading card, before the finish frame.
		MSTheme.font("slant").get_string_size("123456.", HORIZONTAL_ALIGNMENT_LEFT, -1, MSTheme.font_px(MSTheme.px(ResultsIntro.PLACE_PX)))
		MSTheme.font("digits").get_string_size("+₺0123456789.,", HORIZONTAL_ALIGNMENT_LEFT, -1, MSTheme.font_px(MSTheme.px(ResultsIntro.CASH_PX)))
	_canvas_ghost = CanvasLayer.new()
	_canvas_ghost.layer = CARD_LAYER - 1
	_canvas_ghost.add_child(CanvasGhost.new())
	add_child(_canvas_ghost)


class CanvasGhost extends Control:
	## Held here: draw_mesh keeps only the mesh RID, so a QuadMesh.new() freed after _draw left a dead RID that
	## the canvas renderer read every frame ("Parameter \"mesh\" is null", 222 per Bogaz warm-up).
	var _quad := QuadMesh.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(32.0, 32.0)

	func _draw() -> void:
		var tex: Texture2D = FxUtil.soft_sprite()
		draw_rect(Rect2(0, 0, 8, 8), Color.WHITE)
		draw_rect(Rect2(0, 0, 8, 8), Color(1, 1, 1, 0.5), false, 2.0)
		draw_texture_rect(tex, Rect2(8, 0, 8, 8), false, Color(1, 0, 0, 0.7))
		draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(24, 0), Vector2(20, 8)]), Color(1, 1, 1, 0.6))
		draw_polygon(PackedVector2Array([Vector2(24, 0), Vector2(32, 0), Vector2(28, 8)]),
			PackedColorArray([Color.RED, Color.WHITE, Color(1, 1, 1, 0.3)]))
		draw_line(Vector2(0, 10), Vector2(8, 12), Color.WHITE, 1.0)
		draw_line(Vector2(8, 10), Vector2(16, 12), Color.WHITE, 2.0, true)
		draw_polyline(PackedVector2Array([Vector2(16, 10), Vector2(20, 14), Vector2(24, 10)]), Color.WHITE, 2.0, true)
		draw_polyline_colors(PackedVector2Array([Vector2(24, 10), Vector2(28, 14), Vector2(32, 10)]), PackedColorArray([Color.WHITE, Color.RED, Color.WHITE]), 1.0)
		draw_arc(Vector2(4, 22), 3.0, 0.0, PI * 1.5, 12, Color.WHITE, 2.0, true)
		draw_circle(Vector2(12, 22), 3.0, Color(1, 1, 1, 0.8))
		draw_multiline(PackedVector2Array([Vector2(16, 18), Vector2(20, 26), Vector2(20, 18), Vector2(24, 26)]), Color.WHITE, 1.0)
		draw_primitive(PackedVector2Array([Vector2(28, 22)]), PackedColorArray([Color.WHITE]), PackedVector2Array())
		draw_mesh(_quad, null, Transform2D(0.0, Vector2(8, 8), 0.0, Vector2(26, 28)))
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.1, 0.12, 0.8)
		box.set_corner_radius_all(3)
		box.set_border_width_all(1)
		box.border_color = Color(1, 1, 1, 0.5)
		box.shadow_size = 3
		box.shadow_color = Color(0, 0, 0, 0.5)
		draw_style_box(box, Rect2(0, 24, 14, 8))
		draw_string(ThemeDB.fallback_font, Vector2(14, 31), "12", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, Color.WHITE)
		draw_string_outline(ThemeDB.fallback_font, Vector2(22, 31), "1", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, 2, Color.BLACK)


## The black card with the loading screen's picture on it (the same tip), for the warm-up's ~4 s of pipeline compiling and,
## from RaceScene, for the build before it. Its bar goes on from where the load left it. Until 2026-12-14 this was a second
## card with another title and a bar that started again from zero. cfg null: the black layer alone.
static func make_card(cfg: RaceConfig) -> CanvasLayer:
	var card := CanvasLayer.new()
	card.layer = CARD_LAYER
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(black)
	if cfg != null:
		var screen := LoadingScreen.new()
		screen.name = CARD_SCREEN_NAME
		screen.configure("", {RaceScene.CONFIG_PARAM: cfg}, LoadingScreen.last_tip)
		card.add_child(screen)
	return card


func _process(delta: float) -> void:
	if finished:
		_after -= 1
		if _after <= 0:
			queue_free()
		return
	elapsed_s += delta
	if _screen != null and not _job_s.is_empty():  # jobs or time, whichever ends the warm-up first: the bar always fills up
		_screen.set_progress(lerpf(_from, 1.0, minf(maxf(float(_job) / float(_job_s.size()), elapsed_s / guard_s), 1.0)))
	if _scene != null:
		_scene.set("_grid_t", HOLD_VALUE)
	if _job >= _job_s.size() or elapsed_s > guard_s:
		_finish()
		return
	_place(_job)
	_job += 1
	jobs_done += 1


## Drops the views a kept one repeats (thin_stride, see there). Needs the street's lights: with none in the world (a stub track) every
## view looks alike and nothing is dropped.
func _thin_views() -> void:
	var stride: int = thin_stride
	for a: String in OS.get_cmdline_user_args():  # devtools A/B: --warm-stride=<n>
		if a.begins_with("--warm-stride="):
			stride = a.trim_prefix("--warm-stride=").to_int()
	if stride <= 1 or _offsets.size() < 3 or get_parent() == null:
		return
	var world: Node = get_parent()
	var omnis: Array[Vector4] = _world_omnis(world)
	var probes: Array[AABB] = _world_probes(world)
	var spots: Array[Vector4] = _world_spots(world)
	if omnis.is_empty() and probes.is_empty() and spots.is_empty():
		return
	_offsets = thin(_track, _offsets, stride, omnis, probes, spots)


## base thinned: index i is kept when i % stride == 0 or its pattern is new among the views kept before it (in route order).
static func thin(track: Object, base: PackedFloat32Array, stride: int, omnis: Array[Vector4], probes: Array[AABB], spots: Array[Vector4]) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var seen: Dictionary = {}
	for i: int in base.size():
		var pat: int = _pattern(track, base[i], 0.0, omnis, probes, spots)
		if i % stride == 0 or not seen.has(pat):
			out.append(base[i])
		seen[pat] = true
	return out


## Jobs: every route step under every light state, then the survey extras (other lanes, probe and lamp edges).
## Coarse to fine: every fourth step of the lap, then the steps between. A phone draws at most 60 views a second, so guard_s can
## cut a long night lap; in route order (until 2026-12-14) the cut always left the end of the lap without any view.
func _plan_jobs() -> void:
	for first: int in [0, 2, 1, 3]:
		for i: int in range(first, _offsets.size(), 4):
			for st: Vector4i in _states:
				_job_s.append(_offsets[i])
				_job_lat.append(0.0)
				_job_state.append(st)
	_base_jobs = _job_s.size()
	for e: Vector2 in _extra:
		for st: Vector4i in _states:
			_job_s.append(e.x)
			_job_lat.append(e.y)
			_job_state.append(st)


## One job per frame: the rig and camera at the job's route offset, the rig's lamps in the job's light state.
func _place(job: int) -> void:
	var s: float = _job_s[job]
	var st: Vector4i = _job_state[job]
	if job < _base_jobs and (steps_visited.is_empty() or steps_visited[steps_visited.size() - 1] != s):
		steps_visited.append(s)
	var pos: Vector3 = (_track.call("get_point_at", s) as Vector3) + Vector3.UP * RIG_UP_M
	var ahead: Vector3 = (_track.call("get_point_ahead", s, LOOK_AHEAD_M) as Vector3) + Vector3.UP * RIG_UP_M
	var dir: Vector3 = ahead - pos
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var lat: float = _job_lat[job]
	if lat != 0.0:  # a lane-offset view: same heading, shifted sideways
		var off: Vector3 = dir.cross(Vector3.UP) * lat
		pos += off
		ahead += off
	_rig.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pos)
	var eye: Vector3 = pos - dir * CAM_BACK_M + Vector3.UP * CAM_UP_M
	_cam.global_transform = Transform3D(Basis.looking_at(ahead - eye, Vector3.UP), eye)
	var spot_i: int = 0
	for l: Light3D in _lamps:
		match _lamp_kind(l):
			"head":
				l.visible = spot_i < st.x
				spot_i += 1
			"under":
				l.visible = st.y == 1
			"nitro":
				l.visible = st.z == 1
			"fill":
				l.visible = st.w == 1


func _finish() -> void:
	finished = true
	last_stats = {"base_views": _offsets.size(), "extra_views": _extra.size(), "states": _states.size(), "jobs_planned": _job_s.size(),
		"jobs_done": jobs_done, "survey_ms": snappedf(_survey_ms, 0.1), "patterns_missed": plan_info.get("missed", 0), "patterns_covered": plan_info.get("covered", 0), "elapsed_s": snappedf(elapsed_s, 0.001)}
	if _scene != null and is_instance_valid(_scene):
		var cam: Camera3D = _scene.get("camera") as Camera3D
		if cam != null and _cam != null:
			cam.make_current()
			var race_cars: Variant = _scene.get("cars")  # LODs picked from the fly-through camera would show for a frame
			if race_cars is Array and _scene.has_method("_car_lod"):
				for car: Variant in race_cars:
					var lod: CarLod = _scene.call("_car_lod", car) as CarLod
					if lod != null:
						lod.refresh()
		_scene.set("_grid_t", clampf(elapsed_s, 0.0, maxf(0.0, RaceScene.GRID_BEAT_S - MIN_BEAT_S)))
	_restore()
	if _rig != null:  # null when the route gave no views to warm
		_rig.visible = false  # _process frees the node CARD_AFTER_FRAMES later


func _exit_tree() -> void:
	_restore()  ## also when the node is freed before _finish (race left or restarted mid warm-up)
	if is_instance_valid(_card) and _card.get_parent() != self:
		_card.queue_free()  ## the card RaceScene put up is not our child


func _restore() -> void:
	if not _saved:
		return
	_saved = false
	Settings.hold_dynamic = false
	if _max_fps < 0:
		return
	DisplayServer.window_set_vsync_mode(_vsync)
	if Engine.max_fps == 0:  # a pause, background or thermal cap during warm-up takes precedence
		Engine.max_fps = _max_fps


## World omni lamps (street lamps) as Vector4(x, y, z, range). Car, camera and warm-up lamps are left out: they move.
static func _world_omnis(world: Node) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for n: Node in world.find_children("*", "OmniLight3D", true, false):
		var l: OmniLight3D = n as OmniLight3D
		if not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		var moving: bool = false
		var p: Node = l.get_parent()
		while p != null and p != world:
			if p is ArcadeCar or p is Camera3D or p is RaceWarmup:
				moving = true
				break
			p = p.get_parent()
		if not moving:
			var g: Vector3 = l.global_position
			out.append(Vector4(g.x, g.y, g.z, l.omni_range))
	return out


static func _world_probes(world: Node) -> Array[AABB]:
	var out: Array[AABB] = []
	for n: Node in world.find_children("*", "ReflectionProbe", true, false):
		var rp: ReflectionProbe = n as ReflectionProbe
		if rp.is_visible_in_tree():
			out.append(AABB(rp.global_position - rp.size * 0.5, rp.size))
	return out


## World spot lamps as pairs of Vector4: (x, y, z, range), (dir x, dir y, dir z, cone half angle in radians).
static func _world_spots(world: Node) -> Array[Vector4]:
	var out: Array[Vector4] = []
	for n: Node in world.find_children("*", "SpotLight3D", true, false):
		var l: SpotLight3D = n as SpotLight3D
		if not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		var moving: bool = false
		var p: Node = l.get_parent()
		while p != null and p != world:
			if p is ArcadeCar or p is Camera3D or p is RaceWarmup:
				moving = true
				break
			p = p.get_parent()
		if not moving:
			var g: Vector3 = l.global_position
			var d: Vector3 = -l.global_transform.basis.z.normalized()
			out.append(Vector4(g.x, g.y, g.z, l.spot_range))
			out.append(Vector4(d.x, d.y, d.z, deg_to_rad(l.spot_angle)))
	return out


static func _in_spot(sp: Vector4, sd: Vector4, q: Vector3, r: float) -> bool:
	var v: Vector3 = q - Vector3(sp.x, sp.y, sp.z)
	var dist: float = v.length()
	if dist > sp.w + r:
		return false
	if dist < r:
		return true
	return Vector3(sd.x, sd.y, sd.z).angle_to(v) < sd.w + asin(clampf(r / dist, 0.0, 1.0))


## Pattern of a car placed at route offset s and lateral lat: for each surveyed car point the (omni, spot, probe) class a
## mesh there falls in (each count clamps at 2, like the renderer's pipeline key), packed into one int.
static func _pattern(track: Object, s: float, lat: float, omnis: Array[Vector4], probes: Array[AABB], spots: Array[Vector4] = []) -> int:
	var pos: Vector3 = track.call("get_point_at", s) as Vector3
	var dir: Vector3 = (track.call("get_point_ahead", s, LOOK_AHEAD_M) as Vector3) - pos
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var basis: Basis = Basis.looking_at(dir, Vector3.UP)
	var c: Vector3 = pos + dir.cross(Vector3.UP) * lat + Vector3.UP * SURVEY_Y_M
	var near_o: Array[Vector4] = []
	for o: Vector4 in omnis:
		if Vector3(o.x, o.y, o.z).distance_to(c) < o.w + 3.0:
			near_o.append(o)
	var near_p: Array[AABB] = []
	for b: AABB in probes:
		if b.grow(3.0).has_point(c):
			near_p.append(b)
	var near_s: Array[int] = []
	for i: int in range(0, spots.size(), 2):
		if Vector3(spots[i].x, spots[i].y, spots[i].z).distance_to(c) < spots[i].w + 3.0:
			near_s.append(i)
	var pat: int = 0
	for sp: Vector4 in SURVEY_POINTS:
		var q: Vector3 = c + basis * Vector3(sp.x, sp.y, sp.z)
		var no: int = 0
		for o: Vector4 in near_o:
			if Vector3(o.x, o.y, o.z).distance_to(q) < o.w + sp.w:
				no += 1
		var ns: int = 0
		for i: int in near_s:
			if _in_spot(spots[i], spots[i + 1], q, sp.w):
				ns += 1
		var np: int = 0
		for b: AABB in near_p:
			if b.grow(sp.w).has_point(q):
				np += 1
		pat = pat * 27 + mini(no, 2) * 9 + mini(ns, 2) * 3 + mini(np, 2)
	return pat


## Extra views (route offset, lateral) for the light/probe class patterns the centre-line pass never produces, the most
## frequent along the route first, at most max_n. The survey walks the route every EXTRA_STEP_M in three lanes.
static func plan_extra(track: Object, omnis: Array[Vector4], probes: Array[AABB], base: PackedFloat32Array, max_n: int, spots: Array[Vector4] = []) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var length: float = float(track.get("length"))
	if length <= 0.0 or max_n <= 0 or (omnis.is_empty() and probes.is_empty() and spots.is_empty()):
		return out
	var seen: Dictionary = {}
	for s: float in base:
		seen[_pattern(track, s, 0.0, omnis, probes, spots)] = true
	var n: int = ceili(length / EXTRA_STEP_M)
	var found: Dictionary = {}  ## pattern -> [count, Vector2 first place]
	for k: int in n:
		var s: float = length * float(k) / float(n)
		for lat: float in EXTRA_LANES:
			var pat: int = _pattern(track, s, lat, omnis, probes, spots)
			if seen.has(pat):
				continue
			if found.has(pat):
				(found[pat] as Array)[0] = int((found[pat] as Array)[0]) + 1
			else:
				found[pat] = [1, Vector2(s, lat)]
	plan_info = {"covered": seen.size(), "missed": found.size()}
	var rows: Array = found.values()
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	for r: Array in rows.slice(0, max_n):
		out.append(r[1] as Vector2)
	return out


## The player's SpotLight3D / OmniLight3D nodes (headlights, underglow, nitro light) and the camera's car fill light.
static func _player_lamps(player: Node3D, cam: Node3D) -> Array[Light3D]:
	var out: Array[Light3D] = []
	if player == null:
		return out
	for n: Node in player.find_children("*", "Light3D", true, false):
		if n is SpotLight3D or n is OmniLight3D:
			out.append(n as Light3D)
	if cam != null:
		for n: Node in cam.find_children("*", "OmniLight3D", true, false):
			out.append(n as Light3D)
	return out


static func _lamp_kind(l: Light3D) -> String:
	if l is SpotLight3D:
		return "head"
	var p: Node = l.get_parent()
	if p != null and p is NitroFlame:
		return "nitro"
	if p != null and p is Camera3D:
		return "fill"
	if l.has_meta("warm_kind"):
		return str(l.get_meta("warm_kind"))
	return "under"


static func _rig_lamps(rig: Node3D) -> Array:
	var out: Array = []
	for n: Node in rig.find_children("*", "Light3D", true, false):
		out.append(n)
	return out


## One entry per distinct mesh+materials among the cars: the source node and its car-local transform.
## ambient: traffic cars, whose per-car lamp materials would make every car its own entry: they are keyed by mesh only.
static func _ghost_specs(cars: Array, ambient: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	var all: Array = []  # not cars + ambient: two typed arrays of other element types do not add
	all.append_array(cars)
	all.append_array(ambient)
	# The two source arrays have different script types. A typed traffic array
	# rejects has(racer), so classify once by the append boundary.
	for index: int in all.size():
		var c: Variant = all[index]
		var is_traffic := index >= cars.size()
		var car: Node3D = c as Node3D
		if car == null or not is_instance_valid(car):
			continue
		var inv: Transform3D = car.global_transform.affine_inverse()
		for n: Node in car.find_children("*", "GeometryInstance3D", true, false):
			var gi: GeometryInstance3D = n as GeometryInstance3D
			if gi is not MeshInstance3D and gi is not MultiMeshInstance3D:
				continue
			if not mirror_ghosts and gi.layers != 0 and (gi.layers & ~CarLod.MIRROR_LAYER_BIT) == 0:
				continue  ## mirror-only copies are drawn by the planar mirror camera, not by this one
			var key: String = _geo_key(gi)
			if is_traffic and gi is MeshInstance3D:
				key = "t%d" % (gi as MeshInstance3D).mesh.get_instance_id() if (gi as MeshInstance3D).mesh != null else ""
			if key.is_empty() or seen.has(key):
				continue
			seen[key] = true
			out.append({"src": gi, "xf": inv * gi.global_transform})
	return out


static func _geo_key(gi: GeometryInstance3D) -> String:
	var k: String = ""
	if gi is MeshInstance3D:
		var mi: MeshInstance3D = gi as MeshInstance3D
		if mi.mesh == null:
			return ""
		k = "m%d" % mi.mesh.get_instance_id()
		for i: int in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(i)
			k += "|%d" % (m.get_instance_id() if m != null else 0)
	else:
		var mm: MultiMeshInstance3D = gi as MultiMeshInstance3D
		if mm.multimesh == null:
			return ""
		k = "mm%d" % mm.multimesh.get_instance_id()
	if gi.material_override != null:
		k += "|o%d" % gi.material_override.get_instance_id()
	return k


static func _build_rig(rig: Node3D, ghosts: Array[Dictionary], lamps: Array[Light3D], player: Node3D) -> void:
	# Second set of the same meshes AHEAD_M in front: a rival in the player's beam and underglow. The lamps sit inside the
	# first set's own bodies, so that set never meets "a spot plus the underglow" (HITCHES.md, round 3).
	var skels: Dictionary = {}  ## source skeleton id -> its ghost Skeleton3D, shared by every set
	_add_ghosts(rig, ghosts, Vector3.ZERO, skels)
	if ahead_set:
		_add_ghosts(rig, ghosts, Vector3(0.0, 0.0, -AHEAD_M), skels)
	for d: float in far_sets:
		_add_ghosts(rig, ghosts, Vector3(0.0, 0.0, -d), skels)
	# LOD crossfade (FADE_SELF on CarLod, traffic, contact shadow): the engine draws a fading instance through the transparent list, a
	# different pipeline for every car material. Instance transparency takes the same path, so one translucent set compiles them.
	_add_ghosts(rig, ghosts, Vector3(0.0, 0.0, -AHEAD_M), skels, FADE_TRANSPARENCY)
	if player == null:
		return
	var inv: Transform3D = player.global_transform.affine_inverse()
	# The rear badge (and merged-body) Decal nodes are not GeometryInstance3D, so the ghost cars never showed them: their
	# first draw landed in the first frames after GO (hitch_probe: 28 and 38 ms spikes beside the BadgeRear Decal).
	for n: Node in player.find_children("*", "Decal", true, false):
		var d: Decal = n as Decal
		if d == null or not d.is_visible_in_tree():
			continue
		var dd: Decal = d.duplicate() as Decal
		dd.transform = inv * d.global_transform
		rig.add_child(dd)
	for l: Light3D in lamps:
		var dup: Light3D = l.duplicate() as Light3D
		dup.set_meta("warm_kind", _lamp_kind(l))
		dup.transform = inv * l.global_transform
		if dup is OmniLight3D:  ## only the count of lights per mesh matters, so a longer reach covers more meshes per view
			(dup as OmniLight3D).omni_range *= REACH_SCALE
		elif dup is SpotLight3D:
			(dup as SpotLight3D).spot_range *= REACH_SCALE
			(dup as SpotLight3D).spot_angle = minf(80.0, (dup as SpotLight3D).spot_angle * REACH_SCALE)
		rig.add_child(dup)


static func _add_ghosts(rig: Node3D, ghosts: Array[Dictionary], shift: Vector3, skels: Dictionary = {}, fade: float = 0.0) -> void:
	for g: Dictionary in ghosts:
		var src: GeometryInstance3D = g["src"] as GeometryInstance3D
		var copy: GeometryInstance3D = null
		if src is MeshInstance3D:
			var mi := MeshInstance3D.new()
			mi.mesh = (src as MeshInstance3D).mesh
			for i: int in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, (src as MeshInstance3D).get_surface_override_material(i))
			var sk: Skeleton3D = _ghost_skeleton(rig, src as MeshInstance3D, skels)
			if sk != null:  # a skinned mesh (the wheel rig) is another vertex format from the same mesh without a skeleton: another pipeline
				mi.skin = (src as MeshInstance3D).skin
				mi.skeleton = NodePath("../" + String(sk.name))
			copy = mi
		else:
			var mm := MultiMeshInstance3D.new()
			mm.multimesh = (src as MultiMeshInstance3D).multimesh
			copy = mm
		copy.material_override = src.material_override
		copy.material_overlay = src.material_overlay
		copy.layers = src.layers
		copy.cast_shadow = src.cast_shadow
		copy.transparency = fade
		var xf: Transform3D = g["xf"] as Transform3D
		copy.transform = Transform3D(xf.basis, xf.origin + shift)
		rig.add_child(copy)


## A Skeleton3D under the rig with the bones (names, parents, rest and current pose) of the one the skinned mesh src
## uses; null for an unskinned mesh. One per source skeleton, kept in skels.
static func _ghost_skeleton(rig: Node3D, src: MeshInstance3D, skels: Dictionary) -> Skeleton3D:
	if src.skin == null or src.skeleton.is_empty():
		return null
	var orig: Skeleton3D = src.get_node_or_null(src.skeleton) as Skeleton3D
	if orig == null:
		return null
	var id: int = orig.get_instance_id()
	if skels.has(id):
		return skels[id] as Skeleton3D
	var sk := Skeleton3D.new()
	sk.name = "GhostSkeleton%d" % skels.size()
	for i: int in orig.get_bone_count():
		sk.add_bone(orig.get_bone_name(i))
	for i: int in orig.get_bone_count():
		sk.set_bone_parent(i, orig.get_bone_parent(i))
		sk.set_bone_rest(i, orig.get_bone_rest(i))
		sk.set_bone_pose_position(i, orig.get_bone_pose_position(i))
		sk.set_bone_pose_rotation(i, orig.get_bone_pose_rotation(i))
		sk.set_bone_pose_scale(i, orig.get_bone_pose_scale(i))
	rig.add_child(sk)
	skels[id] = sk
	return sk
