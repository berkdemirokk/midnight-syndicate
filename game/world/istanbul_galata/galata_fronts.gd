class_name GalataFronts
extends PhotoFronts
## PhotoFronts that also remembers, per placed house, which picture and which house of it the street face shows
## (info "atlas", "house") and its height ("h"), so GalataDecor can put window surrounds, balconies and awnings exactly
## over the painted ones. Nothing else changes: the base class does all the placing.

var _last_slots: Array[Dictionary] = []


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
		info["h"] = float(group["h"]) * float(slot["sx"])
		info["flat"] = float(group["roof"]) <= 0.0


func _atlas_name(mat: int) -> String:
	var tex: Texture2D = _facades[mat].get_shader_parameter("albedo_tex") as Texture2D
	return tex.resource_path.get_file().get_basename() if tex != null else ""
