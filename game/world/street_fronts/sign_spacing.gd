extends RefCounted
## Shop names along a street: the layouts hang the same board or blade sign every few houses (three PINAR KUAFÖR in a row
## in Taksim, five MARTI KAFE blades in one Galata view). thin() takes every sign out that has its twin within GAP_M, on
## either side of the street; the first one met stays. Only the draw changes, nothing is added.

const GAP_M: float = 42.0
const SAME_SPOT_M: float = 0.3  ## LOD copies of one sign: they stay or go together


## The places that keep their sign: walks the list in order and drops a place nearer than gap_m to one already kept.
static func kept(spots: Array[Vector3], gap_m: float = GAP_M) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector3 in spots:
		if out.all(func(q: Vector3) -> bool: return Vector2(p.x - q.x, p.z - q.z).length() >= gap_m):
			out.append(p)
	return out


static func thin(track: Track) -> int:
	var by_name: Dictionary = {}  # sign name -> its MultiMeshes (one per 120 m chunk, mesh and LOD)
	var of_name := RegEx.create_from_string("sign_(box|blade)_[a-z_]+")
	for n: Node in track.find_children("*sign_*", "MultiMeshInstance3D", true, false):
		var hit: RegExMatch = of_name.search(String(n.name))
		if hit != null:
			(by_name.get_or_add(hit.get_string().trim_suffix("_").trim_suffix("_m"), []) as Array).append(n)
	var dropped: int = 0
	for sign_name: String in by_name:
		var spots: Array[Vector3] = []
		for mmi: MultiMeshInstance3D in by_name[sign_name]:
			for i: int in _shown(mmi):
				var p: Vector3 = _at(mmi, i)
				if spots.all(func(q: Vector3) -> bool: return p.distance_to(q) > SAME_SPOT_M):
					spots.append(p)
		spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return track.get_progress(a) < track.get_progress(b))
		var stay: Array[Vector3] = kept(spots)
		dropped += spots.size() - stay.size()
		for mmi: MultiMeshInstance3D in by_name[sign_name]:
			_keep_only(mmi, stay)
	return dropped


static func _shown(mmi: MultiMeshInstance3D) -> int:
	return mmi.multimesh.instance_count if mmi.multimesh.visible_instance_count < 0 else mmi.multimesh.visible_instance_count


static func _at(mmi: MultiMeshInstance3D, i: int) -> Vector3:
	return mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin


static func _keep_only(mmi: MultiMeshInstance3D, stay: Array[Vector3]) -> void:
	var mm: MultiMesh = mmi.multimesh
	var shown: int = _shown(mmi)
	var drop: Array = range(shown).filter(func(i: int) -> bool:
		var p: Vector3 = _at(mmi, i)
		return stay.all(func(q: Vector3) -> bool: return p.distance_to(q) > SAME_SPOT_M))
	if drop.is_empty():
		return
	if drop.size() == shown:
		mmi.visible = false
		return
	for move: Vector2i in PhotoFronts._compaction_moves(shown, drop):
		mm.set_instance_transform(move.x, mm.get_instance_transform(move.y))
		if mm.use_colors:
			mm.set_instance_color(move.x, mm.get_instance_color(move.y))
		if mm.use_custom_data:
			mm.set_instance_custom_data(move.x, mm.get_instance_custom_data(move.y))
	mm.visible_instance_count = shown - drop.size()
