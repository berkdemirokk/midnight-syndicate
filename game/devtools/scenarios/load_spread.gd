extends "res://devtools/capture_scenario.gd"
## Race load per track (devtools, windowed GPU run): from the race scene entering the tree to a ready race (build done, warm-up
## gone), the longest and second longest frame and the builder's own steps. Add --spread-load after -- to run the spread build
## the game uses (loading card, track built over many frames); without it the build is plain, in one frame.
## --events=<a,b,...> (default: the seven race tracks), --rounds=<n> (default 1, the first round has cold caches).
## --shots=<track>:<tod>,... (tod_tracks keys, e.g. taksim:night,maslak:day): instead of the timing, the tod_tracks shot (same race config,
## chase view 10 s of race clock after GO) of a scene built the way the game builds it: tod_tracks itself does not wait for a spread build.
## Shots are named <track>_<tod>. The race itself runs a little differently after any change of the load's frame schedule (rivals and
## the player diverge by metres by 10 s), so a before/after comparison of the world needs --grid: the shot is taken on the grid, the
## frame after the card is gone (cars standing, the same view), named <track>_<tod>_grid. --settle=<n> (default 8): frames to wait
## on the grid before that shot; a long settle lets the camera and the pipeline compiles rest, so two builds compare.

const SCENE: String = "res://race/race_scene.tscn"
const EVENTS: String = "neon_strip_circuit,harbour_run,ortakoy_night,wharf_sprint,midnight_time_trial,maslak_sprint,dolapdere_sprint"


func run() -> void:
	var events: PackedStringArray = _arg("--events=", EVENTS).split(",", false)
	var rounds: int = int(_arg("--rounds=", "1"))
	var shots: PackedStringArray = _arg("--shots=", "").split(",", false)
	if not shots.is_empty():
		for key: String in shots:
			await _shot(key.get_slice(":", 0), key.get_slice(":", 1))
		return
	MSTheme.set_phone(true)
	cap.set_size(2556, 1179)
	await cap.wait_frames(30)
	for r: int in rounds:
		for id: String in events:
			var cfg: RaceConfig = EventCatalog.config_for(id)
			if cfg == null:
				cap.fail("load_spread: unknown event %s" % id)
				return
			cfg.autopilot = true
			cfg.use_garage_paint = false
			cfg.tutorial = true
			var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
			scene.config = cfg
			var t0: int = Time.get_ticks_usec()
			tree.root.add_child(scene)
			var frames: PackedInt64Array = PackedInt64Array()
			var last: int = t0
			var ready_us: int = -1
			var build_longest: int = 0  ## longest frame that started before the track was built: the build window
			var built_before: bool = false
			var warm_longest: int = 0  ## longest frame while the RaceWarmup node is in the tree (the pipeline compiles of its fly-through)
			var warm_first: int = 0  ## the first of those frames
			var warm_frames: int = 0
			while Time.get_ticks_usec() - t0 < 180000000:
				await tree.process_frame
				var now: int = Time.get_ticks_usec()
				frames.append(now - last)
				if not built_before:
					build_longest = maxi(build_longest, now - last)
				if scene.get_node_or_null("RaceWarmup") != null:
					warm_frames += 1
					warm_longest = maxi(warm_longest, now - last)
					if warm_frames == 1:
						warm_first = now - last
				var cb0: CityBuilder = scene.track as CityBuilder if scene.track != null else null
				built_before = cb0 != null and cb0.is_built
				if now - last > 200000:  # where the long frames sit: at which load step and builder progress
					var cb: CityBuilder = scene.track as CityBuilder if scene.track != null else null
					print("load_spread: long frame %.0f ms at +%.0f ms, steps done %d (%s), builder %s progress %.2f, warmup %s" % [
						(now - last) / 1000.0, (now - t0) / 1000.0, RaceScene.load_steps.size(),
						str(RaceScene.load_steps[RaceScene.load_steps.size() - 1]["step"]) if not RaceScene.load_steps.is_empty() else "-",
						"-" if cb == null else ("built" if cb.is_built else "building"), cb.build_progress if cb != null else 0.0,
						str(scene.get_node_or_null("RaceWarmup") != null)])
				last = now
				if not scene._building and scene.race != null and scene.camera != null and scene.get_node_or_null("RaceWarmup") == null:
					ready_us = now - t0
					break
			if ready_us < 0:
				cap.fail("load_spread: %s never became ready" % id)
				return
			var sorted: PackedInt64Array = frames.duplicate()
			sorted.sort()
			var city: CityBuilder = scene.track as CityBuilder
			print("load_spread: round %d %s spread=%s ready_ms=%.0f frames=%d longest_ms=%.1f second_ms=%.1f build_window_longest_ms=%.1f build_wall_ms=%.0f longest_slice_ms=%.1f warmup_frames=%d warmup_first_ms=%.1f warmup_longest_ms=%.1f" % [
				r + 1, id, str(scene._spread), ready_us / 1000.0, frames.size(),
				sorted[sorted.size() - 1] / 1000.0, sorted[sorted.size() - 2] / 1000.0, build_longest / 1000.0,
				city.load_time_ms if city != null else -1.0, float(city.longest_slice_us) / 1000.0 if city != null else -1.0,
				warm_frames, warm_first / 1000.0, warm_longest / 1000.0])
			print("load_spread: helpers at ready: wait_ms=%d pending=%d built=%s warmup=%s" % [scene.helper_wait_ms, scene.helpers_pending_at_ready,
				str(city != null and city.is_built), str(RaceWarmup.last_stats)])
			if city != null:
				print("load_spread: helpers %s" % [city.helper_log])
				print("load_spread: steps %s" % [city.build_steps])
				var crowd: Node = city.get_node_or_null("Crowd")  # Taksim: the helper that used to take 2.6-2.8 s in one piece
				if crowd != null:
					print("load_spread: Taksim crowd at ready: %d people in %d chunks, helper_holds %d" % [crowd.people, crowd.chunks, city.helper_holds])
			var fronts_node: Node = scene.get_node_or_null("World/StreetFronts")
			if fronts_node != null and fronts_node.get("phase_ms") != null:
				print("load_spread: fronts phases %s" % [fronts_node.get("phase_ms")])
			for st: Dictionary in RaceScene.load_steps:
				print("load_spread: step %s %.1f ms" % [st["step"], float(st["ms"])])
			# Take evidence after the final measurement so readback cannot skew a later round.
			if r == rounds - 1 and id == events[events.size() - 1]:
				await cap.shot("ready_" + id)
			scene.queue_free()
			await cap.wait_frames(20)


const SHOT_TRACKS: Dictionary = {
	"city": "res://world/city_01/city_01.tscn", "maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn", "galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn", "dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn", "nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}


## The tod_tracks shot of one track and hour, from a scene that was built over frames.
func _shot(track_key: String, tod_id: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = String(SHOT_TRACKS[track_key])
	cfg.car_scene = "res://vehicles/noctra_sable/noctra_sable.tscn"
	cfg.car_spec_path = "res://vehicles/specs/noctra_sable.tres"
	cfg.time_of_day = tod_id
	cfg.rival_mix = true
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and (scene._building or scene.race == null or scene.get_node_or_null("RaceWarmup") != null):
		await tree.process_frame
	var grid: bool = OS.get_cmdline_user_args().has("--grid")
	if grid:
		await cap.wait_frames(int(_arg("--settle=", "8")))
	while not grid and Time.get_ticks_msec() - t0 < 180000 and scene.race.race_time < 10.0:  # the race clock, as tod_tracks --sim-clock
		await tree.process_frame
	await cap.wait_frames(2)
	print("load_spread: shot %s_%s race_time=%.2f spread=%s" % [track_key, tod_id, scene.race.race_time, str(scene._spread)])
	var where: PackedStringArray = PackedStringArray()
	for c: Node3D in scene.cars:  # the race state of the shot: the frames only equal the base when the race itself does
		where.append("(%.2f,%.2f,%.2f)" % [c.global_position.x, c.global_position.y, c.global_position.z])
	print("load_spread: cars %s" % [" ".join(where)])
	await cap.shot("%s_%s%s" % [track_key, tod_id, "_grid" if grid else ""])
	scene.queue_free()
	await cap.wait_frames(5)


func _arg(prefix: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback
