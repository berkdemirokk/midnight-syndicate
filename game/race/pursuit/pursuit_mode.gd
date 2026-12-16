class_name PursuitMode
extends Node
## Opt-in police pursuit for one race. race_scene.gd adds this node only when RaceConfig.pursuit is true and
## ENABLED is true. The rules come from PursuitState (heat, chase, cooldown, escaped, busted). This node spawns and
## removes police cars, places roadblocks, drives the heat HUD and pays the escape reward. RaceManager never sees the
## police, so positions, laps and results do not change.

## Kill switch: false keeps pursuit off even when RaceConfig.pursuit is set. A static var, not a const, so a capture
## or a test can turn it on for one run.
static var ENABLED: bool = false

## Emitted once, on BUSTED. race_scene stops the race and shows a result with no reward.
signal busted
signal gap_guidance(active: bool)

var _guiding_gap := false

const POLICE_SCENE: String = "res://vehicles/bosfor_atmaca/atmaca_stock.tscn"  ## Istanbul sedan, fictional brand
const POLICE_SPEC: String = "res://vehicles/specs/atmaca_stock.tres"
const PATROL_SCENE: String = "res://vehicles/police_patrol/police_patrol.tscn"  ## CC BY 4.0 model, heat 1 and 2 chasers
const PATROL_SPEC: String = "res://vehicles/specs/police_patrol.tres"
const INTERCEPTOR_SCENE: String = "res://vehicles/police_interceptor/police_interceptor.tscn"  ## CC BY 4.0 model, heat 3 and up
const INTERCEPTOR_SPEC: String = "res://vehicles/specs/police_interceptor.tres"
const SUV_SCENE: String = "res://vehicles/police_suv/police_suv.tscn"  ## CC BY 4.0 model, the boxing pair from heat 4
const SUV_SPEC: String = "res://vehicles/specs/police_suv.tres"
const INTERCEPTOR_HEAT: int = 3  ## from this heat, a new police car is an interceptor (the boxers are SUVs)
const POLICE_PAINT: Color = Color("#16305C")  ## dark blue body; the light bar carries the red and blue
const LIGHT_RED: Color = Color("#FF2A2A")
const LIGHT_BLUE: Color = Color("#2A7BFF")
const LIGHT_FLASH_S: float = 0.12  ## half period of the light bar
const LIGHT_BAR_Y_M: float = 1.25  ## light bar height above the car origin when the body has no mesh to measure
const LIGHT_BAR_HALF_H_M: float = 0.07  ## half the lamp height: the bar sits on the roof
const DRIVER_NAME: String = "PoliceDriver"
const SKILL_BASE: float = 0.94
const SKILL_PER_HEAT: float = 0.01
const SPAWN_DISTANCES_M: PackedFloat32Array = [40.0, 48.0, 56.0]  ## behind the player, all inside PursuitState.ESCAPE_DISTANCE_M
const SPAWN_SIDE_M: PackedFloat32Array = [0.0, 3.0, -3.0]  ## lane offsets tried at each distance
const SPAWN_CLEAR_M: float = 6.0  ## no car this close to a spawn point
const SPAWN_LEAD_S: float = 0.8  ## time for approaching traffic to see the new patrol and steer
const SPAWN_PATH_M: float = 2.5  ## two vehicle half-widths and lateral clearance
const SPAWN_INTERVAL_S: float = 4.0
const SPAWN_HEIGHT_M: float = 0.47  ## car origin height, as AIDriver.reset_height
const DESPAWN_M: float = 250.0  ## police this far behind or ahead of the player are removed
const ROADBLOCK_AHEAD_M: PackedFloat32Array = [150.0, 175.0, 200.0]
const ROADBLOCK_CLEARANCE_M: float = 50.0  ## room to line up and leave the open lane
const ROADBLOCK_BRAKING_S: float = 2.5  ## allow a later arrival when braking into bends
const ROADBLOCK_MIN_APPROACH_MS: float = 20.0  ## bound the prediction horizon for a slow or reversing player
const ROADBLOCK_COOLDOWN_S: float = 30.0
const ROADBLOCK_PASSED_M: float = 40.0  ## the player this far past the barriers removes them
const ESCAPE_REWARD_PER_HEAT: int = 200  ## cash on ESCAPED, through GameState.add_cash
const BANNER_S: float = 3.0  ## ESCAPED and SURVIVED stay this long, then the chase HUD goes: the race runs on under it
const BOXERS_HEAT: int = 4  ## from this heat, the first two police cars box the player (one each side, ahead)
const BOX_AHEAD_M: float = 12.0  ## m in front of the player the boxing cars hold
const RAM_HEAT: int = 3  ## from this heat, a police car directly behind may ram (5 until 2026-12-15)
const RAM_RANGE_M: float = 6.0  ## a police car this close behind the player can ram
const RAM_LATERAL_M: float = 2.5  ## and no further than one car width to the side: an adjacent lane does not ram
const RAM_COOLDOWN_S: float = 6.0
const RAM_DELTA_V_MS: float = 3.0  ## a ram pushes the player's car this much along the line from the police car, as an impulse (no teleport)
const RAM_LATERAL_KICK_MS: float = 3.5  ## and sideways toward the nearer kerb: 3.5 m/s over 60 m/s is a 3 degree slip, a drift, no flip
const RAM_SPEED_LOSS: float = 0.12  ## and takes this share of the player's forward speed: at 60 m/s 7.2 - 3.0 = 4.2 m/s (15 km/h) slower
const RAM_PRESSURE_S: float = 10.0  ## a ram also pushes the heat clock on by this much
const PATROL_TOP_KMH: float = 236.0  ## police_patrol.tres says 176: no chase at 240 km/h. Raised here (the spec files belong to the vehicle lane)
const SUV_TOP_KMH: float = 250.0  ## police_suv.tres says 204; the interceptor already has 296
const LIGHT_LIT_ENERGY: float = 5.0  ## lamp emission on the lit phase (3.0 until 2026-12-15), so the bar reads red and blue by day
const BLOCK_CARS_PER_ROADBLOCK: int = 2

var state: PursuitState = PursuitState.new()
var police: Array[ArcadeCar] = []
var player: ArcadeCar = null
var roadblock: Roadblock = null
var escape_reward: int = 0
var last_spawn_hidden: bool = false  ## the last police spawn was out of the camera view (best effort, see the doc)

var _track: Track = null
var _race: RaceManager = null  ## the race whose finish ends the chase
var ambient_traffic: Array[TrafficCar] = []  ## TrafficSystem.cars (same array, filled later): police sense traffic too
var _cars: Array[ArcadeCar] = []  ## the race cars, player included: avoidance and spawn clearance
var _hud: PursuitHud = null
var _red: StandardMaterial3D = null
var _blue: StandardMaterial3D = null
var _active: bool = false
var _player_s: float = -1.0  ## track progress of the player, search hint
var _spawn_t: float = 0.0
var _roadblock_cd: float = 0.0
var _flash_t: float = 0.0
var _red_on_written: Variant = null  ## last flash state written to the light materials (null = never)
var _hints: Dictionary = {}  ## police car -> last track progress, search hint
var _had_police: bool = false  ## a police car existed in this chase: no cooldown or escape before that
var _survive_s: float = 0.0  ## survive goal of this race (EventCatalog "survive_s"); 0 = escape goal
var _nearest_m: float = INF  ## metres to the nearest police car on the last step, for the HUD
var _ram_cd: float = 0.0  ## s until the next ram is allowed
var _box: Array[ArcadeCar] = [null, null]  ## boxing cars [left, right], by reference: a cull on one side keeps the other
var _prepared: Dictionary[String, ArcadeCar] = {}
var _block_cars: Array[ArcadeCar] = []  ## the parked patrol cars of the roadblock: frozen, no driver, freed with it


## Police cars allowed at a heat level: 1 / 2 / 2 / 3 / 3 for heat 1..5, none at heat 0.
static func max_police_for_heat(heat: int) -> int:
	match clampi(heat, 0, PursuitState.MAX_HEAT):
		1:
			return 1
		2, 3:
			return 2
		4, 5:
			return 3
	return 0


## Police cars that box the player at a heat level: 2 from BOXERS_HEAT, else none.
static func boxers_for_heat(heat: int) -> int:
	return 2 if heat >= BOXERS_HEAT else 0


## Box side of the police car at this index in the police list: -1 left, +1 right, 0 chases.
static func boxer_side(heat: int, index: int) -> int:
	if index >= boxers_for_heat(heat):
		return 0
	return -1 if index == 0 else 1


## A ram needs heat 3, the cooldown done, the car directly behind the player (behind = true), within RAM_RANGE_M and
## within RAM_LATERAL_M to the side (lateral_m = metres off the player's centre line).
static func can_ram(heat: int, cooldown_s: float, dist_m: float, behind: bool, lateral_m: float) -> bool:
	return heat >= RAM_HEAT and cooldown_s <= 0.0 and behind and dist_m > 0.0 and dist_m <= RAM_RANGE_M and absf(lateral_m) <= RAM_LATERAL_M


func setup(track: Track, race_player: ArcadeCar, race_cars: Array[ArcadeCar], race: RaceManager) -> void:
	_track = track
	player = race_player
	_cars = race_cars
	_red = _lamp_material(LIGHT_RED)
	_red_on_written = null
	_blue = _lamp_material(LIGHT_BLUE)
	_hud = PursuitHud.new()
	add_child(_hud)
	if race != null and not race.race_started.is_connected(start):
		race.race_started.connect(start)
	_race = race
	if race != null and not race.race_finished.is_connected(_on_race_finished):
		race.race_finished.connect(_on_race_finished)
	_survive_s = _event_survive_s()


## Begins the chase at heat 1. The first police car is spawned on the next step. Called on GO.
func start() -> void:
	_active = true
	state.start(1, _survive_s)
	_spawn_t = 0.0
	_ram_cd = 0.0
	_roadblock_cd = 0.0
	_had_police = false
	_nearest_m = INF
	_box = [null, null]
	_update_hud()


func _physics_process(delta: float) -> void:
	if _active:
		step(delta)
	elif state.phase != PursuitState.Phase.BUSTED:
		clear_unseen()  # the chase is over and the race runs on: the police leave the road (a bust keeps them, it ends the race)


## One simulation step. Public so tests can drive the rules without waiting for physics frames.
func step(delta: float) -> void:
	if not _active or _track == null or player == null:
		return
	if _race != null and _race.player_finished():
		_stop_chase()  # the player crossed the line: no more bust or escape; the rest of the race runs on
		return
	_spawn_t = maxf(_spawn_t - delta, 0.0)
	_roadblock_cd = maxf(_roadblock_cd - delta, 0.0)
	_ram_cd = maxf(_ram_cd - delta, 0.0)
	_player_s = _track.get_progress(player.global_position, _player_s)
	cull()
	# Spawn before the rules tick, so the first police car exists when the chase is judged (no false escape on GO).
	if _spawn_t <= 0.0 and police.size() < max_police_for_heat(state.heat) and spawn_police():
		_spawn_t = SPAWN_INTERVAL_S
	if police.is_empty() and not _had_police:
		return  # every spawn spot blocked so far: no chase to escape from, so no reward
	if not _had_police:
		MusicPlayer.get_instance().play_pursuit()  # the first police car starts the chase track
	_had_police = true
	var nearest: float = INF
	for c: ArcadeCar in police:
		nearest = minf(nearest, c.global_position.distance_to(player.global_position))
	_nearest_m = nearest
	var spot: int = HidingSpots.index_at(_track_scene(), _player_s, _track.length)
	var seen: bool = _police_in_view()
	if seen and nearest > PursuitState.REACQUIRE_DISTANCE_M:
		nearest = PursuitState.REACQUIRE_DISTANCE_M  # a police car on the screen is not lost: no escape count while the player sees one
	state.tick(delta, nearest, player.speed_kmh, HidingSpots.cooldown_mult(spot >= 0, seen))
	if state.phase == PursuitState.Phase.BUSTED or state.phase == PursuitState.Phase.ESCAPED:
		_finish()
		return
	_assign_boxers()
	for c: ArcadeCar in police:
		var drv: PoliceDriver = c.get_node_or_null(DRIVER_NAME) as PoliceDriver
		if drv != null:
			drv.heat = state.heat
			drv.skill = SKILL_BASE + SKILL_PER_HEAT * float(state.heat)
			drv.player_s = _player_s
			drv.box_side = _box_side_of(c)
			drv.box_ahead_m = BOX_AHEAD_M
	_try_ram()
	if roadblock != null and _wrap(_player_s - roadblock.progress) > ROADBLOCK_PASSED_M:
		_clear_roadblock()
	if state.can_request_roadblock() and roadblock == null and _roadblock_cd <= 0.0:
		try_roadblock()
	_update_hud()


## Keeps the boxing cars: a left and a right car while heat allows, each kept until it leaves the chase. A new car
## fills only an empty side, so removing one car never moves the other one to the other side.
func _assign_boxers() -> void:
	var need: int = boxers_for_heat(state.heat)
	for i: int in 2:
		if i >= need or _box[i] == null or not is_instance_valid(_box[i]) or not police.has(_box[i]):
			_box[i] = null
	for c: ArcadeCar in police:
		if _box[0] == null and need > 0 and c != _box[1]:
			_box[0] = c
		elif _box[1] == null and need > 1 and c != _box[0]:
			_box[1] = c


## Box side of a police car from its boxing slot: -1 left, +1 right, 0 chases.
func _box_side_of(c: ArcadeCar) -> int:
	if c == _box[0] and c != null:
		return -1
	return 1 if c == _box[1] and c != null else 0


## Spawns police until the heat cap is reached (no interval). Returns how many were spawned.
func top_up() -> int:
	var n: int = 0
	while police.size() < max_police_for_heat(state.heat) and spawn_police():
		n += 1
	return n


## Build the patrol meshes under the loading card. No physics, siren or spawn position before GO.
func prepare_patrols() -> void:
	for heat: int in [1, INTERCEPTOR_HEAT, BOXERS_HEAT]:
		var model := _police_model(0, heat)
		if model.is_empty() or _prepared.has(model["scene"]):
			continue
		var car := CarFactory.create(model["scene"], model["spec"] as CarSpec, POLICE_PAINT)
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.hide()
		add_child(car)
		_prepared[model["scene"]] = car


## Spawns one police car behind the player, out of the camera view when a candidate spot allows it.
## Returns false when every candidate spot is blocked by a car.
func spawn_police() -> bool:
	var model: Dictionary = _police_model(police.size())
	if model.is_empty() or _track == null or player == null:
		return false
	_player_s = _track.get_progress(player.global_position, _player_s)
	var lateral: float = _track.get_lateral_offset(player.global_position, _player_s)
	var view: Camera3D = get_viewport().get_camera_3d()
	var spot: Transform3D = Transform3D.IDENTITY
	var found: bool = false
	var hidden: bool = false
	for dist: float in SPAWN_DISTANCES_M:
		var s: float = _player_s - dist
		var span := _track.get_road_span(s)
		if span.y - span.x < 3.0:
			continue
		var t := _track.get_tangent_at(s)
		for side: float in SPAWN_SIDE_M:
			var lat := clampf(lateral + side, span.x + 1.5, span.y - 1.5)
			var pos: Vector3 = _track.get_point_at(s) + Vector3(-t.z, 0.0, t.x) * lat
			pos.y += SPAWN_HEIGHT_M
			if not _spot_free(pos):
				continue
			spot = Transform3D(Basis.looking_at(t, Vector3.UP), pos)
			found = true
			hidden = view == null or not view.is_position_in_frustum(pos)
			if hidden:
				break
		if hidden:
			break
	if not found:
		return false
	last_spawn_hidden = hidden
	var car: ArcadeCar
	if _prepared.has(model["scene"]):
		car = _prepared[model["scene"]]
		_prepared.erase(model["scene"])
		car.global_transform = spot
		car.process_mode = Node.PROCESS_MODE_INHERIT
		car.show()
	else:
		car = CarFactory.create(str(model["scene"]), model["spec"] as CarSpec, POLICE_PAINT)
		add_child(car)
		car.global_transform = spot
	_add_lights(car)
	PursuitSiren.attach(car)
	var drv := PoliceDriver.new()
	drv.name = DRIVER_NAME
	drv.noise_seed = police.size() + 1
	car.add_child(drv)
	drv.setup(_track)
	if ambient_traffic.size() > 0:
		drv.set_ambient(ambient_traffic)
	drv.player = player
	drv.set_racing(true)
	police.append(car)
	_sync_drivers()
	return true


## Removes police that fell DESPAWN_M behind the player or ran that far ahead. Returns how many were removed.
func cull() -> int:
	var before := police.size()
	var removed: int = 0
	for i: int in range(police.size() - 1, -1, -1):
		var c: ArcadeCar = police[i]
		if not is_instance_valid(c):
			police.remove_at(i)
			continue
		if absf(_wrap(_progress_of(c) - _player_s)) > DESPAWN_M:
			police.remove_at(i)
			_hints.erase(c)
			if _box.has(c):
				_box[_box.find(c)] = null
			c.queue_free()
			removed += 1
	if police.size() != before:
		_sync_drivers()
	return removed


## After the chase (escaped, or the player finished) the police leave: a car goes as soon as the camera does not see it,
## or once it is DESPAWN_M from the player. Until 2026-12-14 the cars stayed where _stop_chase left them, drivers off: they
## coasted to a stop and blocked the rest of the race. Returns how many were removed.
func clear_unseen() -> int:
	if police.is_empty():
		return 0
	var before := police.size()
	var view: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var removed: int = 0
	for i: int in range(police.size() - 1, -1, -1):
		var c: ArcadeCar = police[i]
		if is_instance_valid(c):
			# shortcut: the car's origin stands for the whole car, so one leaving at the frame edge can vanish with a corner still in view; test its bounds if that is ever seen
			var seen: bool = view != null and view.is_position_in_frustum(c.global_position)
			if seen and (player == null or c.global_position.distance_to(player.global_position) <= DESPAWN_M):
				continue
			_hints.erase(c)
			if _box.has(c):
				_box[_box.find(c)] = null
			c.queue_free()
			removed += 1
		police.remove_at(i)
	if police.size() != before:
		_sync_drivers()
	return removed


## Placement and steering must agree on how far an oncoming car can travel before the exit.
static func roadblock_exit_margin(traffic_ms: float) -> float:
	return ROADBLOCK_CLEARANCE_M + ROADBLOCK_BRAKING_S * maxf(-traffic_ms, 0.0)


## Leave room to line up and exit. Predict civilian positions at the player's arrival, including across the lap seam.
func _gap_clear(dist: float, left: bool) -> bool:
	var arrival: float = dist / maxf(player.forward_speed, ROADBLOCK_MIN_APPROACH_MS)
	for c: TrafficCar in ambient_traffic:
		if not is_instance_valid(c) or not c.placed or (c.lat < 0.0) != left:
			continue
		var offset: float = _wrap(c.s - _player_s - dist)
		var at_arrival: float = offset + float(c.dir) * c.speed * arrival
		# Give a driver braking into a bend time to clear the gap before an oncoming car arrives.
		var exit_margin := roadblock_exit_margin(float(c.dir) * c.speed)
		# Steering reacts to traffic in the opening now, even if it should be gone by arrival.
		if offset > -dist and minf(offset, at_arrival) < exit_margin:
			return false
		if at_arrival > -ROADBLOCK_CLEARANCE_M and at_arrival < exit_margin:
			return false
	return true


func _approach_cost(dist: float) -> float:
	var s := _player_s + dist
	var turn := 0.0
	var span := _track.get_road_span(s)
	var inset := 0.0
	for offset: float in [-40.0, -20.0, 0.0, 20.0]:
		turn += absf(_track.get_curvature(s + offset))
		var nearby := _track.get_road_span(s + offset)
		inset = maxf(inset, maxf(nearby.x - span.x, span.y - nearby.y))
	# Either side may be needed. Prefer an opening drivers can line up with before the kerb widens.
	var room := Roadblock.OPEN_LANE_M * 0.5 - Roadblock.EDGE_MARGIN_M
	return turn + 1.0 / dist + maxf(0.0, inset - room) / ROADBLOCK_CLEARANCE_M


## Places barriers ahead of the player. Only meaningful at heat 3+ (PursuitState.can_request_roadblock is the gate
## in step). Returns false when one is already up or no safe spot exists.
func try_roadblock() -> bool:
	if roadblock != null or _track == null or player == null:
		return false
	var positions: PackedVector3Array = _car_positions()
	# Prefer a straight approach with enough distance for the whole pack to merge.
	var distances := Array(ROADBLOCK_AHEAD_M)
	distances.sort_custom(func(a: float, b: float) -> bool: return _approach_cost(a) < _approach_cost(b))
	for dist: float in distances:
		var left: bool = int(_player_s / 50.0) % 2 == 1
		if not _gap_clear(dist, left):
			left = not left
			if not _gap_clear(dist, left):
				continue
		var rb: Roadblock = Roadblock.build(_track, _player_s + dist, positions, left, Settings.difficulty == "easy")
		if rb != null:
			add_child(rb)
			roadblock = rb
			_sync_drivers()
			_park_block_cars(rb)
			_roadblock_cd = ROADBLOCK_COOLDOWN_S
			return true
	return false


## The sensing list includes live patrols without adding them to the standings.
func _sync_drivers() -> void:
	var moving := _cars + police
	for car: ArcadeCar in moving:
		if not is_instance_valid(car):
			continue
		var driver := car.get_node_or_null(DRIVER_NAME if car in police else RaceScene.AI_NAME) as AIDriver
		if driver != null:
			driver.set_traffic(moving)
			if car != player:  # the career bot supplies its own waypoint
				driver.roadblock = roadblock


## Frees the roadblock and its parked patrol cars.
func _clear_roadblock() -> void:
	if roadblock != null:
		roadblock.queue_free()
		roadblock = null
		_sync_drivers()
	for c: ArcadeCar in _block_cars:
		if is_instance_valid(c):
			c.queue_free()
	_block_cars.clear()


## Patrol cars stand behind the barrier line with their light bars on: a frozen body, no driver, no
## siren. Skipped when the patrol model is missing.
func _park_block_cars(rb: Roadblock) -> void:
	if not (ResourceLoader.exists(PATROL_SCENE) and ResourceLoader.exists(PATROL_SPEC)):
		return
	var spec: CarSpec = load(PATROL_SPEC) as CarSpec
	if spec == null:
		return
	for spot: Transform3D in rb.car_spots:
		var car: ArcadeCar = CarFactory.create(PATROL_SCENE, spec, POLICE_PAINT)
		add_child(car)
		car.global_transform = Transform3D(spot.basis, spot.origin + Vector3(0.0, SPAWN_HEIGHT_M, 0.0))
		car.set_frozen_for_grid(true)
		_add_lights(car)
		_block_cars.append(car)


## A police car directly behind the player rams it from heat 3: an impulse on the player's body (a push, a kick toward
## the nearer kerb and a loss of forward speed), the heat clock pushed on, then a cooldown.
func _try_ram() -> void:
	if state.heat < RAM_HEAT or _ram_cd > 0.0 or player == null:
		return
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	var right: Vector3 = player.global_transform.basis.x
	right.y = 0.0
	for c: ArcadeCar in police:
		var off: Vector3 = player.global_position - c.global_position
		var flat: Vector3 = Vector3(off.x, 0.0, off.z)
		if can_ram(state.heat, _ram_cd, flat.length(), flat.dot(fwd) > 0.0, absf(flat.dot(right.normalized()))):
			var v_long: float = maxf(player.linear_velocity.dot(fwd.normalized()), 0.0)
			var rn: Vector3 = right.normalized()
			var side: float = signf(_track.get_lateral_offset(player.global_position, _player_s)) if _track != null else 0.0
			if side == 0.0:
				side = signf(flat.dot(rn)) if flat.dot(rn) != 0.0 else 1.0
			var dv: Vector3 = flat.normalized() * RAM_DELTA_V_MS + rn * side * RAM_LATERAL_KICK_MS - fwd.normalized() * v_long * RAM_SPEED_LOSS
			player.apply_central_impulse(dv * player.mass)
			state.add_pressure(RAM_PRESSURE_S)
			_ram_cd = RAM_COOLDOWN_S
			return


## True when a police car is inside the camera frustum (the view the player has). No camera means no sight.
func _police_in_view() -> bool:
	if not is_inside_tree():
		return false
	var view: Camera3D = get_viewport().get_camera_3d()
	if view == null:
		return false
	for c: ArcadeCar in police:
		if view.is_position_in_frustum(c.global_position):
			return true
	return false


## Track scene of the race this node runs in ("" for a test race with no RaceScene).
func _track_scene() -> String:
	var n: Node = get_parent()
	while n != null and not (n is RaceScene):
		n = n.get_parent()
	if n == null or (n as RaceScene).config_used == null:
		return ""
	return (n as RaceScene).config_used.track_scene


func _stop_chase() -> void:
	_active = false
	_set_gap_guidance(false)
	# Only the pursuing cars stay for the bust photo. Retire static obstacles on every exit.
	_clear_roadblock()
	if _hud != null:
		_hud.clear()
	PursuitSiren.stop_all(police)
	for c: ArcadeCar in police:
		var drv: AIDriver = c.get_node_or_null(DRIVER_NAME) as AIDriver
		if drv != null:
			drv.enabled = false


func _on_race_finished(_results: Array[Dictionary]) -> void:
	_stop_chase()


func _finish() -> void:
	_stop_chase()
	if state.phase == PursuitState.Phase.ESCAPED:
		escape_reward = roundi(ESCAPE_REWARD_PER_HEAT * state.heat * _event_mult())  # the event's mult shown on the select screen
		GameState.add_cash(escape_reward)
		get_tree().create_timer(BANNER_S, false).timeout.connect(_hud.clear)
	elif state.phase == PursuitState.Phase.BUSTED:
		busted.emit()
	if state.phase == PursuitState.Phase.ESCAPED or state.phase == PursuitState.Phase.BUSTED:
		UiSounds.play(&"race_finish_sting", 0.0, 1.0 if state.phase == PursuitState.Phase.ESCAPED else 0.7)  # low sting on a bust
		MusicPlayer.get_instance().duck(-10.0, 0.15)
		get_tree().create_timer(2.5).timeout.connect(func() -> void: MusicPlayer.get_instance().unduck(1.0))
	_update_hud()


## True when a survive goal was really met: its time of chase passed without a bust. A survive event also ends when the
## police are lost (a full cooldown), which is an escape and is shown as one. Until 2026-12-14 every end of a survive
## event read SURVIVED, also the usual one 8 s after GO (pursuit ROOT_CAUSE.md 4.6: a fast car loses the patrol car at once).
func survived() -> bool:
	return _survive_s > 0.0 and state.phase == PursuitState.Phase.ESCAPED and state.total_s >= _survive_s


func _set_gap_guidance(active: bool) -> void:
	if active != _guiding_gap:
		_guiding_gap = active
		gap_guidance.emit(active)


func _update_hud() -> void:
	if _hud == null:
		return
	_hud.set_heat(state.heat, PursuitState.MAX_HEAT)
	if state.phase == PursuitState.Phase.BUSTED:
		_hud.set_banner(I18n.t("pursuit.busted"))
	elif state.phase == PursuitState.Phase.ESCAPED:
		_hud.set_banner(I18n.t("pursuit.survived" if survived() else "pursuit.escaped") % escape_reward)
	else:
		_hud.set_banner("")
	_hud.set_goal(_goal_text())
	var hint := _hint_text()
	_hud.set_hint(hint)
	_set_gap_guidance(not hint.is_empty() and _gap_ahead())
	var bust: float = state.bust_s / PursuitState.BUST_TIME_S
	var escape: float = state.cooldown_s / PursuitState.ESCAPE_TIME_S if state.phase == PursuitState.Phase.COOLDOWN else 0.0
	_hud.set_nearest(_nearest_m)
	_hud.set_gauges(bust, escape, _radar_points())


## Evade bonus of this chase: the cash paid on ESCAPED (0 until then). The results screen line reads it.
func evade_bonus() -> int:
	return escape_reward


## Survive goal of the event this race runs. The race scene keeps the RaceConfig; walk up to it (no RaceScene edit).
func _event_survive_s() -> float:
	var ev: Dictionary = _event_data()
	return float(ev.get("survive_s", 0.0))


## Reward multiplier of the event this race runs (1.0 when it has none, e.g. a test race).
func _event_mult() -> float:
	return float(_event_data().get("mult", 1.0))


func _event_data() -> Dictionary:
	var n: Node = get_parent()
	while n != null and not (n is RaceScene):
		n = n.get_parent()
	if n == null or (n as RaceScene).config_used == null:
		return {}
	return EventCatalog.find((n as RaceScene).config_used.event_id)


## A roadblock stays in the scene behind the car for a while. Only guide to a gap still ahead.
func _gap_ahead() -> bool:
	if not is_instance_valid(roadblock):
		return false
	var ahead := _wrap(roadblock.progress - _player_s)
	return ahead > 0.0 and ahead <= ROADBLOCK_AHEAD_M[-1] + 0.001


func _hint_text() -> String:
	if _track == null or not _active or state.bust_s > 0.0:
		return ""
	if state.phase != PursuitState.Phase.CHASE and state.phase != PursuitState.Phase.COOLDOWN:
		return ""
	if _gap_ahead():
		var ahead := _wrap(roadblock.progress - _player_s)
		return I18n.t("pursuit.gap.left" if roadblock.gap_on_left else "pursuit.gap.right") % maxi(1, roundi(ahead))
	if HidingSpots.index_at(_track_scene(), _player_s, _track.length) < 0:
		return ""
	return I18n.t("pursuit.hide.seen" if _police_in_view() else "pursuit.hide.on")


## Empty once the chase is over: the banner says how it ended, and a survive clock that still shows time left would contradict it.
func _goal_text() -> String:
	if state.phase == PursuitState.Phase.ESCAPED or state.phase == PursuitState.Phase.BUSTED:
		return ""
	if _survive_s <= 0.0:
		return I18n.t("pursuit.goal.escape")
	var left: int = ceili(maxf(_survive_s - state.total_s, 0.0))
	return I18n.t("pursuit.goal.survive") % [left / 60, left % 60]


## Police positions in the player's frame: x = metres to the right, y = metres ahead (negative = behind).
func _radar_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	if player == null:
		return out
	var inv: Basis = player.global_transform.basis.inverse()
	for c: ArcadeCar in police:
		var rel: Vector3 = inv * (c.global_position - player.global_position)
		out.append(Vector2(rel.x, -rel.z))
	return out


func _process(delta: float) -> void:
	if (police.is_empty() and _block_cars.is_empty()) or _red == null:
		return
	_flash_t += delta
	var red_on: bool = int(_flash_t / LIGHT_FLASH_S) % 2 == 0
	if red_on == _red_on_written:  # a material write re-uploads it: only on a flash change, not every frame
		return
	_red_on_written = red_on
	_red.emission_energy_multiplier = LIGHT_LIT_ENERGY if red_on else 0.15
	_blue.emission_energy_multiplier = 0.15 if red_on else LIGHT_LIT_ENERGY
	if _hud != null:
		_hud.set_flash(red_on)


func _progress_of(c: ArcadeCar) -> float:
	var hint: float = _hints.get(c, -1.0)
	var s: float = _track.get_progress(c.global_position, hint)
	_hints[c] = s
	return s


## Signed distance along the track, wrapped to half a lap either way.
func _wrap(d: float) -> float:
	var lap: float = _track.length
	return fposmod(d + lap * 0.5, lap) - lap * 0.5


func _spot_free(p: Vector3) -> bool:
	for c: ArcadeCar in _cars:
		if _blocks_spawn(c, p):
			return false
	for c: ArcadeCar in police:
		if _blocks_spawn(c, p):
			return false
	for c: TrafficCar in ambient_traffic:
		if is_instance_valid(c) and c.placed and _blocks_spawn(c, p):
			return false
	return true


static func _blocks_spawn(car: RigidBody3D, pos: Vector3) -> bool:
	var from := car.global_position
	if from.distance_to(pos) < SPAWN_CLEAR_M:
		return true
	if car.linear_velocity.dot(pos - from) <= 0.0:
		return false
	var closest := Geometry3D.get_closest_point_to_segment(pos, from, from + car.linear_velocity * SPAWN_LEAD_S)
	return closest.distance_to(pos) < SPAWN_PATH_M


func _car_positions() -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for c: ArcadeCar in _cars:
		out.append(c.global_position)
	for c: ArcadeCar in police:
		out.append(c.global_position)
	for c: TrafficCar in ambient_traffic:
		if is_instance_valid(c) and c.placed:
			out.append(c.global_position)
	return out


## Model for the police car at this list index: the boxers (first two, from BOXERS_HEAT) are SUVs, the rest are
## patrol cars below INTERCEPTOR_HEAT and interceptors from it. Fallback: the Istanbul sedan, then the first catalog
## car, so a build without the new models still runs.
func _police_model(index: int, heat: int = state.heat) -> Dictionary:
	var scene_path: String = POLICE_SCENE
	var spec_path: String = POLICE_SPEC
	if index < boxers_for_heat(heat):
		scene_path = SUV_SCENE
		spec_path = SUV_SPEC
	elif heat >= INTERCEPTOR_HEAT:
		scene_path = INTERCEPTOR_SCENE
		spec_path = INTERCEPTOR_SPEC
	else:
		scene_path = PATROL_SCENE
		spec_path = PATROL_SPEC
	if not (ResourceLoader.exists(scene_path) and ResourceLoader.exists(spec_path)):
		scene_path = POLICE_SCENE
		spec_path = POLICE_SPEC
	if not (ResourceLoader.exists(scene_path) and ResourceLoader.exists(spec_path)):
		var ids: Array[String] = CarCatalog.available_ids()
		if ids.is_empty():
			return {}
		scene_path = CarCatalog.scene_path(ids[0])
		spec_path = CarCatalog.spec_path(ids[0])
	var spec: CarSpec = load(spec_path) as CarSpec
	if spec == null:
		return {}
	if spec_path == PATROL_SPEC:
		spec = tuned_spec(spec, PATROL_TOP_KMH)
	elif spec_path == SUV_SPEC:
		spec = tuned_spec(spec, SUV_TOP_KMH)
	return {"scene": scene_path, "spec": spec}


## A copy of spec with at least min_top_kmh as top speed and the engine force scaled with it (the force curve is read
## against the top speed, so the car really gets there). The shared resource is never changed.
static func tuned_spec(spec: CarSpec, min_top_kmh: float) -> CarSpec:
	if spec.top_speed_kmh >= min_top_kmh:
		return spec
	var c: CarSpec = spec.duplicate() as CarSpec
	c.engine_force = spec.engine_force * min_top_kmh / maxf(spec.top_speed_kmh, 1.0)
	c.top_speed_kmh = min_top_kmh
	return c


func _add_lights(car: ArcadeCar) -> void:
	# The three patrol scenes size the mount to the existing lens. It must move with body roll.
	var bar := car.find_child("LightBar", true, false) as Node3D
	if bar == null:  # fallback sedan without a roof rack
		bar = Node3D.new()
		bar.name = "LightBar"
		bar.position = Vector3(0.0, _roof_y(car) + LIGHT_BAR_HALF_H_M, 0.0)
		bar.scale = Vector3(1.0, LIGHT_BAR_HALF_H_M * 2.0, 0.22)
		car.add_child(bar)
	for side: float in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.49, 1.0, 1.0)
		lamp.mesh = box
		lamp.position.x = 0.25 * side
		lamp.material_override = _red if side < 0.0 else _blue
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.add_child(lamp)


## Top of the car body meshes in car space, so the light bar sits on the roof of whichever model is used.
func _roof_y(car: ArcadeCar) -> float:
	var top: float = -INF
	var inv: Transform3D = car.global_transform.affine_inverse()
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		if m.mesh != null:
			top = maxf(top, (inv * m.global_transform * m.get_aabb()).end.y)
	return top if top > -INF else LIGHT_BAR_Y_M


func _lamp_material(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.emission_enabled = true
	m.emission = colour
	m.emission_energy_multiplier = LIGHT_LIT_ENERGY
	return m
