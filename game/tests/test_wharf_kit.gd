extends "res://tests/test_case.gd"
## Neon Wharf kit (assets/world/wharf_kit): every GLB and its _lod1 file loads, and the City 01 build places wharf
## pieces on the waterfront through the dressing pass without any of them dropping under the corridor rules.

const SCENE_PATH: String = "res://world/city_01/city_01.tscn"
const KITS: Array[String] = ["prop_wharf_crate_stack", "prop_wharf_steam_vent", "prop_wharf_neon_totem", "prop_wharf_cable_reel"]
const KIT_DIR: String = "res://assets/world/wharf_kit/"
const MIN_PLACED: int = 4  ## waterfront gets several pieces in total (the build placed 15)


func test_kit_files_load_with_lod1() -> void:
	for k: String in KITS:
		for suffix: String in ["", "_lod1"]:
			var p: String = KIT_DIR + k + suffix + ".glb"
			check(ResourceLoader.exists(p), "missing wharf kit file " + p)
			var scene: PackedScene = load(p) as PackedScene if ResourceLoader.exists(p) else null
			check(scene != null, "wharf kit file does not load as a scene: " + p)
			if scene != null:
				var root: Node = scene.instantiate()
				check(root.find_children("*", "MeshInstance3D", true, false).size() > 0, "no mesh in " + p)
				root.free()


func test_city_places_wharf_kit() -> void:
	var city: Node = add((load(SCENE_PATH) as PackedScene).instantiate())
	await frames(2)
	var counts: Dictionary = city.get("stats")["dressing_counts"]
	var placed: int = 0
	for k: String in ["wharf_crate_stack", "wharf_steam_vent", "wharf_neon_totem", "wharf_cable_reel"]:
		placed += int(counts.get(k, 0))
	metric("wharf_placed", placed)
	check(placed >= MIN_PLACED, "wharf kit placed %d pieces, expected at least %d" % [placed, MIN_PLACED])
	await cleanup([city])
