extends "res://tests/test_case.gd"
## The race results must follow the painted start/finish line (layout racing.start_line) on every track, in both
## directions: the finish trigger sits within 3 m of the line, a whole one-lap race ends when the car crosses it,
## and every grid slot is behind it. All 12 playable tracks: the 8 Istanbul tracks and the 4 Barcelona ones (debug-build city).

const TRACKS: Dictionary = {
	"city_01": ["res://world/city_01/city_01.tscn", "res://assets/world/city_01/city_01_layout.json"],
	"maslak": ["res://world/istanbul_maslak/istanbul_maslak.tscn", "res://assets/world/istanbul_maslak/istanbul_maslak_layout.json"],
	"bogaz": ["res://world/istanbul_bogaz/istanbul_bogaz.tscn", "res://assets/world/istanbul_bogaz/istanbul_bogaz_layout.json"],
	"galata": ["res://world/istanbul_galata/istanbul_galata.tscn", "res://assets/world/istanbul_galata/istanbul_galata_layout.json"],
	"yildirim": ["res://world/istanbul_yildirim/istanbul_yildirim.tscn", "res://assets/world/istanbul_yildirim/istanbul_yildirim_layout.json"],
	"dolapdere": ["res://world/istanbul_dolapdere/istanbul_dolapdere.tscn", "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json"],
	"taksim": ["res://world/istanbul_taksim/istanbul_taksim.tscn", "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"],
	"nisantasi": ["res://world/istanbul_nisantasi/istanbul_nisantasi.tscn", "res://assets/world/istanbul_nisantasi/istanbul_nisantasi_layout.json"],
	"bcn_eixample": ["res://world/barcelona_eixample/barcelona_eixample.tscn", "res://assets/world/barcelona_eixample/barcelona_eixample_layout.json"],
	"bcn_montjuic": ["res://world/barcelona_montjuic/barcelona_montjuic.tscn", "res://assets/world/barcelona_montjuic/barcelona_montjuic_layout.json"],
	"bcn_garraf": ["res://world/barcelona_garraf/barcelona_garraf.tscn", "res://assets/world/barcelona_garraf/barcelona_garraf_layout.json"],
	"bcn_sitges": ["res://world/barcelona_sitges/barcelona_sitges.tscn", "res://assets/world/barcelona_sitges/barcelona_sitges_layout.json"],
}
const LINE_TOL_M: float = 3.0
const STEP_M: float = 2.5  ## teleport step per physics frame; the finish is seen within one step of the line


func _wrap(d: float, length: float) -> float:
	return fposmod(d + length * 0.5, length) - length * 0.5


func _check_track(tag: String, scene_path: String, layout_path: String) -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	var lp: Array = layout["racing"]["start_line"]["pos"]
	var line: Vector3 = Vector3(float(lp[0]), 0.0, float(lp[2]))
	var track: Track = (load(scene_path) as PackedScene).instantiate() as Track
	add(track)
	await frames(2)
	for reversed: bool in [false, true]:
		track.set_reversed(reversed)
		var label: String = "%s%s" % [tag, "_rev" if reversed else ""]
		var fin: float = track.get_finish_s()
		var on_line: float = absf(_wrap(track.get_progress(line) - fin, track.length))
		metric(label + "_line_err_m", snappedf(on_line, 0.01))
		check(on_line < LINE_TOL_M, "%s: finish trigger %.1f m from the painted line, limit %.0f" % [label, on_line, LINE_TOL_M])
		var cp0: Node3D = track.get_node("Checkpoints/CP0") as Node3D  # the painted band is centred on start_line.pos, and so is CP0
		var cp_err: float = absf(_wrap(track.get_progress(cp0.global_position) - fin, track.length))
		check(cp_err < LINE_TOL_M, "%s: CP0 is %.1f m from the finish trigger, limit %.0f" % [label, cp_err, LINE_TOL_M])
		var worst_behind: float = INF
		for i: int in 8:
			var behind: float = fposmod(fin - track.get_progress(track.get_grid_transform(i).origin), track.length)
			worst_behind = minf(worst_behind, behind)
			check(behind > 0.0 and behind < track.length * 0.25, "%s: grid slot %d is %.1f m behind the line" % [label, i, behind])
		var car := ArcadeCar.new()
		car.spec = load("res://vehicles/specs/noctra_sable.tres") as CarSpec
		add(car)
		var manager := RaceManager.new()
		manager.total_laps = 1
		add(manager)
		manager.setup(track, [car] as Array[ArcadeCar], car, PackedStringArray(["P"]))
		manager.start_countdown()
		var s: float = track.get_progress(track.get_grid_transform(0).origin)
		var finish_s: float = -1.0
		var ticks: int = 0
		var travelled: float = 0.0
		while finish_s < 0.0 and ticks < 3000:
			await frames(1)
			ticks += 1
			if manager.state == RaceManager.State.FINISHED:
				finish_s = s  # the manager saw the car at the last teleport
				break
			if manager.state != RaceManager.State.RACING:
				continue
			s = fposmod(s + STEP_M, track.length)
			travelled += STEP_M
			var xf := Transform3D(Basis.looking_at(track.get_tangent_at(s), Vector3.UP), track.get_point_at(s) + Vector3.UP * 0.4)
			car.reset_to(xf)
		check(finish_s >= 0.0, "%s: one-lap race never finished (state %d, ticks %d, travelled %.0f m of %.0f, progress %.0f, lap %d)" % [label, manager.state, ticks, travelled, track.length, s, manager.get_lap(car)])
		if finish_s >= 0.0:
			var past: float = _wrap(finish_s - fin, track.length)
			metric(label + "_finish_past_line_m", snappedf(past, 0.01))
			check(past > -0.01 and past <= STEP_M + LINE_TOL_M, "%s: race finished %.1f m past the painted line" % [label, past])
			var expect: float = track.length + (fposmod(fin - track.get_progress(track.get_grid_transform(0).origin), track.length))
			check(absf(travelled - expect) <= STEP_M * 3.0 + LINE_TOL_M, "%s: travelled %.0f m to finish, a lap from slot 0 is %.0f" % [label, travelled, expect])
		await cleanup([manager, car])
	await cleanup([track])


func test_city_01() -> void:
	await _check_track("city_01", TRACKS["city_01"][0], TRACKS["city_01"][1])


func test_maslak() -> void:
	await _check_track("maslak", TRACKS["maslak"][0], TRACKS["maslak"][1])


func test_bogaz() -> void:
	await _check_track("bogaz", TRACKS["bogaz"][0], TRACKS["bogaz"][1])


func test_galata() -> void:
	await _check_track("galata", TRACKS["galata"][0], TRACKS["galata"][1])


func test_yildirim() -> void:
	await _check_track("yildirim", TRACKS["yildirim"][0], TRACKS["yildirim"][1])


func test_dolapdere() -> void:
	await _check_track("dolapdere", TRACKS["dolapdere"][0], TRACKS["dolapdere"][1])


func test_taksim() -> void:
	await _check_track("taksim", TRACKS["taksim"][0], TRACKS["taksim"][1])


func test_nisantasi() -> void:
	await _check_track("nisantasi", TRACKS["nisantasi"][0], TRACKS["nisantasi"][1])


func test_bcn_eixample() -> void:
	await _check_track("bcn_eixample", TRACKS["bcn_eixample"][0], TRACKS["bcn_eixample"][1])


func test_bcn_montjuic() -> void:
	await _check_track("bcn_montjuic", TRACKS["bcn_montjuic"][0], TRACKS["bcn_montjuic"][1])


func test_bcn_garraf() -> void:
	await _check_track("bcn_garraf", TRACKS["bcn_garraf"][0], TRACKS["bcn_garraf"][1])


func test_bcn_sitges() -> void:
	await _check_track("bcn_sitges", TRACKS["bcn_sitges"][0], TRACKS["bcn_sitges"][1])


## Every track an event races on is in TRACKS (Istanbul ladder and the city packs): a new track cannot skip this check.
func test_every_event_track_is_covered() -> void:
	var covered: Array = []
	for k: String in TRACKS:
		covered.append(TRACKS[k][0])
	var default_track: String = RaceConfig.new().track_scene
	var seen: Dictionary = {}
	var ids: Array[String] = []
	for c: String in CityCatalog.ids():
		ids.append_array(CityCatalog.raceable_event_ids(c))
	for id: String in ids:
		var tr: String = str(EventCatalog.find(id).get("track", default_track))
		seen[tr] = true
		check(covered.has(tr), "event %s races on %s, which test_finish_line does not check" % [id, tr])
	metric("event_tracks", seen.size())
	check(seen.size() == 11, "11 tracks carry events (Arden Bay removed 2026-12-08), found %d" % seen.size())
