extends "res://devtools/capture_scenario.gd"
## Race load per track (devtools, windowed GPU run): from the race scene entering the tree to a ready race (build done, warm-up
## gone), the longest and second longest frame and the builder's own steps. Add --spread-load after -- to run the spread build
## the game uses (loading card, track built over many frames); without it the build is plain, in one frame.
## --events=<a,b,...> (default: the seven race tracks), --rounds=<n> (default 1, the first round has cold caches).

const SCENE: String = "res://race/race_scene.tscn"
const EVENTS: String = "neon_strip_circuit,harbour_run,ortakoy_night,wharf_sprint,midnight_time_trial,maslak_sprint,dolapdere_sprint"


func run() -> void:
	var events: PackedStringArray = _arg("--events=", EVENTS).split(",", false)
	var rounds: int = int(_arg("--rounds=", "1"))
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
				if now - last > 300000:  # where the long frames sit: at which load step and builder progress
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
			if city != null:
				print("load_spread: steps %s" % [city.build_steps])
			for st: Dictionary in RaceScene.load_steps:
				print("load_spread: step %s %.1f ms" % [st["step"], float(st["ms"])])
			scene.queue_free()
			await cap.wait_frames(20)


func _arg(prefix: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback
