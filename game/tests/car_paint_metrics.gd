class_name CarPaintMetrics
## Paint-surface measurement for the car quality round (docs/superpowers/plans/2026-12-07-car-and-road-quality.md).
## Disagreement: at every welded position of an M_Paint surface, the vertex copies on one smooth panel (normals within
## PANEL_DEG of each other) should share one normal. A copy that points elsewhere draws a dark patch or a broken
## reflection line in the clear coat (docs/design/TENKO_R_REFLECTIONS.md, root cause 1). Creases sharper than
## PANEL_DEG are separate panels and are not counted.

const PANEL_DEG: float = 30.0
const WELD_M: float = 0.0001  ## positions closer than 0.1 mm are one welded vertex
const GATE_P99_DEG: float = 12.0
## Noise gate, calibrated on Cycles zebra renders 2026-12-07: kestrel_apex (7.9) shows flowing stripes, noctra_sable
## (18.5) broken, jagged ones (evidence/car_surface/zebra_before/).
const GATE_NOISE_P99_DEG: float = 9.0
## Cars that must pass the gate. A batch moves here from CARS_NEXT once it is rebuilt (plan Task 4), so the suite
## stays green while the round is under way. 2026-12-07: the six cars whose shipped LOD0 already passes both gates
## (baseline.json) are held here as a regression guard; none of them was rebuilt for it.
const CARS_FIXED: PackedStringArray = [
	"bosfor_galata", "bosfor_kartal", "bosfor_lale", "bosfor_pera", "kestrel_apex", "noctra_azure",
	"kestrel_revenant",  # 2026-12-07: rebuilt from the V12 Goblin shell (noise 18.2 -> 8.1, disagreement 12.4 -> 0.6)
	"kestrel_strike",  # 2026-12-07: Firestorm redesign, crisp panel folds, welded paint (noise 26.0 -> 5.0)
	"kestrel_gtr", "bosfor_serce", "noctra_regent",  # 2026-12-07: paint_unify_deg + paint_passes + welded merge (noise 21 -> 5-7)
	"noctra_vela",  # 2026-12-07 batch-3 agent, paint_smooth_passes recipe
	"noctra_sable",  # 2026-12-07: starter/menu hero, same recipe (noise 18.5 -> 7.4, disagreement 0)
	"bosfor_moda", "arden_shaker", "arden_bruiser", "arden_havoc", "arden_ramjet", "noctra_meridian",  # 2026-12-07 batch 3, same recipe (noise 12-14 -> 5.2-8.1, disagreement 0)
	"bosfor_sahil", "kestrel_vanta", "bosfor_yildirim", "bosfor_vali", "kestrel_lynx", "kestrel_marten",  # 2026-12-08 batch 4, same recipe (noise 14-19 -> 4.0-8.3, disagreement 0)
	"bosfor_kivilcim", "atmaca_modified",  # 2026-12-08 batch 5 (noise 20 -> 5.9 / 6.8, disagreement 0)
	"noctra_volta", "noctra_sovereign", "noctra_titan",  # 2026-12-10 repaint_lod0.py on the shipped LOD0 (sources absent), Blender noise 21.5/19.9/20.0 -> 8.2/6.3/7.4
]
## The vitrine batch being rebuilt now (baseline in evidence/car_surface/baseline.json: only kestrel_apex passes).
const CARS_NEXT: PackedStringArray = [
]


## The LOD0 GLB the car's scene instances (ids like atmaca_modified live in another car's folder).
static func lod0_path(id: String) -> String:
	var text: String = FileAccess.get_file_as_string(CarCatalog.scene_path(id))
	var end: int = text.find("_lod0.glb\"")
	if end < 0:
		return "res://assets/vehicles/%s/%s_lod0.glb" % [id, id]
	var start: int = text.rfind("path=\"", end) + 6
	return text.substr(start, end + 9 - start)


## p99 of the per-copy disagreement (degrees) over every M_Paint surface of the car's LOD0, or -1 if none is found.
static func lod0_paint_p99(id: String) -> float:
	return _lod0_p99(id, false)


## p99 of the paint normal noise (degrees): how far each normal is from the mean of its neighbours on the same panel.
## Constant curvature gives ~0 (the neighbours are symmetric round it); dents, waves and facets raise it.
static func lod0_paint_noise_p99(id: String) -> float:
	return _lod0_p99(id, true)


static func _lod0_p99(id: String, noise_metric: bool) -> float:
	var packed: PackedScene = load(lod0_path(id)) as PackedScene
	if packed == null:
		return -1.0
	var root: Node = packed.instantiate()
	var devs: PackedFloat32Array = PackedFloat32Array()
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for s: int in mesh.get_surface_count():
			var mat: Material = mesh.surface_get_material(s)
			if mat == null or not mat.resource_name.begins_with("M_Paint"):
				continue
			var arr: Array = mesh.surface_get_arrays(s)
			devs.append_array(noise(arr) if noise_metric else disagreement(arr))
	root.free()
	if devs.is_empty():
		return -1.0
	devs.sort()
	return devs[mini(devs.size() - 1, int(devs.size() * 0.99))]


## Per-vertex disagreement (degrees) for one surface's arrays: angle to the mean normal of its panel at its position.
static func disagreement(arrays: Array) -> PackedFloat32Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var groups: Dictionary = {}
	for i: int in verts.size():
		var key: Vector3i = Vector3i((verts[i] / WELD_M).round())
		if not groups.has(key):
			groups[key] = PackedInt32Array()
		var g: PackedInt32Array = groups[key]
		g.append(i)
		groups[key] = g
	var cos_panel: float = cos(deg_to_rad(PANEL_DEG))
	var out: PackedFloat32Array = PackedFloat32Array()
	for key: Vector3i in groups:
		var idx: PackedInt32Array = groups[key]
		# greedy panels: a copy joins the first panel whose seed normal is within PANEL_DEG
		var seeds: Array[Vector3] = []
		var members: Array[PackedInt32Array] = []
		for i: int in idx:
			var n: Vector3 = norms[i]
			var placed: bool = false
			for p: int in seeds.size():
				if n.dot(seeds[p]) >= cos_panel:
					members[p].append(i)
					placed = true
					break
			if not placed:
				seeds.append(n)
				members.append(PackedInt32Array([i]))
		for m: PackedInt32Array in members:
			var mean: Vector3 = Vector3.ZERO
			for i: int in m:
				mean += norms[i]
			mean = mean.normalized()
			for i: int in m:
				out.append(rad_to_deg(norms[i].angle_to(mean)) if m.size() > 1 else 0.0)
	return out


## Per-vertex normal noise (degrees) for one surface: angle between a vertex normal and the mean normal of its
## triangle neighbours that lie on the same panel (within PANEL_DEG). Vertices with no such neighbour give 0.
static func noise(arrays: Array) -> PackedFloat32Array:
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var n_v: int = norms.size()
	var acc: PackedVector3Array = PackedVector3Array()
	acc.resize(n_v)
	acc.fill(Vector3.ZERO)
	var cos_panel: float = cos(deg_to_rad(PANEL_DEG))
	var tri: int = 0
	while tri + 2 < index.size():
		for k: int in 3:
			var a: int = index[tri + k]
			for m: int in [1, 2]:
				var b: int = index[tri + (k + m) % 3]
				if norms[a].dot(norms[b]) >= cos_panel:
					acc[a] += norms[b]
		tri += 3
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n_v)
	for i: int in n_v:
		out[i] = rad_to_deg(norms[i].angle_to(acc[i].normalized())) if acc[i].length_squared() > 0.0 else 0.0
	return out
