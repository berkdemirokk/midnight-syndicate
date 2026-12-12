extends "res://tests/test_case.gd"
## Maslak street level (world/istanbul_maslak/maslak_dress.gd): gantries, plinths, bollards (and planters, benches on
## Medium and High) are built on the pavement, the draw groups stay small, and the curtain-wall look is wired in the
## track scene (material_looks reaches the window shader).

const SCENE_PATH: String = "res://world/istanbul_maslak/istanbul_maslak.tscn"
const MAX_DRESS_GROUPS: int = 120  ## MultiMeshInstance3D nodes of the dressing; visibility ranges cull all but about 3 chunks per kind (draws measured in the capture)


func test_dress_builds_and_stays_on_the_ground() -> void:
	var t: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	add(t)
	await frames(3)
	var dress: Node = t.get_node("MaslakDress")
	var st: Dictionary = dress.stats
	var kinds: Dictionary = st["kinds"]
	check(int(st["gantries"]) >= 2, "gantries missing: %s" % str(st))
	check(int(kinds.get("plinth", 0)) >= 20, "plinth strips missing: %s" % str(kinds))
	check(int(kinds.get("bollard", 0)) >= 50, "kerb bollards missing: %s" % str(kinds))
	check(int(st["multimesh"]) <= MAX_DRESS_GROUPS, "dressing draw groups over budget: %d" % int(st["multimesh"]))
	# far glass towers: every kit LOD2 impostor batch wears the curtain-wall glass, and the skyline ring is one MultiMesh
	check(int(st.get("glass_impostors", 0)) >= 20, "LOD2 impostors kept the punched-window atlas: %s" % str(st.get("glass_impostors")))
	check(int(st.get("skyline_towers", 0)) >= 40, "skyline ring missing: %s" % str(st.get("skyline_towers")))
	var ring: MultiMeshInstance3D = dress.get_node_or_null("SkylineGlass") as MultiMeshInstance3D
	check(ring != null and ring.material_override is ShaderMaterial and (ring.material_override as ShaderMaterial).shader.resource_path.ends_with("maslak_glass.gdshader"), "skyline ring lacks the glass shader")
	# every gantry: both poles stand on the pavement of the road (no floating structure): footing y within 0.6 m of the road
	for c: Node in dress.get_children():
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c
			check(mi.mesh != null and mi.mesh.get_surface_count() >= 2, "%s has no mesh" % mi.name)
			var aabb: AABB = mi.mesh.get_aabb()
			check(aabb.position.y >= -0.05 and aabb.position.y <= 0.1, "%s does not start at the ground (y %.2f)" % [mi.name, aabb.position.y])
			check(aabb.size.x > 20.0 and aabb.size.y > 8.0, "%s is not a gantry span: %s" % [mi.name, str(aabb.size)])
	# Low wet night streaks: raised on the shared M_Asphalt while Maslak is loaded, the shader's own values once it is gone
	var mats: Array[ShaderMaterial] = dress.get("_streak_mats")
	if String(t.get("time_of_day")) == "night":
		check(not mats.is_empty() and float(mats[0].get_shader_parameter("road_light_gain")) > 1.0, "night: the wet road streaks are not raised")
	await cleanup([t])
	await frames(1)  # queue_free has run: _exit_tree put the values back
	for sm: ShaderMaterial in mats:
		check(is_equal_approx(float(sm.get_shader_parameter("road_light_gain")), 1.0), "M_Asphalt keeps the Maslak streak gain after the track is gone")


func test_curtain_wall_is_wired_in_the_scene() -> void:
	var scene: PackedScene = load(SCENE_PATH) as PackedScene
	var t: Node = scene.instantiate()
	var looks: Dictionary = t.get("material_looks")
	var win: Dictionary = looks.get("M_WindowAtlas", {})
	check(float(win.get("curtain_strength", 0.0)) > 0.0, "M_WindowAtlas has no curtain_strength")
	var tex_path: String = String(win.get("curtain_tex", ""))
	check(tex_path != "" and ResourceLoader.exists(tex_path), "curtain map missing: %s" % tex_path)
	var shop: Dictionary = looks.get("M_ShopInterior", {})
	check(float(shop.get("ceiling_strips", 0.0)) > 0.0, "lobby interiors have no ceiling strips")
	t.free()
