extends "res://tests/test_case.gd"
## Far scenery: draw and primitive budget of the slice, day has no lights, the ferry loops, and the night sky stays static
## and carries the moon uniforms.

const MAX_DRAWS: int = 16
## Cap 27000 (2026-12-08 lane E: night 26516, day 24252 with the mosque kit's dome ribs, 5 bays and minaret railings and
## the Blender bridge tower kit (2 x 2210 tris); whole Bogaz frame night High 189k / Low 102k prims, desktop). Was 23000
## (the in-house v2 far mosque at scale 2.8 measured night 22072; was 22000). Earlier: night 15068 prims in 10 draws (ferry 2 surfaces), day 11640 in 6 draws.
## cost() now counts one draw per ferry surface, so the draw count is not comparable with the old box ferry.
const MAX_PRIMS: int = 27000


func test_budget_night_and_day() -> void:
	var fs := FarScenery.new()
	add(fs)
	await frames(2)
	fs.setup(null, "night")
	await frames(2)
	var night: Dictionary = fs.cost()
	metric("far_scenery_night_draws", night["draws"])
	metric("far_scenery_night_prims", night["prims"])
	check(int(night["draws"]) <= MAX_DRAWS, "night draws %d > %d" % [night["draws"], MAX_DRAWS])
	check(int(night["prims"]) <= MAX_PRIMS, "night prims %d > %d" % [night["prims"], MAX_PRIMS])
	check(int(night["draws"]) > 0, "night scenery builds nothing")
	fs.setup(null, "day")
	await frames(2)
	var day: Dictionary = fs.cost()
	metric("far_scenery_day_draws", day["draws"])
	metric("far_scenery_day_prims", day["prims"])
	check(int(day["draws"]) <= MAX_DRAWS, "day draws %d > %d" % [day["draws"], MAX_DRAWS])
	check(int(day["prims"]) < int(night["prims"]), "day should cost less than night (no lights)")
	var lights: int = 0
	for n: Node in fs.find_children("*", "MultiMeshInstance3D", true, false):
		lights += 1
	check(lights == 0, "day must have no glow point nodes, got %d" % lights)
	await cleanup([fs])


func test_ferry_loops_on_its_line() -> void:
	var fs := FarScenery.new()
	add(fs)
	await frames(2)
	fs.setup(null, "night")
	await frames(2)
	var ferry: Node3D = fs.get_node("Ferry") as Node3D
	check(ferry != null, "ferry node missing")
	var zs: Array[float] = []
	for i: int in 40:
		fs._process(60.0)  # 40 minutes of ferry time in 40 steps, several out-and-back runs
		zs.append(ferry.position.z)
		check(absf(ferry.position.x - FarScenery.FERRY_X) < 0.01, "ferry left its line")
		check(ferry.position.z >= -FarScenery.FERRY_RUN * 0.5 - 0.01 and ferry.position.z <= FarScenery.FERRY_RUN * 0.5 + 0.01,
				"ferry left its run: z %f" % ferry.position.z)
	var moved: float = 0.0
	for i: int in range(1, zs.size()):
		moved = maxf(moved, absf(zs[i] - zs[i - 1]))
	check(moved > 0.0, "ferry does not move")
	await cleanup([fs])


func test_bridge_towers_and_hill_contract() -> void:
	check(FarScenery.HIDES_ASSET == "skyline", "HIDES_ASSET must name the flat skyline card")
	check(FarScenery.hill_height(500.0, 0.0) == 0.0, "sea before the far shore must be flat zero")
	check(FarScenery.hill_height(1100.0, 0.0) > 20.0, "far shore should rise")
	check(FarScenery.cable_height(0.0) < FarScenery.cable_height(FarScenery.TOWER_X), "main cable must sag at midspan")
	check(absf(FarScenery.cable_height(FarScenery.TOWER_X) - (FarScenery.DECK_Y + FarScenery.TOWER_H)) < 0.01, "cable must meet tower top")


func test_far_shore_is_photo_behind_bridge() -> void:
	check(ResourceLoader.exists(FarScenery.PHOTO_DAY), "far shore day picture missing")
	check(ResourceLoader.exists(FarScenery.PHOTO_NIGHT), "far shore night picture missing")
	check(FarScenery.PHOTO_X > FarScenery.CENTRE.x + FarScenery.END_X, "photo band must sit behind the bridge's far end")
	check(FarScenery.PHOTO_SPAN / float(FarScenery.PHOTO_TILES) * 0.5 == FarScenery.PHOTO_H, "picture tile must be 2:1")
	var fs := FarScenery.new()
	add(fs)
	await frames(2)
	fs.setup(null, "night")
	await frames(2)
	var band: MeshInstance3D = fs.get_node("FarShorePhoto") as MeshInstance3D
	check(band != null, "far shore photo band missing")
	var mat: StandardMaterial3D = band.material_override as StandardMaterial3D
	check(mat.albedo_texture != null and mat.albedo_texture.resource_path == FarScenery.PHOTO_NIGHT, "night must show the night picture")
	check(mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED, "far shore photo must be unshaded")
	fs.setup(null, "day")
	await frames(2)
	band = fs.get_node("FarShorePhoto") as MeshInstance3D
	mat = band.material_override as StandardMaterial3D
	check(mat.albedo_texture.resource_path == FarScenery.PHOTO_DAY, "day must show the day picture")
	await cleanup([fs])


func test_night_sky_is_static_with_moon() -> void:
	var src: String = FileAccess.get_file_as_string("res://world/materials/night_sky.gdshader")
	check(not ("TIME" in src), "night sky must not use TIME (radiance map is drawn once)")
	for u: String in ["moon_dir", "moon_size", "moon_energy", "cloud_cover", "cloud_strength", "zenith_colour", "glow_colour"]:
		check(u in src, "night sky uniform missing: " + u)


func test_tower_is_an_h_frame_with_lights_at_night() -> void:
	check(ResourceLoader.exists(FarScenery.TOWER_KIT), "bridge tower kit missing: the bridge would have no towers")
	check(absf(FarScenery.BRIDGE_YAW) > 0.3, "bridge square to the strait: the coast road sees its towers edge-on, as slabs")
	var fs := FarScenery.new()
	add(fs)
	await frames(2)
	fs.setup(null, "night")
	await frames(2)
	check(fs.get_node_or_null("BridgeTowerLights") != null, "night tower beacons and floodlight halos missing")
	check(fs.get_node_or_null("BridgeHangerLights") != null, "night hanger light strings missing")
	fs.setup(null, "day")
	await frames(2)
	check(fs.get_node_or_null("BridgeTowerLights") == null, "day must have no tower lights")
	# two legs with daylight between them: at mid height no tower vertex sits on the tower axis, both sides of it have some
	var towers: MeshInstance3D = fs.get_node_or_null("BridgeTowers") as MeshInstance3D
	check(towers != null and towers.mesh != null, "bridge towers missing")
	if towers != null and towers.mesh != null:
		var sides: Array[int] = [0, 0, 0]
		for v: Vector3 in (towers.mesh.surface_get_arrays(0) as Array)[Mesh.ARRAY_VERTEX]:
			if v.x < 0.0 and v.y > 90.0 and v.y < 120.0:
				sides[1 + signi(roundi(v.z / 6.0))] += 1
		check(sides[0] > 0 and sides[2] > 0 and sides[1] == 0, "tower is not an H-frame with an open gap: %s" % str(sides))
	await cleanup([fs])
