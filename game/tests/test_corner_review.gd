extends "res://tests/test_case.gd"
## Corner review (speed-feel lane 2026-12-09), from the track data the AI drives: per race track the corners with the
## largest speed drop on the racing-line speed profile, and the stretches where the racing line runs closer to the kerb
## than a car's half width (the AI aims at the wall there). Checks: no such stretch on any track (the apex line is clamped
## to the real kerbs since 2026-12-09: CityBuilder loads its corridor before Track._build_line), and, tied to RoadsideRhythm,
## the three slowest corners (under SLOW_CORNER_KMH) of every track carry delineators on their outside within CORNER_REACH_M.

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
const STEP_M: float = 4.0
const LOOK_BACK_M: float = 250.0  ## the drop of a corner is the fastest line speed in this many metres before its slowest point
const CAR_HALF_W: float = 1.0
const CORNER_REACH_M: float = 45.0
const TOP_N: int = 5
const SLOW_CORNER_KMH: float = 120.0  ## v = sqrt(8.5 * r): 120 km/h is about a 130 m radius


func test_corner_review() -> void:
	var prev: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	Settings.set_preset("low")
	for key: String in TRACKS:
		var city: CityBuilder = (load(String(TRACKS[key])) as PackedScene).instantiate() as CityBuilder
		city.parked_car_count = 0
		add(city)
		await frames(2)
		var n: int = int(city.length / STEP_M)
		var v: PackedFloat32Array = PackedFloat32Array()
		v.resize(n)
		for i: int in n:
			v[i] = city.get_line_speed(float(i) * STEP_M)
		# Local minima of the line speed, with their drop from the fastest point LOOK_BACK_M before.
		var corners: Array[Dictionary] = []
		var back: int = int(LOOK_BACK_M / STEP_M)
		for i: int in n:
			var here: float = v[i]
			if here > v[posmod(i - 1, n)] or here > v[(i + 1) % n] or here >= city.max_speed - 0.5:
				continue
			var top: float = here
			for k: int in range(1, back + 1):
				top = maxf(top, v[posmod(i - k, n)])
			var drop: float = (top - here) * 3.6
			if drop < 15.0:
				continue
			if not corners.is_empty() and absf(float(corners[-1]["s"]) - float(i) * STEP_M) < 60.0:
				if drop > float(corners[-1]["drop_kmh"]):
					corners[-1] = {"s": float(i) * STEP_M, "min_kmh": here * 3.6, "drop_kmh": drop}
				continue
			corners.append({"s": float(i) * STEP_M, "min_kmh": here * 3.6, "drop_kmh": drop})
		corners.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["drop_kmh"]) > float(b["drop_kmh"]))
		var top_rows: Array = []
		for c: Dictionary in corners.slice(0, TOP_N):
			var s: float = c["s"]
			var span: Vector2 = city.get_kerb_span(s)
			var off: float = city.get_line_offset(s)
			top_rows.append({"s": roundi(s), "min_kmh": roundi(float(c["min_kmh"])), "drop_kmh": roundi(float(c["drop_kmh"])),
				"apex_kerb_room_m": snappedf(minf(off - span.x, span.y - off) - CAR_HALF_W, 0.1)})
		metric("corners_%s_top" % key, top_rows)
		# Racing line closer to a kerb than the car's half width: the AI's target puts the car body on the wall.
		var tight: Array = []
		var run_start: float = -1.0
		var worst: float = INF
		for i: int in n:
			var s2: float = float(i) * STEP_M
			var span2: Vector2 = city.get_kerb_span(s2)
			var off2: float = city.get_line_offset(s2)
			var room: float = minf(off2 - span2.x, span2.y - off2) - CAR_HALF_W
			if room < 0.0:
				if run_start < 0.0:
					run_start = s2
					worst = room
				worst = minf(worst, room)
			elif run_start >= 0.0:
				tight.append({"from_s": roundi(run_start), "to_s": roundi(s2), "worst_room_m": snappedf(worst, 0.1)})
				run_start = -1.0
		if run_start >= 0.0:  # a run still open at the end of the lap counts too
			tight.append({"from_s": roundi(run_start), "to_s": roundi(float(n) * STEP_M), "worst_room_m": snappedf(worst, 0.1)})
		metric("corners_%s_line_past_kerb" % key, tight.slice(0, 12))
		metric("corners_%s_line_past_kerb_runs" % key, tight.size())
		check(tight.is_empty(), "%s: racing line keeps %.1f m (car half width) inside both kerbs everywhere, %d runs past it %s"
			% [key, CAR_HALF_W, tight.size(), str(tight.slice(0, 4))])
		# The three slowest corners carry delineators on their outside.
		var rr: RoadsideRhythm = city.roadside
		var dels: Array[Vector3] = []
		if rr != null:
			for rec: Dictionary in rr.records:
				if rec["kind"] == "delineator":
					dels.append(city.to_global((rec["xf"] as Transform3D).origin))
		var by_speed: Array[Dictionary] = corners.duplicate()
		by_speed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["min_kmh"]) < float(b["min_kmh"]))
		for c2: Dictionary in by_speed.slice(0, 3):
			if float(c2["min_kmh"]) >= SLOW_CORNER_KMH:
				continue  # a fast sweeper (radius over RoadsideRhythm.CORNER_RADIUS_M) gets bollards, not delineators
			var p: Vector3 = city.get_point_at(float(c2["s"]))
			var near: bool = false
			for d: Vector3 in dels:
				if Vector2(d.x - p.x, d.z - p.z).length() <= CORNER_REACH_M:
					near = true
					break
			check(near, "%s: delineators within %.0f m of the corner at s %.0f (%.0f km/h)" % [key, CORNER_REACH_M, c2["s"], c2["min_kmh"]])
		await cleanup([city])
	Settings.set_preset(prev)
	Settings.autosave = prev_autosave
