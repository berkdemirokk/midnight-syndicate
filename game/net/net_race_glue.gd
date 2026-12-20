class_name NetRaceGlue
extends Node
## Client side of an online race. Attached to the race scene only when RaceConfig.net_hold_grid is set.
## Places the local car on its server grid slot, starts the shared countdown on the server start message,
## sends the local car state at SNAP_HZ once the race is green, draws the remote cars from snapshots that are
## INTERP_DELAY_S behind, and shows the results the server computed. Remote cars are frozen visuals (no AI).

const SAMPLES_MAX: int = 32
const MENU_SCENE: String = "res://ui/menus/main_menu.tscn"

var _scene: RaceScene = null
var _session: NetSession = null
var _started: bool = false
var _done: bool = false
var _send_t: float = 0.0
var _seq: int = 0
var _cars: Dictionary = {}  ## pid -> ArcadeCar (visual only)
var _names: Dictionary = {}  ## pid -> display name, from the start message
var _samples: Dictionary = {}  ## pid -> RemoteBuffer
var _absent: Dictionary = {}  ## only a server roster change can restore a remote car after a drop
var _last_origin: Vector3 = Vector3.ZERO
var _has_last: bool = false


## Creates the glue under world and binds it to the scene. Safe to call when no online session is running.
static func attach(scene: RaceScene, world: Node3D) -> NetRaceGlue:
	var g := NetRaceGlue.new()
	g.name = "NetRaceGlue"
	world.add_child(g)
	g._bind(scene)
	return g


func _bind(scene: RaceScene) -> void:
	_scene = scene
	_session = NetSession.get_or_create(get_tree())
	if _session.role != NetSession.ROLE_CLIENT:
		# A disconnect during the scene change precedes our signal subscription.
		if _session.last_message != "":
			_on_lost(_session.last_message)
		return
	_session.snapshot_received.connect(_on_snapshot)
	_session.peer_left.connect(_on_peer_left)
	_session.lobby_changed.connect(_on_roster)
	_session.results_received.connect(_on_results)
	_session.connection_lost.connect(_on_lost)
	_session.race_starting.connect(_on_start)
	_session.order_received.connect(_on_order)
	if not _session.race_info.is_empty():
		# Deferred: attach runs while the race scene is still being built, and the countdown's grid intro needs the
		# camera that is made after it (called at once it raised "start_grid_intro in base Nil" on every online start).
		_on_start.call_deferred(_session.race_info)


func _on_start(info: Dictionary) -> void:
	if _done or _started or _scene == null or _scene.track == null or _scene.player == null:
		return
	_started = true
	var grid: Dictionary = info.get("grid", {})
	if not grid.has(_session.my_pid):
		_on_lost(I18n.t("net.not_in_race"))
		return
	_names = info.get("names", {})
	var track: Track = _scene.track
	var car_ids: Dictionary = info["cars"]
	if _scene.config_used.car_scene != CarCatalog.scene_path(_session.my_car_id) \
			or _scene.config_used.car_spec_path != CarCatalog.spec_path(_session.my_car_id):
		_on_lost(I18n.t("net.reject_car"))
		return
	_scene.player.reset_to(track.get_grid_transform(int(grid[_session.my_pid])))
	_scene.player.set_frozen_for_grid(true)
	for pid: int in grid:
		if pid == _session.my_pid:
			continue
		var id: String = car_ids[pid]
		if not NetConfig.car_usable(id):
			_on_lost(I18n.t("net.reject_car"))
			return
		var spec: CarSpec = load(CarCatalog.spec_path(id)) as CarSpec
		if spec == null:
			_on_lost(I18n.t("net.reject_car"))
			return
		var car: ArcadeCar = CarFactory.create(CarCatalog.scene_path(id), spec, _scene.config_used.opponent_paint(pid))
		if car.get_meta("dev_car", false):
			car.free()
			_on_lost(I18n.t("net.reject_car"))
			return
		get_parent().add_child(car)
		_scene._dress_car(car, true)
		car.set_physics_process(false)
		# ghost: a frozen remote copy is a static wall on this machine (a finished car parked past the line stopped the
		# local car 4 m short and cost it the race, net_ingame run 2026-11-28); positions come only from the server relay
		car.collision_layer = 0
		car.collision_mask = 0
		car.reset_to(track.get_grid_transform(int(grid[pid])))
		car.set_frozen_for_grid(true)
		_cars[pid] = car
		_samples[pid] = RemoteBuffer.new()
	if not _session.final_rows.is_empty():
		_on_results(_session.final_rows)
		return
	_on_roster(_session.lobby_players())
	# until the first live order arrives, the standings show the grid
	var grid_rows: Array = []
	for pid: int in grid:
		grid_rows.append({"pid": pid, "place": int(grid[pid]) + 1, "lap": 0, "dist": 0.0})
	_on_order(grid_rows)
	if bool(info.get("resume", false)):
		var seat := _session.resume
		if not NetProtocol.valid_resume(seat) or not _scene.race.resume_online(seat["xf"], seat["vel"], seat["distance"], seat["elapsed"], seat["lap_start"]):
			_on_lost(I18n.t("net.not_in_race"))
			return
		_scene.player.nitro_amount = seat["nitro"]
		_scene.player.gear = clampi(seat["gear"], 0, maxi(1, _scene.player.spec.gear_ratios.size()))
		_seq = seat["seq"]
		_last_origin = _scene.player.global_position
		_has_last = true
	else:
		_session.countdown_started.connect(_scene.start_net_countdown, CONNECT_ONE_SHOT)
		_session.send_on_grid()


## Live standings: the server's order (4 Hz) becomes the HUD rows, with the cars shown in the race. Rows of pids
## this client does not know are skipped.
func _on_order(raw: Array) -> void:
	if not _started or _done or _scene == null or _scene.hud == null:
		return
	var rows: Array = []
	for r: Dictionary in NetProtocol.clean_order(raw, _scene.config_used.laps):
		var pid: int = r["pid"]
		if _absent.has(pid):
			continue
		var car: ArcadeCar = _scene.player if pid == _session.my_pid else _cars.get(pid) as ArcadeCar
		if car == null:
			continue
		rows.append({"car": car, "name": str(_names.get(pid, "")), "place": r["place"], "distance": r["dist"]})
	if not rows.is_empty():
		_scene.hud.set_online_rows(rows)


func _physics_process(delta: float) -> void:
	if not _started or _done or _scene == null or _scene.race == null or _scene.player == null:
		return
	# keep sending after the local finish until the server's results arrive: the local race (this player only) ends at
	# the line, and stopping there left the last state one send interval (about 2 m) short of the server's line (DNF)
	if _scene.race.state != RaceManager.State.RACING and _scene.race.state != RaceManager.State.FINISHED:
		return
	_send_t += delta
	var step: float = 1.0 / NetConfig.SNAP_HZ
	if _send_t < step:
		return
	_send_t -= step
	_seq += 1
	var p: ArcadeCar = _scene.player
	var steer: float = p.input.steer if p.input != null else 0.0
	# A move this long between two sent states is a reset (R key, stuck recovery): the server accepts one short jump.
	var reset: bool = _has_last and p.global_position.distance_to(_last_origin) > NetConfig.RESET_TRIGGER_M
	_last_origin = p.global_position
	_has_last = true
	_session.send_state(_seq, p.global_transform, p.linear_velocity, steer, reset, p.input.brake if p.input != null else 0.0,
			p.nitro_amount, p.gear)


func _process(delta: float) -> void:
	if _done or _cars.is_empty():
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	for pid: int in _cars:
		var buffer: RemoteBuffer = _samples.get(pid)
		if buffer == null or buffer.is_empty():
			continue
		var car: ArcadeCar = _cars[pid]
		var pose := buffer.sample(now)
		update_remote_wheels(car, pose.origin - car.global_position, -pose.basis.z, buffer.steer, delta)
		# As in ReplayPlayer, the frozen body carries velocity for CarVisual's sprung pitch and roll.
		car.linear_velocity = buffer.velocity
		car.input.brake = buffer.brake
		car.global_transform = pose
		car.reset_physics_interpolation()


## Remote bodies stay frozen and non-colliding. Roll only as far as the rendered car actually moved.
static func update_remote_wheels(car: ArcadeCar, travel: Vector3, forward: Vector3, steer: float, delta: float) -> void:
	if delta <= 0.0 or travel.length() > NetConfig.MAX_SPEED_MS * delta:
		car.speed_kmh = 0.0
		car.forward_speed = 0.0
		return
	car.forward_speed = travel.dot(forward.normalized()) / delta
	car.speed_kmh = travel.length() * ArcadeCar.KMH_PER_MS / delta
	car.advance_wheels(car.forward_speed, delta)
	var ratio := clampf(absf(car.forward_speed) * ArcadeCar.KMH_PER_MS / maxf(car.spec.top_speed_kmh, 1.0), 0.0, 1.0)
	car.steer_angle_rad = lerpf(car.steer_angle_rad, steer * car.steering_lock(ratio), 1.0 - exp(-14.0 * delta))


## The snapshots of one remote car and where to draw it now (tests/test_net_latency.gd drives it over a simulated link).
## Built for internet links. Snapshots are placed on the sender's own clock (sequence number over SNAP_HZ), not on
## their arrival time, so jitter does not speed the car up and slow it down. When the link stalls (two snapshots lost
## in a row, a Wi-Fi hiccup) the car keeps its last speed for at most EXTRAPOLATE_MAX_S instead of freezing and then
## leaping: measured on the simulated link, stamping by arrival gave steps of 3.6 m in one frame against 0.9 m.
class RemoteBuffer extends RefCounted:
	const OFFSET_CREEP_S: float = 0.0005  ## per snapshot: lets the clock offset follow a route that got slower (10 ms/s)
	const RESTART_GAP_S: float = 1.0  ## a sequence this far back is a sender that started again (rejoin), not reordering

	var steer := 0.0
	var brake := 0.0
	var velocity := Vector3.ZERO
	var _samples: Array = []  ## [sender_time_s, xf, steer, reset, brake, velocity], oldest first
	var _offset: float = INF  ## local clock minus sender clock over the fastest path seen lately

	func is_empty() -> bool:
		return _samples.is_empty()

	## A snapshot that arrived at arrival_s (local clock) with the sender's sequence number.
	func push(arrival_s: float, seq: int, xf: Transform3D, steering: float = 0.0, reset: bool = false, pedal: float = 0.0, vel: Vector3 = Vector3.ZERO) -> void:
		var sent: float = float(seq) / NetConfig.SNAP_HZ
		if not _samples.is_empty() and sent <= float((_samples[_samples.size() - 1] as Array)[0]):
			if float((_samples[_samples.size() - 1] as Array)[0]) - sent < RESTART_GAP_S:
				return  # late or duplicate: the newer state is already in
			_samples.clear()
			_offset = INF
		_offset = minf(_offset + OFFSET_CREEP_S, arrival_s - sent)
		# Older relays or a lost reset packet can leave a discontinuity with no flag.
		if not _samples.is_empty():
			var previous: Array = _samples.back()
			var limit := NetConfig.MAX_SPEED_MS * (sent - float(previous[0])) * NetConfig.JUMP_FACTOR + NetConfig.JUMP_SLACK_M
			reset = reset or (previous[1] as Transform3D).origin.distance_to(xf.origin) > limit
		_samples.append([sent, xf, clampf(steering, -1.0, 1.0) if is_finite(steering) else 0.0, reset, pedal, vel])
		while _samples.size() > NetRaceGlue.SAMPLES_MAX:
			_samples.pop_front()

	func _read_motion(frame: Array) -> void:
		steer = float(frame[2])
		brake = float(frame[4])
		velocity = frame[5]

	## The transform to draw at local time now_s: INTERP_DELAY_S behind the sender's clock.
	func sample(now_s: float) -> Transform3D:
		var t: float = now_s - _offset - NetConfig.INTERP_DELAY_S
		var first: Array = _samples[0]
		if t <= float(first[0]) or _samples.size() == 1:
			_read_motion(first)
			return first[1]
		# The wheels and chassis use the same delayed instant, including on a jittery link.
		for i: int in range(1, _samples.size()):
			var b: Array = _samples[i]
			if t <= float(b[0]):
				var a: Array = _samples[i - 1]
				if b[3]:
					var pose: Array = a if t < float(b[0]) else b
					_read_motion(pose)
					return pose[1]
				var k := (t - float(a[0])) / (float(b[0]) - float(a[0]))
				steer = lerpf(float(a[2]), float(b[2]), k)
				brake = lerpf(float(a[4]), float(b[4]), k)
				velocity = (a[5] as Vector3).lerp(b[5], k)
				return (a[1] as Transform3D).interpolate_with(b[1] as Transform3D, k)
		var last: Array = _samples[_samples.size() - 1]
		_read_motion(last)
		if last[3]:
			return last[1]  # never extrapolate with the velocity of a teleport
		var prev: Array = _samples[_samples.size() - 2]
		var extrapolation: Vector3 = ((last[1] as Transform3D).origin - (prev[1] as Transform3D).origin) / maxf(float(last[0]) - float(prev[0]), 0.0001)
		var ahead: float = minf(t - float(last[0]), NetConfig.EXTRAPOLATE_MAX_S)
		return Transform3D((last[1] as Transform3D).basis, (last[1] as Transform3D).origin + extrapolation * ahead)


func _on_snapshot(pid: int, d: Dictionary) -> void:
	if _done or _absent.has(pid) or not _samples.has(pid):
		return
	var xf: Variant = d.get("xf")
	if not (xf is Transform3D) or not NetProtocol.xf_finite(xf):
		return
	var car: ArcadeCar = _cars[pid]
	if not car.visible:
		car.global_transform = xf
		car.reset_physics_interpolation()
		car.process_mode = Node.PROCESS_MODE_INHERIT
		car.visible = true
	var steer: Variant = d.get("steer")
	var vel: Variant = d.get("vel")
	var motion: Vector3 = vel if vel is Vector3 and NetProtocol.vec_finite(vel) and vel.length() <= NetConfig.MAX_SPEED_MS else Vector3.ZERO
	(_samples[pid] as RemoteBuffer).push(Time.get_ticks_msec() / 1000.0, int(d.get("seq", 0)) if d.get("seq") is int else 0,
			xf, float(steer) if steer is float else 0.0, d.get("reset", false) == true, NetProtocol.brake_input(d.get("brake")), motion)


func _on_peer_left(pid: int) -> void:
	if not _done and _cars.has(pid) and not _absent.has(pid):
		var car := _cars[pid] as ArcadeCar
		if is_instance_valid(_scene) and is_instance_valid(_scene.hud):
			_scene.hud.remove_online_car(car)
		_absent[pid] = true
		car.visible = false
		car.process_mode = Node.PROCESS_MODE_DISABLED
		_samples[pid] = RemoteBuffer.new()


func _on_roster(players: Array) -> void:
	if _done or not _started:
		return
	var connected: Dictionary = {}
	for p: Dictionary in players:
		connected[p["pid"]] = true
	for pid: int in _cars:
		if not connected.has(pid):
			_on_peer_left(pid)
		else:
			_absent.erase(pid)  # the first fresh snapshot will show the restored car


func _on_results(rows: Array) -> void:
	if _done or not _started:
		return
	_done = true
	FlightLog.finish_step("finish")
	var out: Array[Dictionary] = []
	for r: Variant in rows:
		var row: Dictionary = r
		var finished: bool = bool(row.get("finished", false))
		out.append({
			"name": str(row.get("name", "")),
			"position": int(row.get("position", 0)),
			"total_time": float(row.get("time", 0.0)) if finished else 0.0,
			"dnf": not finished,
			"finished": finished,
			"online": true,
			"best_lap": 0.0,
			"is_player": int(row.get("pid", -1)) == _session.my_pid,
		})
	if _scene.pause_menu != null:
		_scene.pause_menu.resume()
	if _scene.player_ai != null:
		_scene.player_ai.set_racing(false)
	var driver := _scene.player.get_node_or_null("PlayerDriver") as PlayerDriver
	if driver != null:
		driver.race_over = true
	for remote: ArcadeCar in _cars.values():
		var audio := remote.get_node_or_null("CarAudio") as CarAudio
		if audio != null:
			audio.set_enabled(false)
		remote.linear_velocity = Vector3.ZERO
	_scene.race.set_physics_process(false)
	_scene.last_results = out
	_scene.results_screen.set_replay_enabled(false)
	_scene.results_screen.show_results(out, {"online": true})
	_scene.results_screen.visible = true
	_scene._set_results_up(true)
	call_deferred("_leave_session")


func _on_lost(reason: String) -> void:
	if _done:
		return
	_done = true
	_session.last_message = reason
	call_deferred("_leave_session")
	call_deferred("_go_menu")


func _leave_session() -> void:
	if _session != null and _session.role != NetSession.ROLE_NONE:
		_session.close()


func _go_menu() -> void:
	# Router ignores goto while the grid is fading in.
	while is_inside_tree() and Router._busy:
		await get_tree().process_frame
	if is_inside_tree():
		Router.goto(MENU_SCENE)


func _exit_tree() -> void:
	_leave_session()
