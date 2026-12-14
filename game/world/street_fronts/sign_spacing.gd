extends RefCounted
## Shop names along a street: the layouts hang the same board or blade sign every few houses (three PINAR KUAFÖR in a row
## in Taksim, five MARTI KAFE blades in one Galata view). thin() takes every sign out that has its twin within GAP_M, on
## either side of the street; the first one met stays. Only the draw changes, nothing is added.

const GAP_M: float = 80.0  ## at 42 the same blade still showed three times down one Galata street


## The places that keep their sign: walks the list in order and drops a place nearer than gap_m to one already kept.
static func kept(spots: Array[Vector3], gap_m: float = GAP_M) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in spots:
		if out.all(func(q: Vector3) -> bool: return Vector2(p.x - q.x, p.z - q.z).length() >= gap_m):
			out.append(p)
	return out


## One sign is several MultiMeshes (board, letters, back letters, LOD copies) of one name and chunk, and slot i is the same
## sign in all of them: a slot is dropped from the whole family. (By place, the back letters, over a metre off the board's
## origin, stayed and floated without their board.)
static func thin(track: Track) -> int:
	var families: Dictionary = {}  # sign name -> {chunk -> its MultiMeshes}
	var pattern := RegEx.create_from_string("(sign_(?:box|blade)_[a-z_]+?(?:_\\d+m)?)_(\\d+)_")
	for n: Node in track.find_children("*sign_*", "MultiMeshInstance3D", true, false):
		var hit: RegExMatch = pattern.search(String(n.name))
		if hit != null:
			((families.get_or_add(hit.get_string(1), {}) as Dictionary).get_or_add(hit.get_string(2), []) as Array).append(n)
	var dropped: int = 0
	for sign_name: String in families:
		var signs: Array = []  # [place, chunk, slot]
		for chunk: String in families[sign_name]:
			var lead: MultiMeshInstance3D = families[sign_name][chunk][0]
			for i: int in _shown(lead):
				signs.append([lead.global_transform * lead.multimesh.get_instance_transform(i).origin, chunk, i])
		signs.sort_custom(func(a: Array, b: Array) -> bool: return track.get_progress(a[0]) < track.get_progress(b[0]))
		var spots: Array[Vector3] = []
		spots.assign(signs.map(func(e: Array) -> Vector3: return e[0]))
		var stay: Array[Vector3] = kept(spots)
		var drop: Dictionary = {}  # chunk -> slots
		for e: Array in signs:
			if not stay.has(e[0]):
				(drop.get_or_add(e[1], []) as Array).append(e[2])
				dropped += 1
		for chunk: String in drop:
			for mmi: MultiMeshInstance3D in families[sign_name][chunk]:
				_drop(mmi, drop[chunk])
	return dropped


static func _shown(mmi: MultiMeshInstance3D) -> int:
	return mmi.multimesh.instance_count if mmi.multimesh.visible_instance_count < 0 else mmi.multimesh.visible_instance_count


static func _drop(mmi: MultiMeshInstance3D, slots: Array) -> void:
	var mm: MultiMesh = mmi.multimesh
	var shown: int = _shown(mmi)
	if slots.size() >= shown:
		mmi.visible = false
		return
	for move: Vector2i in PhotoFronts._compaction_moves(shown, slots):
		mm.set_instance_transform(move.x, mm.get_instance_transform(move.y))
		if mm.use_colors:
			mm.set_instance_color(move.x, mm.get_instance_color(move.y))
		if mm.use_custom_data:
			mm.set_instance_custom_data(move.x, mm.get_instance_custom_data(move.y))
	mm.visible_instance_count = shown - slots.size()
