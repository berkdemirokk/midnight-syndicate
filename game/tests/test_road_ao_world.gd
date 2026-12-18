extends "res://tests/test_case.gd"
## World-space road AO maps (BLOCKERS B35, assets_src/pipeline/bake_road_ao_world.py). For every track that ships a
## <road>_ao_world.json: the rect is sane, the PNG matches it, the map is sampled the way the shader samples it
## (MaterialLibrary.road_ao_world_rect) and the track centreline lands on open road (not the black background, which a
## flipped or shifted mapping would hit), and the road is smooth along the centreline (no per-triangle checkerboard).

const WORLD_DIR: String = "res://assets/world/"


func _tracks() -> Array[String]:
	var out: Array[String] = []
	for d: String in DirAccess.get_directories_at(WORLD_DIR):
		if FileAccess.file_exists(WORLD_DIR + d + "/" + d + "_road_ao_world.json"):
			out.append(d)
	return out


func _sample(img: Image, rect: Vector4, x: float, z: float) -> float:
	var u: float = (x - rect.x) * rect.z
	var v: float = (z - rect.y) * rect.w
	if u < 0.0 or u >= 1.0 or v < 0.0 or v >= 1.0:
		return -1.0
	return img.get_pixel(int(u * img.get_width()), int(v * img.get_height())).r


func test_world_maps_exist_for_the_b35_tracks() -> void:
	var t: Array[String] = _tracks()
	metric("tracks_with_world_ao", t.size())
	for need: String in ["istanbul_taksim", "istanbul_nisantasi", "istanbul_dolapdere", "barcelona_eixample", "barcelona_garraf", "barcelona_sitges"]:
		check(t.has(need), "%s has a world-space AO map" % need)


func test_centreline_lands_on_open_road() -> void:
	for track: String in _tracks():
		var base: String = WORLD_DIR + track + "/" + track + "_road_ao_world"
		var rect: Vector4 = MaterialLibrary.road_ao_world_rect(base)
		check(rect.z > 0.0 and rect.w > 0.0, "%s: rect parses" % track)
		if rect.z <= 0.0:
			continue
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(base + ".png"))
		check(img != null and img.get_width() == int(meta["width"]) and img.get_height() == int(meta["height"]), "%s: PNG size matches the JSON" % track)
		if img == null:
			continue
		var centre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORLD_DIR + track + "/" + track + "_centerline.json"))
		# Only M_Asphalt is baked (and samples the map): cobble and paving stretches (Galata, the Bogaz tram section) stay
		# background (0). Covered = the sample lands on baked asphalt; a flipped or shifted mapping covers almost nothing.
		var open: int = 0
		var covered: int = 0
		var n: int = 0
		var jumps: int = 0
		var prev: float = -1.0
		for s: Variant in centre["samples"]:
			var p: Array = (s as Dictionary)["pos"]
			var a: float = _sample(img, rect, float(p[0]), float(p[2]))
			n += 1
			if a > 0.02:
				covered += 1
				open += 1 if a > 0.6 else 0
				if prev > 0.02 and absf(a - prev) > 0.35:
					jumps += 1
			prev = a
		var cover: float = float(covered) / float(maxi(n, 1))
		var share: float = float(open) / float(maxi(covered, 1))
		metric(track + "_centre_covered_share", snappedf(cover, 0.001))
		metric(track + "_centre_open_share", snappedf(share, 0.001))
		metric(track + "_centre_jumps", jumps)
		check(cover >= 0.6, "%s: %.1f %% of the centreline lands on baked asphalt (want 60 %%)" % [track, cover * 100.0])
		if not track in ["istanbul_bogaz", "istanbul_galata"]:  # all asphalt: a hole is a stretch of black road (Dolapdere s 692-728, 2026-12-15)
			check(covered == n, "%s: %d centreline samples fall into a hole of the AO map" % [track, n - covered])
		check(share >= 0.9, "%s: %.1f %% of the covered centreline reads open road (want 90 %%)" % [track, share * 100.0])
		check(float(jumps) / float(maxi(covered, 1)) < 0.03, "%s: AO jumps along the centreline %d of %d (a checkerboard jumps often)" % [track, jumps, covered])


func test_rotated_road_root_falls_back() -> void:
	var t: Array[String] = _tracks()
	if t.is_empty():
		return
	var base: String = WORLD_DIR + t[0] + "/" + t[0] + "_road_ao_world"
	var root := Node3D.new()
	root.position = Vector3(10.0, 0.0, -5.0)
	var moved: Vector4 = MaterialLibrary.road_ao_world_rect(base, root)
	var plain: Vector4 = MaterialLibrary.road_ao_world_rect(base)
	check(is_equal_approx(moved.x, plain.x + 10.0) and is_equal_approx(moved.y, plain.y - 5.0), "a moved road root moves the rect")
	root.rotate_y(0.5)
	check(MaterialLibrary.road_ao_world_rect(base, root).z == 0.0, "a rotated road root is refused (legacy atlas instead)")
	root.free()
