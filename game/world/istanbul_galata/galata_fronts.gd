class_name GalataFronts
extends PhotoFronts
## PhotoFronts that also remembers, per placed house, which picture and which house of it the street face shows
## (info "atlas", "house") and its height ("h"), so GalataDecor can put window surrounds, balconies and awnings exactly
## over the painted ones. Nothing else changes: the base class does all the placing.

## Bays and balconies of the Galata photo rows (build_galata_rows.py): PhotoFronts reads only the shared
## facade_relief.json, so the Galata pictures' entries are added here when their PBR set is used.
const RELIEF: String = "res://world/istanbul_galata/galata_relief.json"

var _last_slots: Array[Dictionary] = []
var _sun: DirectionalLight3D


func setup(track: Track, time_of_day_id: String) -> void:
	# TimeOfDay sets the sun's shadows when building the track. Increasing quality
	# mid-race does not rebuild a Low sun, so it can still bleach the wall.
	_sun = track.find_child("Sun", true, false) as DirectionalLight3D
	await super.setup(track, time_of_day_id)


func _slots(group: Dictionary, width: float, seed_value: int) -> Array[Dictionary]:
	_last_slots = super(group, width, seed_value)
	return _last_slots


func _replace_with(group: Dictionary, track: Track, root: Node3D, d: Dictionary, parent: Node3D) -> void:
	var n0: int = _shop_info.size()
	_last_slots = []
	super(group, track, root, d, parent)
	if _shop_info.size() - n0 != _last_slots.size():  # the frontage kept its kit building: nothing was placed
		return
	for i: int in _last_slots.size():
		var slot: Dictionary = _last_slots[i]
		var info: Dictionary = _shop_info[n0 + i]
		info["house"] = int(slot["house"])
		info["atlas"] = _atlas_name(int(slot["mat"]))
		info["h"] = float(info["top_m"])  # picture height on the body (group h * sy); h * sx put a wide house's trim up in the sky
		info["flat"] = float(group["roof"]) <= 0.0
		# Kule Meydani has its own projecting shop canopies and window boxes. Use the
		# same measured bay positions as Storefront, never the generic window grid.
		if d.get("district") == "kule" and _relief.has(int(slot["mat"])):
			var relief: Dictionary = _relief[int(slot["mat"])]
			info["kule_bay"] = relief["houses"][int(slot["house"])][0]
			info["clock_end"] = is_equal_approx(float(d["s_offset_m"]), 1185.97) and i == _last_slots.size() - 1


func _atlas_name(mat: int) -> String:
	var tex: Texture2D = _facades[mat].get_shader_parameter("albedo_tex") as Texture2D
	return tex.resource_path.get_file().get_basename() if tex != null else ""


func _use_pbr_set(facade: ShaderMaterial, atlas_name: String, pbr_path: String) -> void:
	super(facade, atlas_name, pbr_path)
	if _relief.has(_facades.size()):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RELIEF))
	if parsed is Dictionary and (parsed as Dictionary).has(atlas_name):
		_relief[_facades.size()] = parsed[atlas_name]  # the facade is appended right after this call, as in the base class


## Low has no sun shadows. At the market bend a grazing sun reflection
## washes out the brickwork. Keep street-facing glass and the roofs unchanged.
func _apply_time() -> void:
	super._apply_time()
	_update_end_walls()


func _enter_tree() -> void:
	Settings.changed.connect(_on_settings_changed)
	if not _facades.is_empty():  # re-entering after a preset change while detached
		_update_end_walls()


func _exit_tree() -> void:
	Settings.changed.disconnect(_on_settings_changed)


func _on_settings_changed(section: String) -> void:
	if section == Settings.SECTION_GRAPHICS and _tod == "day":
		_update_end_walls()


func _update_end_walls() -> void:
	var shadowless := is_instance_valid(_sun) and not _sun.shadow_enabled
	var matte := _tod == "day" and (Settings.get_preset_id() == "low" or shadowless)
	for facade: ShaderMaterial in _facades:
		facade.set_shader_parameter("matte_end_walls", matte)
