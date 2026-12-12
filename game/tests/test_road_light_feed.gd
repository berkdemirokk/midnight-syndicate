extends "res://tests/test_case.gd"
## Low wet night road streaks (world/road/road_light_feed.gd + wet_asphalt road_light_*): the feed picks the nearest
## light sources whose mirror image lands in the view and writes them on the road material. Headless: no camera,
## no tree, write() is called directly.

const ASPHALT_SHADER: String = "res://shaders/wet_asphalt.gdshader"


func _road() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "M_Asphalt"
	m.shader = load(ASPHALT_SHADER) as Shader
	return m


func _lamp(p: Vector3) -> Dictionary:
	return {"source": "lamp_head", "position": [p.x, p.y, p.z], "color": "#FFB873"}


## Eye 2 m above the road at the origin, looking down -Z (identity basis), 75 degree vertical fov, 16:9.
func _write(feed: RoadLightFeed) -> void:
	var tan_v: float = tan(deg_to_rad(37.5))
	feed.write(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 0.0)), tan_v * 16.0 / 9.0, tan_v, 0.0)


func test_layout_lights_parsed_and_merged() -> void:
	var feed := RoadLightFeed.new()
	feed.add_layout_lights([_lamp(Vector3(3.0, 4.5, -40.0)), _lamp(Vector3(3.0, 4.5, -41.5)),
			{"source": "neon_fill", "position": [-4.0, 3.7, -20.0], "color": "#FF2BD6"},
			{"source": "traffic_light_red", "position": [0.0, 5.0, -30.0], "color": "#FF0000"}])
	check(feed.source_count() == 2, "double lamp heads merge, neon kept, traffic light ignored (got %d)" % feed.source_count())
	feed.free()


func test_picks_only_sources_mirrored_in_view() -> void:
	var feed := RoadLightFeed.new()
	var road: ShaderMaterial = _road()
	var mats: Array[ShaderMaterial] = [road]
	feed.setup(null, null, [], mats)
	feed.add_layout_lights([_lamp(Vector3(3.0, 4.5, -40.0)),  # ahead: mirrored 12 m out, in view
			_lamp(Vector3(0.0, 4.5, 10.0)),  # behind the eye
			_lamp(Vector3(6.0, 4.5, -3.0))])  # beside the eye: mirrored under the camera, below the frame
	_write(feed)
	check(int(road.get_shader_parameter("road_light_count")) == 1, "only the lamp ahead is written (got %d)" % feed.picked)
	var pos: PackedVector4Array = road.get_shader_parameter("road_light_pos")
	check(pos.size() == RoadLightFeed.MAX_LIGHTS, "the uniform array is always MAX_LIGHTS long")
	check(pos.size() > 0 and is_equal_approx(pos[0].z, -40.0) and is_equal_approx(pos[0].w, 0.3), "slot 0 is the lamp ahead with its head radius")
	feed.free()


func test_cap_and_reach_order() -> void:
	var feed := RoadLightFeed.new()
	var road: ShaderMaterial = _road()
	var mats: Array[ShaderMaterial] = [road]
	feed.setup(null, null, [], mats)
	feed.add_source(Vector3(-5.0, 1.9, -30.0), 1.0, Color(1.0, 0.6, 0.3), 6.0, 1.0)  # shop window 30 m out
	var raw: Array = []
	for i: int in 14:
		raw.append(_lamp(Vector3(-12.0 + 3.0 * float(i % 9), 4.5, -60.0 - 10.0 * floorf(float(i) / 9.0))))
	feed.add_layout_lights(raw)
	_write(feed)
	check(feed.picked == RoadLightFeed.MAX_LIGHTS, "never more than MAX_LIGHTS sources (got %d)" % feed.picked)
	var pos: PackedVector4Array = road.get_shader_parameter("road_light_pos")
	check(is_equal_approx(pos[0].y, 4.5), "a lamp 60 m out beats a shop 30 m out: lamps reach three times as far")
	feed.free()


func test_shader_streaks_only_on_low_wet_night() -> void:
	var src: String = FileAccess.get_file_as_string(ASPHALT_SHADER)
	check(src.contains("uniform int road_light_count = 0;"), "streaks are off unless the feed writes a count")
	var tail: String = src.substr(src.find("} else if (sheen_strength"))
	check(tail.contains("if (low_wet && road_light_count > 0)"), "the streak loop lives on the no-mirror path, Low wet night only")
	check(tail.contains("i < min(road_light_count, 12)"), "the loop is bounded by the uniform array size")
	var planar: String = src.substr(src.find("if (planar_enabled > 0.5)"), src.find("} else if (sheen_strength") - src.find("if (planar_enabled > 0.5)"))
	check(not planar.contains("road_light"), "High's planar mirror path is untouched")


func test_race_scene_attaches_feed_with_the_pano() -> void:
	var src: String = FileAccess.get_file_as_string("res://race/race_scene.gd")
	var fn: String = src.substr(src.find("func _apply_low_road_pano"), 1400)
	check(fn.contains("RoadLightFeed.new()") and fn.contains("feed.setup(track, _world, cars, _road_mats)"), "RaceScene adds the feed with the Low night road")
	check(fn.contains("feed.queue_free()"), "and removes it when the preset or hour drops the Low wet road")


func test_lamp_with_culled_post_does_not_streak() -> void:
	# a Low lamp chunk ends 75 m from its centre: past that its head is not drawn, so its mirror must not show either
	var feed := RoadLightFeed.new()
	var road: ShaderMaterial = _road()
	var mats: Array[ShaderMaterial] = [road]
	feed.setup(null, null, [], mats)
	feed.add_layout_lights([_lamp(Vector3(3.0, 4.5, -40.0))])
	var root := Node3D.new()
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "prop_promenade_lamp_00_glass"
	mmi.multimesh = MultiMesh.new()
	mmi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mmi.multimesh.mesh = BoxMesh.new()
	mmi.multimesh.instance_count = 1
	mmi.multimesh.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(3.0, 0.15, -40.0)))
	mmi.set_meta(RoadLightFeed.ORIGINS_META, PackedVector3Array([Vector3(3.0, 0.15, -40.0)]))  # as CityBuilder stores it
	mmi.visibility_range_end = 20.0  # the chunk centre (the lamp) is 40 m away: culled
	root.add_child(mmi)
	add(root)  # global transforms need the tree
	feed.bind_lamp_meshes(root)
	_write(feed)
	check(feed.picked == 0, "a lamp whose prop chunk is past its view range is not written (got %d)" % feed.picked)
	mmi.visibility_range_end = 75.0
	feed.bind_lamp_meshes(root)
	_write(feed)
	check(feed.picked == 1, "in range, the same lamp streaks (got %d)" % feed.picked)
	root.free()
	feed.free()


func test_shader_streak_breaks_up_and_squeezes_near_sources() -> void:
	var src: String = FileAccess.get_file_as_string(ASPHALT_SHADER)
	var tail: String = src.substr(src.find("if (low_wet && road_light_count > 0)"))
	check(tail.contains("float cut = ") and tail.contains("smoothstep(0.42, 0.56, nb)"), "a thresholded noise cuts the streak into dashes")
	check(tail.contains("float nf = clamp(dist / 12.0, 0.0, 1.0);"), "a source a few metres off is squeezed into a short streak, not a disc")
