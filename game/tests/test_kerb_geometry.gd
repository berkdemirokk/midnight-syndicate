extends "res://tests/test_case.gd"
## Kerb / road-edge geometry sweep over every track's shipped road GLB (the imported meshes the game really draws), plus the
## kerb polylines of its centreline file. Flags, per track, with the route distance s of each hit:
##   fold      a flat road, cobble or paving triangle that faces down or sideways, or a kerb vertex that sits off its parallel offset
##   cross     kerb edge segments that run backwards or cross a neighbour (offset curve self-intersection on a tight inner bend)
##   uvstretch UV area / world area of a road, cobble, kerb or paving triangle outside UV_RATIO_MIN..UV_RATIO_MAX (UVs are metres)
## Owner report "kerb kinks and cobbles swirl next to the car" (Bogaz, race time 64 s and 84 s): this sweep finds none, because
## the cause was not geometry. It was the rain-on-lens refraction drop (shaders/rain_on_lens.gdshader). test_rain_lens_drop_is_smooth
## below guards that part. The detectors are proven on synthetic bad input first, so a pass is not a blind pass.

const TRACKS: Dictionary = {
	"bogaz": ["res://assets/world/istanbul_bogaz/istanbul_bogaz_road.glb", "res://assets/world/istanbul_bogaz/istanbul_bogaz_centerline.json"],
	"galata": ["res://assets/world/istanbul_galata/istanbul_galata_road.glb", "res://assets/world/istanbul_galata/istanbul_galata_centerline.json"],
	"maslak": ["res://assets/world/istanbul_maslak/istanbul_maslak_road.glb", "res://assets/world/istanbul_maslak/istanbul_maslak_centerline.json"],
	"city01": ["res://assets/world/city_01/city_01_road.glb", "res://assets/world/city_01/city_01_centerline.json"],
}
const FLAT_MATS: PackedStringArray = ["M_Asphalt", "M_Cobble", "M_Paving"]
const UV_MATS: PackedStringArray = ["M_Asphalt", "M_Cobble", "M_Paving", "M_Curb"]
const MIN_UP_Y: float = 0.3  ## a flat surface triangle must face at least this far up
const UV_RATIO_MIN: float = 0.5
const UV_RATIO_MAX: float = 2.0
const KERB_LAT_MIN_M: float = -0.02  ## kerb vertices lie 0, 0.05 or 0.30 m outside the half width
const KERB_LAT_MAX_M: float = 0.32
const MIN_FORWARD_FRAC: float = 0.25  ## a kerb edge segment advances at least this fraction of the sample spacing
const CROSS_WINDOW: int = 10  ## segments either side tested for crossings
const CLUSTER_M: float = 6.0  ## hits closer than this along s are one location


## True when 2D segments ab and cd properly cross.
static func segs_cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var d1: float = (b - a).cross(c - a)
	var d2: float = (b - a).cross(d - a)
	var d3: float = (d - c).cross(a - c)
	var d4: float = (d - c).cross(b - c)
	return d1 * d2 < 0.0 and d3 * d4 < 0.0


## Route distances at which a closed polyline (kerb points with tangents) runs backwards or crosses itself.
static func polyline_hits(pts: PackedVector2Array, tans: PackedVector2Array, spacing: float, closed: bool = true) -> PackedFloat32Array:
	var hits := PackedFloat32Array()
	var n: int = pts.size()
	for i: int in (n if closed else n - 3 - CROSS_WINDOW):
		var j: int = (i + 1) % n
		var seg: Vector2 = pts[j] - pts[i]
		if seg.dot(tans[i]) < MIN_FORWARD_FRAC * spacing:
			hits.append(float(i) * spacing)
			continue
		for k: int in range(2, CROSS_WINDOW + 1):
			var a: int = (i + k) % n
			var b: int = (i + k + 1) % n
			if segs_cross(pts[i], pts[j], pts[a], pts[b]):
				hits.append(float(i) * spacing)
				break
	return hits


## Merge hits closer than CLUSTER_M into "s" labels for the report.
static func cluster(hits: Array) -> Array:
	hits.sort()
	var out: Array = []
	var last: float = -1e9
	for h: Variant in hits:
		if float(h) - last > CLUSTER_M:
			out.append(snappedf(float(h), 0.1))
		last = float(h)
	return out


func test_detectors_catch_a_kinked_kerb() -> void:
	# a straight kerb line with one swapped pair of points: folds back and crosses its neighbour
	var pts := PackedVector2Array()
	var tans := PackedVector2Array()
	for i: int in 40:
		pts.append(Vector2(float(i) * 2.0, 0.0))
		tans.append(Vector2.RIGHT)
	check(polyline_hits(pts, tans, 2.0, false).is_empty(), "a straight kerb line was flagged")
	var swap: Vector2 = pts[20]
	pts[20] = pts[21]
	pts[21] = swap
	var hits: PackedFloat32Array = polyline_hits(pts, tans, 2.0, false)
	check(not hits.is_empty(), "a folded kerb line was not flagged")
	check(segs_cross(Vector2(0, 0), Vector2(2, 2), Vector2(0, 2), Vector2(2, 0)), "crossing segments not detected")
	check(not segs_cross(Vector2(0, 0), Vector2(2, 0), Vector2(0, 1), Vector2(2, 1)), "parallel segments flagged as crossing")


func test_all_tracks_kerb_geometry_clean() -> void:
	for key: String in TRACKS.keys():
		var paths: Array = TRACKS[key]
		var res: Dictionary = _sweep(String(paths[0]), String(paths[1]))
		if res.is_empty():
			failures.append("%s: road GLB or centreline missing" % key)
			continue
		var all: Dictionary = {}
		for kind: String in ["fold", "cross", "uvstretch"]:
			var lst: Array = cluster(res[kind])
			all[kind] = lst
			metric("%s_%s_locations" % [key, kind], lst.size())
			if not lst.is_empty():
				failures.append("%s %s at s = %s m" % [key, kind, lst])
		metric("%s_triangles_checked" % key, res["tris"])
		check(int(res["tris"]) > 10000, "%s: only %d triangles checked" % [key, int(res["tris"])])


func _sweep(glb_path: String, centre_path: String) -> Dictionary:
	if not ResourceLoader.exists(glb_path) or not FileAccess.file_exists(centre_path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(centre_path))
	if not data is Dictionary:
		return {}
	var smp: Array = (data as Dictionary)["samples"]
	var edges: Array = (data as Dictionary)["edges"]
	var n: int = smp.size()
	var spacing: float = float((data as Dictionary)["sample_spacing_m"])
	var hits: Dictionary = {"fold": [], "cross": [], "uvstretch": []}
	# kerb polylines: left and right kerb edge, from the centreline file
	for side: String in ["left_kerb", "right_kerb"]:
		var pts := PackedVector2Array()
		var tans := PackedVector2Array()
		for i: int in n:
			var e: Array = (edges[i] as Dictionary)[side]
			pts.append(Vector2(float(e[0]), float(e[2])))
			var t: Array = (smp[i] as Dictionary)["tangent"]
			tans.append(Vector2(float(t[0]), float(t[2])))
		for h: float in polyline_hits(pts, tans, spacing):
			(hits["cross"] as Array).append(h)
	# the shipped road meshes
	var root: Node3D = (load(glb_path) as PackedScene).instantiate() as Node3D
	add(root)
	var tris: int = 0
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		var nm: String = String(mi.name)
		if not (nm.begins_with("road_") or nm.begins_with("sidewalk_")):
			continue
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		var xf: Transform3D = mi.global_transform
		for si: int in mesh.get_surface_count():
			var mat: Material = mesh.surface_get_material(si)
			var mname: String = mat.resource_name if mat != null else ""
			if not UV_MATS.has(mname):
				continue
			var arr: Array = mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var flat: bool = FLAT_MATS.has(mname)
			for k: int in range(0, ix.size() - 2, 3):
				var a: int = ix[k]
				var b: int = ix[k + 1]
				var c: int = ix[k + 2]
				var pa: Vector3 = xf * vs[a]
				var pb: Vector3 = xf * vs[b]
				var pc: Vector3 = xf * vs[c]
				var nrm: Vector3 = (pc - pa).cross(pb - pa)  # Godot front faces wind clockwise
				var area2: float = nrm.length()
				if area2 < 1e-7:
					continue
				tris += 1
				var s: float = 1.0 - (uvs[a].y + uvs[b].y + uvs[c].y) / 3.0
				if flat and nrm.y / area2 < MIN_UP_Y:
					(hits["fold"] as Array).append(fposmod(s, float(n) * spacing))
				var uv_area2: float = absf((uvs[b] - uvs[a]).cross(uvs[c] - uvs[a]))
				var ratio: float = uv_area2 / area2
				if ratio < UV_RATIO_MIN or ratio > UV_RATIO_MAX:
					(hits["uvstretch"] as Array).append(fposmod(s, float(n) * spacing))
				if mname == "M_Curb":
					for vi: int in [a, b, c]:
						var sv: float = 1.0 - uvs[vi].y
						var e: Dictionary = smp[posmod(roundi(sv / spacing), n)]
						var p: Array = e["pos"]
						var r: Array = e["right"]
						var pv: Vector3 = xf * vs[vi]
						var lat: float = absf((pv.x - float(p[0])) * float(r[0]) + (pv.z - float(p[2])) * float(r[2])) - float(e["width"]) * 0.5
						if lat < KERB_LAT_MIN_M or lat > KERB_LAT_MAX_M:
							(hits["fold"] as Array).append(fposmod(sv, float(n) * spacing))
	root.free()
	hits["tris"] = tris
	return hits


## The lens drop must displace the frame smoothly: a refraction that points away from the drop centre with unit length has a
## singularity at the centre (a starburst of stretched pixels that reads as a kinked kerb and swirled cobbles next to the car).
func test_rain_lens_drop_is_smooth() -> void:
	var src: String = FileAccess.get_file_as_string("res://shaders/rain_on_lens.gdshader")
	check(not src.contains("normalize(dd)"), "rain_on_lens.gdshader pushes pixels along normalize(dd): singular at the drop centre")
	check(src.contains("lens_gain"), "rain_on_lens.gdshader lost its continuous lens_gain refraction")
