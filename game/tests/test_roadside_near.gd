extends "res://tests/test_case.gd"
## RoadsideNear (speed-feel lane 2026-12-10): painted kerb blocks, painted edge-barrier panels and road studs, the nearest
## speed references. Per track: kerbs found and painted on most of the lap, barrier panels exactly on the tracks built
## with an edge barrier (build_road.py config edge_barrier), everything within a metre of the kerb line and nearer the
## racing line than the RoadsideRhythm bollards, outside the race corridor's driving surface, cheap to draw.

const TRACKS: Dictionary = {
	"city": "res://world/city_01/city_01.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}
const BARRIER_TRACKS: Array[String] = ["bogaz", "galata", "yildirim", "dolapdere", "taksim", "nisantasi"]  ## build_road config edge_barrier > 0
const MIN_KERB_FILL: float = 0.6  ## painted share of both kerbs (block length over twice the lap)
const MAX_DRAWS_IN_RANGE: int = 10  ## Medium: RoadsideNear MultiMeshes in view range at once (before frustum culling)


func test_roadside_near_tracks() -> void:
	var prev: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset("medium")
	for key: String in TRACKS:
		var city: CityBuilder = (load(String(TRACKS[key])) as PackedScene).instantiate() as CityBuilder
		city.parked_car_count = 0
		add(city)
		await frames(2)
		await city.get_tree().physics_frame
		await frames(1)
		var rn: RoadsideNear = city.roadside_near
		check(rn != null and rn.root != null, "%s: near references built" % key)
		if rn == null or rn.root == null:
			await cleanup([city])
			continue
		var lap: float = city._c_spacing * city._c_pos.size()
		var painted: float = 0.0
		var worst_off_kerb: float = 0.0
		var worst_inside: float = -INF
		var max_panel_h := 0.0
		var mirrored: int = 0
		for rec: Dictionary in rn.records:
			var xf: Transform3D = rec["xf"]
			if rec["kind"] == "barrier":
				max_panel_h = maxf(max_panel_h, xf.basis.y.length())
			mirrored += 1 if xf.basis.determinant() <= 0.0 else 0
			if rec["kind"] == "kerb":
				painted += xf.basis.z.length()
			# Distance of the instance centre from its own kerb line, across the road.
			var i: int = posmod(roundi(float(rec["s"]) / city._c_spacing), city._c_pos.size())
			var o := Vector2(xf.origin.x, xf.origin.z)
			var lat: float = (o - city._c_pos[i]).dot(city._c_right[i])
			if rec["kind"] == "lane_stud":
				continue  # inside the corridor by design; checked by count above
			var kerb: float = city._c_kerb_r[i] if int(rec["side"]) > 0 else city._c_kerb_l[i]
			worst_off_kerb = maxf(worst_off_kerb, absf(lat - kerb))
			if rec["kind"] == "kerb":  # paint stands on and behind the kerb face, never on the road: both road-side corners
				for z: float in [-0.5, 0.0, 0.5]:
					worst_inside = maxf(worst_inside, _past_kerb(city, xf * Vector3(-0.5, 0.0, z), i, int(rec["side"])))
		var fill: float = painted / (2.0 * lap)
		metric("roadside_near_%s_counts" % key, rn.counts)
		metric("roadside_near_%s_rejected" % key, rn.rejected)
		metric("roadside_near_%s_kerb_fill" % key, snappedf(fill, 0.01))
		check(fill >= MIN_KERB_FILL, "%s: %.0f %% of the kerbs painted (>= %.0f %%)" % [key, fill * 100.0, MIN_KERB_FILL * 100.0])
		check(int(rn.counts["stud"]) >= int(lap / RoadsideNear.STUD_STEP_M), "%s: road studs on both edge lines (%d)" % [key, rn.counts["stud"]])
		var lane_slots: int = int(lap / RoadsideNear.LANE_DASH_M.x) * city.lane_lines_m.size()
		check(city.lane_lines_m.size() > 0 and int(rn.counts["lane_stud"]) >= lane_slots / 2, "%s: lane studs in the dash gaps (%d of %d)" % [key, rn.counts["lane_stud"], lane_slots])
		if key == "galata":
			check(max_panel_h < GalataDistrict.KERB_TOP_M, "Galata paint follows the low visible plinth")
		if key in BARRIER_TRACKS:
			check(int(rn.counts["barrier"]) > int(rn.counts["kerb"]) / 3, "%s: barrier panels where the edge barrier stands (%d of %d blocks)" % [key, rn.counts["barrier"], rn.counts["kerb"]])
		else:
			check(int(rn.counts["barrier"]) < int(rn.counts["kerb"]) / 50, "%s: no barrier panels on a street without an edge barrier (%d)" % [key, rn.counts["barrier"]])
		check(worst_off_kerb < 0.9, "%s: every near reference within 0.9 m of its kerb line (worst %.2f m)" % [key, worst_off_kerb])
		check(mirrored == 0, "%s: %d boxes are mirrored, so only their inner faces are drawn" % [key, mirrored])
		check(worst_inside < 0.03, "%s: no paint on the road side of the kerb face (worst %.3f m)" % [key, worst_inside])
		# Nearer the racing line than the bollards: median distance from the racing line, the planner's own stats.
		var rr := RoadsideRhythm.new()
		rr.records.assign(rn.records)
		var ld: Dictionary = rr.line_distance_stats(city)
		metric("roadside_near_%s_line_m" % key, {"min": snappedf(ld["min"], 0.1), "median": snappedf(ld["median"], 0.1), "max": snappedf(ld["max"], 0.1), "share_2_6": snappedf(ld["share_2_6"], 0.01)})
		if city.roadside != null and not city.roadside.records.is_empty():
			var lb: Dictionary = city.roadside.line_distance_stats(city)
			check(float(ld["median"]) < float(lb["median"]), "%s: near references closer to the racing line than the bollards (median %.1f vs %.1f m)" % [key, ld["median"], lb["median"]])
		# Draw cost.
		var shadow_free: bool = true
		var worst_in_range: int = 0
		var mmis: Array[MultiMeshInstance3D] = []
		for n: Node in rn.root.get_children():
			var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
			if mmi != null:
				mmis.append(mmi)
				shadow_free = shadow_free and mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		check(shadow_free, "%s: no shadow casters" % key)
		for k: int in range(0, city._c_pos.size(), 10):
			var cam := Vector3(city._c_pos[k].x, city._c_y[k] + 1.0, city._c_pos[k].y)
			var n_in: int = 0
			for mmi: MultiMeshInstance3D in mmis:
				if (mmi.get_meta("centre", Vector3.ZERO) as Vector3).distance_to(cam) <= mmi.visibility_range_end + RoadsideNear.CELL_M * 0.5:
					n_in += 1
			worst_in_range = maxi(worst_in_range, n_in)
		metric("roadside_near_%s_draws_in_range_max" % key, worst_in_range)
		check(worst_in_range <= MAX_DRAWS_IN_RANGE, "%s: at most %d near-reference draws in range (got %d)" % [key, MAX_DRAWS_IN_RANGE, worst_in_range])
		await cleanup([city])
	Settings.set_preset(prev)
	Settings.autosave = prev_autosave


## How far q (builder space) lies on the road side of the kerb line of side sgn (negative: behind it), measured to the
## kerb polyline through the centreline samples around hint.
static func _past_kerb(city: CityBuilder, q3: Vector3, hint: int, sgn: int) -> float:
	var q := Vector2(q3.x, q3.z)
	var n: int = city._c_pos.size()
	var best_d: float = INF
	var best: float = 0.0
	for k: int in range(-4, 4):
		var i0: int = posmod(hint + k, n)
		var i1: int = posmod(hint + k + 1, n)
		var ks: PackedFloat32Array = city._c_kerb_r if sgn > 0 else city._c_kerb_l
		var a: Vector2 = city._c_pos[i0] + city._c_right[i0] * ks[i0]
		var b: Vector2 = city._c_pos[i1] + city._c_right[i1] * ks[i1]
		var ab: Vector2 = b - a
		var t: float = clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var c: Vector2 = a + ab * t
		var d: float = q.distance_to(c)
		if d < best_d:
			best_d = d
			var out: Vector2 = city._c_right[i0].lerp(city._c_right[i1], t).normalized() * float(sgn)
			best = -(q - c).dot(out)
	return best
