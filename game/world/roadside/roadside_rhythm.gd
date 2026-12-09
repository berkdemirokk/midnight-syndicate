class_name RoadsideRhythm
extends RefCounted
## Near speed references (cloud speed-feel lane, 2026-12-09): a steady run of low kerb bollards on both sides of every
## CityBuilder track, and red-white flex delineators on the outside of the bends. Public design knowledge says speed is
## read from near objects passing at a steady rhythm in the lower periphery; the kerbs carried lamps every ~60 m and
## nothing nearer, so 200 km/h read like 120.
## Only kit props already in the repo (game/assets/world/kits/props/). No colliders: the TrackGuard wall stands at the
## kerb, in front of them, so no car reaches them. Placement goes through the builder's own sidewalk checks (corridor
## margin, building line, box colliders, layout furniture, the street dressing), so a bollard never stands in a shop,
## a lamp or the race corridor. Drawn as one MultiMesh per mesh surface per CELL_M of lap, distance culled, no shadows.

const DIR: String = "res://assets/world/kits/props/"
const KINDS: Dictionary = {
	"bollard": {"file": "prop_street_bollard_stone.glb", "half": 0.18, "step_m": 6.0},
	"delineator": {"file": "prop_street_bollard_flex.glb", "half": 0.15, "step_m": 4.0},
}
const CELL_M: float = 48.0  ## lap length per MultiMesh group: about 2-3 groups per side are in range at once
## View range in metres per preset id. Bollards are small: past 80 m they are a few pixels. Delineators announce a bend.
const END_M: Dictionary = {
	"bollard": {"low": 55.0, "medium": 80.0, "high": 100.0},
	"delineator": {"low": 70.0, "medium": 110.0, "high": 130.0},
}
const KERB_GAP_M: float = 0.35  ## free gap between the corridor edge (kerb + CityBuilder.CORRIDOR_MARGIN_M) and the prop's near side
const MIN_BEHIND_M: float = 0.8  ## at least this much pavement left between the prop and the building line
const CORNER_RADIUS_M: float = 140.0  ## bends tighter than this get delineators on their outside
const CORNER_PROBE: int = 6  ## centreline samples either side for the bend radius (chord of about 2 x 6 x 4 m)
const MIN_RUN: int = 3  ## a delineator run shorter than this many posts is dropped (a lone post reads as clutter)

## Placement result of the last plan(): kind -> instance count, plus distance stats to the racing line.
var counts: Dictionary = {}
var records: Array[Dictionary] = []  ## {kind, s, side, xf (builder space), line_m}


## Builds the references under builder._geo (call after the parked cars, before the lights). Returns the planner.
static func build(builder: CityBuilder, preset_id: String, inst: Array) -> RoadsideRhythm:
	var r := RoadsideRhythm.new()
	if "--no-roadside" in OS.get_cmdline_user_args():  # A/B cost runs
		return r
	r.plan(builder, inst)
	r.emit(builder, preset_id)
	return r


## Chooses every spot. builder is a CityBuilder with its corridor loaded (the _c_* arrays and the fit helpers).
## inst: the layout instances (its furniture and lamps are kept clear of, as the street dressing does).
func plan(b: CityBuilder, inst: Array = []) -> void:
	counts = {"bollard": 0, "delineator": 0}
	records.clear()
	var n: int = b._c_pos.size()
	if n < CORNER_PROBE * 2 + 1:
		return
	var own_obs: bool = b._dress_obs.is_empty()  # the street dressing (City 01) has filled it already; other tracks have not
	if own_obs:
		b._dress_obs = b._dress_obstacles(inst)
	var spacing: float = b._c_spacing
	var lap: float = spacing * n
	# 1. Outside of every bend tighter than CORNER_RADIUS_M: side per sample (0 = none).
	var outside: PackedInt32Array = PackedInt32Array()
	outside.resize(n)
	for i: int in n:
		outside[i] = _outside_side(b, i)
	# Drop runs shorter than MIN_RUN posts on each side.
	var post_step: int = maxi(1, roundi(float(KINDS["delineator"]["step_m"]) / spacing))
	for side: int in [-1, 1]:
		var i0: int = 0
		while i0 < n:
			if outside[i0] != side:
				i0 += 1
				continue
			var i1: int = i0
			while i1 < n and outside[i1] == side:
				i1 += 1
			if (i1 - i0) < post_step * MIN_RUN:
				for k: int in range(i0, i1):
					outside[k] = 0
			i0 = i1
	# 2. Delineators every step on the outside of the bends, bollards every step elsewhere.
	for kind: String in ["delineator", "bollard"]:
		var step_m: float = float(KINDS[kind]["step_m"])
		var half: float = float(KINDS[kind]["half"])
		for side: int in [-1, 1]:
			var s: float = step_m * (0.25 if side > 0 else 0.75)  # the two sides are staggered
			while s < lap:
				var i: int = posmod(roundi(s / spacing), n)
				var on_bend: bool = outside[i] == side
				if (kind == "delineator") == on_bend:
					var rec: Dictionary = _fit(b, i, float(side), half)
					if not rec.is_empty():
						rec["kind"] = kind
						rec["s"] = s
						rec["side"] = side
						records.append(rec)
						counts[kind] = int(counts[kind]) + 1
				s += step_m
	if own_obs:
		b._dress_obs.clear()


## Racing-line distance of every placed prop (m): {min, median, max, share_2_6} where share_2_6 is the share within 2-6 m.
func line_distance_stats(track: Track) -> Dictionary:
	var d: PackedFloat32Array = PackedFloat32Array()
	for rec: Dictionary in records:
		var p: Vector3 = (rec["xf"] as Transform3D).origin
		var s: float = track.get_progress(p)
		var lat: float = track.get_lateral_offset(p, s)
		d.append(absf(lat - track.get_line_offset(s)))
	if d.is_empty():
		return {"min": 0.0, "median": 0.0, "max": 0.0, "share_2_6": 0.0}
	var sorted: Array = Array(d)
	sorted.sort()
	var within: int = 0
	for v: float in sorted:
		if v >= 2.0 and v <= 6.0:
			within += 1
	return {"min": sorted[0], "median": sorted[sorted.size() / 2], "max": sorted[-1], "share_2_6": float(within) / float(sorted.size())}


## -1 / +1: the side on the outside of a bend tighter than CORNER_RADIUS_M at sample i, 0 on a straight or gentle bend.
## The chord midpoint of the samples either side lies on the inside of the bend.
static func _outside_side(b: CityBuilder, i: int) -> int:
	var c_pos: PackedVector2Array = b._c_pos
	var c_right: PackedVector2Array = b._c_right
	var n: int = c_pos.size()
	var a: Vector2 = c_pos[posmod(i - CORNER_PROBE, n)]
	var c: Vector2 = c_pos[posmod(i + CORNER_PROBE, n)]
	var p: Vector2 = c_pos[i]
	var mid: Vector2 = (a + c) * 0.5
	var sag: float = p.distance_to(mid)
	var chord: float = a.distance_to(c)
	if sag < 0.01:
		return 0
	var radius: float = chord * chord / (8.0 * sag)
	if radius > CORNER_RADIUS_M:
		return 0
	return -1 if (mid - p).dot(c_right[i]) > 0.0 else 1


## The spot at sample i on side sgn, or {} when it does not fit (corridor, building line, box, furniture, dressing).
static func _fit(b: CityBuilder, i: int, sgn: float, half: float) -> Dictionary:
	var build: float = b._c_land[i] if sgn > 0.0 else b._c_water[i]
	var lat: float = b._c_half[i] + KERB_GAP_M + half
	if build - (lat + half) < MIN_BEHIND_M:
		return {}
	var r: Vector2 = b._c_right[i]
	var u: Vector2 = r * sgn
	var t: Vector2 = Vector2(r.y, -r.x)
	var c: Vector2 = b._c_pos[i] + u * lat
	var pts: Array[Vector2] = b._footprint_points(c, t, -u, half, half)
	for p: Vector2 in pts:
		if b._corridor_margin(p, i) > -KERB_GAP_M * 0.5:
			return {}
	if b._hits_solid(pts, c, 0.15):
		return {}
	if b._dress_clash(pts, c, t, -u, half, half):
		return {}
	var yaw: float = atan2(-u.x, -u.y)  # front (local +Z) to the road
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, b._c_y[i] + CityBuilder.SIDEWALK_LIFT_M, c.y))
	return {"xf": xf}


## One MultiMesh per mesh surface per kind per CELL_M of lap, under builder._geo/Roadside.
func emit(b: CityBuilder, preset_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Roadside"
	b._geo.add_child(root)
	var groups: Dictionary = {}  # "kind|cell" -> Array[Transform3D]
	for rec: Dictionary in records:
		var key: String = "%s|%d" % [rec["kind"], floori(float(rec["s"]) / CELL_M)]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(rec["xf"])
	var pid: String = preset_id if preset_id in ["low", "medium", "high"] else "medium"
	var draws: int = 0
	for key: String in groups.keys():
		var kind: String = key.get_slice("|", 0)
		var proto: Dictionary = b._prototype(DIR + String(KINDS[kind]["file"]), "")
		var end_m: float = float((END_M[kind] as Dictionary)[pid])
		for m: Dictionary in proto["meshes"]:
			var mmi: MultiMeshInstance3D = b._multimesh_node(m, groups[key], "rs_%s_%s_%s" % [kind, key.get_slice("|", 1), String(m["name"])], 0.0, end_m)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mmi)
			draws += (m["mesh"] as Mesh).get_surface_count()
	root.set_meta("multimesh_surfaces", draws)
	return root
