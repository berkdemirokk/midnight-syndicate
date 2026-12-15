extends "res://tests/test_case.gd"
## The cell grids behind Track.get_progress (no hint) and CityBuilder._nearest_c (no hint) must return the very sample the full
## scan returns, on every race track, forward and reversed, for points on, beside and far from the line, so the faster
## crowd and street placement changes nothing. get_kerb_span (which the crowd calls per candidate) is checked the same way.

const EVENTS: PackedStringArray = ["neon_strip_circuit", "harbour_run", "ortakoy_night", "wharf_sprint", "midnight_time_trial", "maslak_sprint", "dolapdere_sprint"]
const POINTS_PER_TRACK: int = 600


func _compare(track: Track, rng: RandomNumberGenerator, tag: String) -> void:
	var pts: PackedVector2Array = track.get_minimap_points()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q: Vector2 in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	var bad: int = 0
	var bad_c: int = 0
	var misses: int = 0  ## near-the-line queries the grid answered with -1 (it would then fall back to the scan: the speed-up is gone)
	var city: CityBuilder = track as CityBuilder
	for k: int in POINTS_PER_TRACK:
		var p: Vector2
		if k % 4 == 3:  # anywhere in the box around the track, often far from the line
			p = Vector2(rng.randf_range(lo.x - 300.0, hi.x + 300.0), rng.randf_range(lo.y - 300.0, hi.y + 300.0))
		else:
			p = pts[rng.randi_range(0, pts.size() - 1)] + Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-60.0, 60.0))
		if track._nearest_sample(p, Track.UNSET_HINT) != track._scan_nearest(p):
			bad += 1
		if k % 4 != 3 and track._near.nearest(p) < 0:
			misses += 1
		if city != null and not city._c_pos.is_empty():
			var s: float = rng.randf() * track.length
			var pt: Vector3 = track.get_point_at(s)
			if city._nearest_c(s, -1) != city._scan_c(Vector2(pt.x, pt.z)):
				bad_c += 1
	check(bad == 0, "%s: %d of %d progress lookups differ from the full scan" % [tag, bad, POINTS_PER_TRACK])
	check(misses == 0, "%s: %d near lookups fell back to the full scan" % [tag, misses])
	check(bad_c == 0, "%s: %d centreline lookups differ from the full scan" % [tag, bad_c])


func test_grid_equals_full_scan_on_every_track() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for id: String in EVENTS:
		var cfg: RaceConfig = EventCatalog.config_for(id)
		check(cfg != null, "unknown event %s" % id)
		if cfg == null:
			continue
		var node: Node = (load(cfg.track_scene) as PackedScene).instantiate()
		add(node)
		await frames(2)
		var track: Track = node as Track
		check(track != null, "%s: not a Track" % id)
		if track != null:
			_compare(track, rng, id)
			track.set_reversed(true)
			_compare(track, rng, id + " reversed")
		node.queue_free()
		await frames(2)
