extends "res://tests/test_case.gd"
## THROWAWAY probe: wall brushes and a keyboard-human lap on real tracks.

const K: float = 3.6
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"city": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
}
var steer_state: float = 0.0


func _p(s: String) -> void:
	print("PROBE ", s)


func _kb(car: ArcadeCar, target: float, delta: float = 1.0 / 60.0) -> void:
	var high: float = clampf(car.speed_kmh / 286.0, 0.0, 1.0)
	var rate: float = lerpf(6.0, 2.2, high)
	if target == 0.0:
		rate *= 2.5
	steer_state = move_toward(steer_state, target, rate * delta)
	car.input.steer = steer_state


func _only() -> PackedStringArray:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tracks="):
			return a.trim_prefix("--tracks=").split(",")
	return PackedStringArray(TRACKS.keys())


func test_wall_brush_tracks() -> void:
	if OS.get_cmdline_user_args().has("--laponly"):
		return
	for tn: String in _only():
		var track: Track = (load(TRACKS[tn]) as PackedScene).instantiate() as Track
		add(track)
		await frames(3)
		var L: float = track.length
		_p("TRACK %s length=%.0f width=%.1f" % [tn, L, track.width])
		var car := ArcadeCar.new()
		car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
		add(car)
		var n := 8
		for k in n:
			var s: float = L * (float(k) + 0.37) / float(n)
			for side: float in [1.0, -1.0]:
				for sp: float in [120.0, 200.0]:
					var c: Vector3 = track.get_point_at(s)
					var t: Vector3 = track.get_tangent_at(s)
					var yaw0: float = atan2(-t.x, -t.z)  # basis looking along t (-Z forward)
					var heading: float = yaw0 - side * deg_to_rad(15.0)  # rotate toward the side
					car.reset_to(Transform3D(Basis(Vector3.UP, heading), c + Vector3(0, 0.47, 0)))
					await frames(5)
					car.linear_velocity = -car.global_transform.basis.z * sp / K
					car.input.throttle = 1.0
					steer_state = 0.0
					var cnt := [0]
					var cb := func(_i: float, _pp: Vector3) -> void: cnt[0] += 1
					car.hit.connect(cb)
					var first := -1.0
					var minv := 999.0
					var stuck_t := 0.0
					var upright := 1.0
					var ymax := -999.0
					var y0: float = car.global_position.y
					var yaw_pk := 0.0
					var jump := 0.0
					var prev := car.global_position
					var air_t := 0.0
					var lat_end := 0.0
					var hit_v := 0.0
					for i in 300:
						_kb(car, 0.0)
						await frames(1)
						jump = maxf(jump, car.global_position.distance_to(prev))
						prev = car.global_position
						if cnt[0] > 0 and first < 0.0:
							first = float(i) / 60.0
							hit_v = car.speed_kmh
						if first >= 0.0:
							minv = minf(minv, car.speed_kmh)
							if car.speed_kmh < 8.0:
								stuck_t += 1.0 / 60.0
						upright = minf(upright, car.global_transform.basis.y.y)
						ymax = maxf(ymax, car.global_position.y - y0)
						yaw_pk = maxf(yaw_pk, absf(car.angular_velocity.y))
						if not car.is_grounded:
							air_t += 1.0 / 60.0
					lat_end = track.get_lateral_offset(car.global_position)
					_p("BRUSH %s s=%.0f side=%s v=%d | hits=%d first=%.2f vAtHit=%.0f minV=%.0f endV=%.0f stuck=%.2fs upright=%.2f yawPk=%.2f rise=%.2fm air=%.2fs latEnd=%.1f maxStepM=%.2f" % [tn, s, "R" if side > 0 else "L", int(sp), cnt[0], first, hit_v, minv, car.speed_kmh, stuck_t, upright, yaw_pk, ymax, air_t, lat_end, jump])
					car.hit.disconnect(cb)
		car.queue_free()
		track.queue_free()
		await frames(3)


## Keyboard human: bang-bang steering toward the racing line look-ahead, throttle/brake from line speed.
func test_keyboard_lap() -> void:
	for tn: String in _only():
		for skill in ["human"]:
			var track: Track = (load(TRACKS[tn]) as PackedScene).instantiate() as Track
			add(track)
			await frames(3)
			var car := ArcadeCar.new()
			car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
			add(car)
			car.reset_to(track.get_grid_transform(0))
			await frames(60)
			var cnt := [0]
			var cb := func(_i: float, _pp: Vector3) -> void: cnt[0] += 1
			car.hit.connect(cb)
			var dist := 0.0
			var last_s: float = track.get_progress(car.global_position)
			var ticks := 0
			var stuck_t := 0.0
			var stuck_events := 0
			var teleports := 0
			var prev := car.global_position
			var slip_hi := 0.0
			var spin_events := 0
			var reaction: Array[float] = []  # delayed steer decisions (human latency 0.15s)
			var t_since_hit := 99.0
			var max_off := 0.0
			var in_drift := 0
			var worst_lat := 0.0
			steer_state = 0.0
			var hist: Array[float] = []
			while dist < track.length and ticks < 60 * 200:
				ticks += 1
				var pos := car.global_position
				var s: float = track.get_progress(pos, last_s)
				var v: float = maxf(car.forward_speed, 0.0)
				var look: float = clampf(v * 0.5, 10.0, 40.0)
				var ahead: float = s + look
				var tp: Vector3 = track.get_point_at(ahead)
				var tt: Vector3 = track.get_tangent_at(ahead)
				var tgt: Vector3 = tp + Vector3(-tt.z, 0, tt.x) * track.get_line_offset(ahead)
				var b: Basis = car.global_transform.basis
				var fwd := Vector3(-b.z.x, 0, -b.z.z).normalized()
				var rgt := Vector3(b.x.x, 0, b.x.z).normalized()
				var d := tgt - pos
				d.y = 0
				var ang: float = atan2(d.dot(rgt), d.dot(fwd))  # + = target to the right
				# human reaction delay ~0.12 s
				hist.append(ang)
				if hist.size() > 7:
					hist.pop_front()
				var a_del: float = hist[0]
				var want := 0.0
				var thr_deg: float = 2.0 if v < 20.0 else 1.5
				if a_del > deg_to_rad(thr_deg):
					want = 1.0
				elif a_del < -deg_to_rad(thr_deg):
					want = -1.0
				# keyboard players tap: pulse width depends on angle error
				if absf(a_del) < deg_to_rad(6.0):
					want *= 1.0 if (ticks % 4) < 2 else 0.0
				_kb(car, want)
				var want_v: float = minf(track.get_line_speed(s), track.get_line_speed(s + clampf(0.6 * v, 0, 40))) * 0.95
				var err := want_v - v
				car.input.throttle = 1.0 if err > -1.0 else 0.0
				car.input.brake = clampf(-err * 0.2, 0.0, 1.0) if err < -1.0 else 0.0
				await frames(1)
				var step: float = track.get_progress(car.global_position, s) - last_s
				if step < -track.length * 0.5:
					step += track.length
				elif step > track.length * 0.5:
					step -= track.length
				dist += step
				last_s = track.get_progress(car.global_position, s)
				if car.global_position.distance_to(prev) > 5.0:
					teleports += 1
				prev = car.global_position
				if car.speed_kmh < 5.0 and ticks > 120:
					stuck_t += 1.0 / 60.0
				else:
					if stuck_t > 1.0:
						stuck_events += 1
					stuck_t = 0.0
				slip_hi = maxf(slip_hi, absf(car.drift_angle_deg))
				if absf(car.drift_angle_deg) > 60.0:
					spin_events += 1
				if car.is_drifting:
					in_drift += 1
				worst_lat = maxf(worst_lat, absf(track.get_lateral_offset(car.global_position, last_s)))
				if ticks % 30 == 0 and OS.get_cmdline_user_args().has("--verbose"):
					_p("KB %s t=%.1f s=%.0f v=%.0f want=%.0f slip=%.0f lat=%.1f steer=%.2f hits=%d drift=%s" % [tn, float(ticks) / 60.0, last_s, car.speed_kmh, track.get_line_speed(last_s) * 3.6, car.drift_angle_deg, track.get_lateral_offset(car.global_position, last_s), steer_state, cnt[0], str(car.is_drifting)])
			_p("KBLAP %s | finished=%s time=%.1fs hits=%d stuck(>1s)=%d teleports=%d slipMax=%.0f spinTicks=%d driftTicks=%d worstLat=%.1f" % [tn, str(dist >= track.length), float(ticks) / 60.0, cnt[0], stuck_events, teleports, slip_hi, spin_events, in_drift, worst_lat])
			car.queue_free()
			track.queue_free()
			await frames(3)
