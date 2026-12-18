extends "res://tests/test_case.gd"
## RoadsideRhythm (speed-feel lane 2026-12-09): kerb bollards and bend delineators on every race track. Counts per track,
## every prop outside the race corridor and inside the building line, distance to the racing line, MultiMesh surfaces
## and how many of them can be in range at once (the draw-call cost), no shadow casters.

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
const MIN_FILL: float = 0.3  ## at least this share of the bollard slots (both sides, every 6 m) is filled on every track
const MAX_SURFACES_IN_RANGE: int = 34  ## Medium: MultiMesh surfaces whose cell is in view range at once (before frustum culling)


func test_roadside_counts_and_clearance() -> void:
	var prev: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset("medium")
	for key: String in TRACKS:
		var city: CityBuilder = (load(String(TRACKS[key])) as PackedScene).instantiate() as CityBuilder
		city.parked_car_count = 0  # parked cars do not touch the roadside plan; skipping them keeps the test fast
		add(city)
		await frames(2)
		var rr: RoadsideRhythm = city.roadside
		check(rr != null, "%s: roadside built" % key)
		if rr == null:
			await cleanup([city])
			continue
		var lap: float = city._c_spacing * city._c_pos.size()
		var slots: int = int(lap / float(RoadsideRhythm.KINDS["bollard"]["step_m"])) * 2
		var b: int = int(rr.counts["bollard"])
		var d: int = int(rr.counts["delineator"])
		metric("roadside_%s_bollards" % key, b)
		metric("roadside_%s_delineators" % key, d)
		metric("roadside_%s_fill" % key, snappedf(float(b + d) / float(slots), 0.01))
		check(float(b + d) / float(slots) >= MIN_FILL, "%s: %d of %d bollard slots filled (>= %.0f %%)" % [key, b + d, slots, MIN_FILL * 100.0])
		check(d > 0, "%s: delineators on the outside of the bends" % key)
		# Every prop outside the corridor (kerb + margin) and inside the building line.
		var worst: float = -INF
		for rec: Dictionary in rr.records:
			var o: Vector3 = (rec["xf"] as Transform3D).origin
			var i: int = posmod(roundi(float(rec["s"]) / city._c_spacing), city._c_pos.size())
			worst = maxf(worst, city._corridor_margin(Vector2(o.x, o.z), i))
		metric("roadside_%s_worst_corridor_margin_m" % key, snappedf(worst, 0.01))
		check(worst < -0.2, "%s: every prop stays outside the race corridor (worst margin %.2f m)" % [key, worst])
		var ld: Dictionary = rr.line_distance_stats(city)
		metric("roadside_%s_line_m" % key, {"min": snappedf(ld["min"], 0.1), "median": snappedf(ld["median"], 0.1), "max": snappedf(ld["max"], 0.1), "share_2_6": snappedf(ld["share_2_6"], 0.01)})
		# Reported, not asserted: on the 9-10.5 m streets (Dolapdere, Nisantasi, Yildirim, Taksim) the apex racing line itself runs
		# past the kerb (Track._build_apex_line clamps with the width export before CityBuilder loads the kerbs), so a prop
		# correctly behind the kerb can be under 1.5 m from it. Clearance from the road is the corridor check above.
		# Draw cost: surfaces of the Roadside MultiMeshes, no shadows, and the most whose cell centre is in range at once.
		var root: Node3D = city._geo.get_node_or_null("Roadside") as Node3D
		check(root != null, "%s: Roadside node" % key)
		if root == null:
			await cleanup([city])
			continue
		var mmis: Array[MultiMeshInstance3D] = []
		var shadow_free: bool = true
		var dressed_post := false
		for n: Node in root.get_children():
			var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
			if mmi == null:
				continue
			mmis.append(mmi)
			if not dressed_post and String(mmi.name).begins_with("rs_bollard_"):
				# BogazDressing replaces the kit on both kerbs with cast iron.
				if key == "bogaz":
					var iron := mmi.material_override as ShaderMaterial
					dressed_post = iron != null and iron.shader != null and iron.shader.code == BogazDressing.IRON_SHADER
				else:
					var mesh := mmi.multimesh.mesh
					for surface in mesh.get_surface_count():
						var mat := mesh.surface_get_material(surface) as ShaderMaterial
						if mat != null and mat == city._kit_shader_material("bollard"):
							dressed_post = mat.get_shader_parameter("stone") is Texture2D
			shadow_free = shadow_free and mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		check(shadow_free, "%s: no roadside shadow casters" % key)
		check(b == 0 or dressed_post, "%s: posts use the district material" % key)
		var centres: Array[Vector3] = []  # group centre from emit's meta: a headless run keeps no MultiMesh data
		for mmi: MultiMeshInstance3D in mmis:
			centres.append(city.global_transform * (mmi.get_meta("centre", Vector3.ZERO) as Vector3))
		var worst_in_range: int = 0
		for k: int in range(0, city._c_pos.size(), 10):
			var p: Vector2 = city._c_pos[k]
			var cam := Vector3(p.x, city._c_y[k] + 1.0, p.y)
			var n_in: int = 0
			for m: int in mmis.size():
				var mmi: MultiMeshInstance3D = mmis[m]
				if centres[m].distance_to(cam) <= mmi.visibility_range_end + mmi.visibility_range_end_margin:
					n_in += mmi.multimesh.mesh.get_surface_count()
			worst_in_range = maxi(worst_in_range, n_in)
		metric("roadside_%s_multimeshes" % key, mmis.size())
		metric("roadside_%s_rejected_cross" % key, rr.rejected_cross)
		metric("roadside_%s_surfaces_in_range_max" % key, worst_in_range)
		check(worst_in_range <= MAX_SURFACES_IN_RANGE, "%s: at most %d roadside surfaces in range (got %d)" % [key, MAX_SURFACES_IN_RANGE, worst_in_range])
		await cleanup([city])
	Settings.set_preset(prev)
	Settings.autosave = prev_autosave
