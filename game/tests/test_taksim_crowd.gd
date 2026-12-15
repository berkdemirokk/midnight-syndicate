extends "res://tests/test_case.gd"
## Taksim sidewalk crowd (world/istanbul_taksim/taksim_crowd.gd): hundreds of people in a few MultiMesh draws, every
## person and both ends of every walk off the road, the vista landmarks placed as skyline props off the road, and the
## parked tram beside the racing line with its rails.

const TRACK: String = "res://world/istanbul_taksim/istanbul_taksim.tscn"


func test_face_cycle_survives_chunk_and_side_changes() -> void:
	var crowd = load("res://world/istanbul_taksim/taksim_crowd.gd").new()
	var chunks := {}
	var faces := {}
	for i in 16:
		var s := 72.0 + i
		crowd._add_card(chunks, s, Vector3.ZERO, Vector3.FORWARD, 1.0, 1.0, 0.2, 0.0)
		var rec: Array = chunks[int(s / crowd.CHUNK_M)].back()
		faces[roundi(rec[1].r * 16.0)] = true
		if i % 3 == 0:
			crowd._add_card(chunks, s, Vector3.ZERO, Vector3.FORWARD, -1.0, 1.0, 0.2, 0.0)
	check(faces.size() == 16, "all sixteen spectators appear on one side before any repeat")
	crowd.free()


func test_crowd_placed_off_the_road() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var crowd: Node = track.get_node("Crowd")
	check(crowd != null, "Taksim has no Crowd node")
	if crowd == null:
		return
	metric("taksim_crowd_people", crowd.people)
	metric("taksim_crowd_chunks", crowd.chunks)
	check(crowd.people >= 300, "only %d people" % crowd.people)
	# 20 m figure chunks since d91292cf: range-culled by centre, only the near few draw (High night worst 345k measured); cap is a count guard
	check(crowd.chunks <= 140, "%d crowd chunks" % crowd.chunks)  # far layer + the short-range near layer
	# against the real kerbs: track.width (10.5) is narrower than the 12.6 m road, which is also off-centre on half the lap
	var worst: float = 1e9
	for rec: Array in crowd.placed:
		var xf: Transform3D = rec[0]
		var walk: float = (rec[1] as Color).a
		for k: float in [-0.5, 0.0, 0.5]:
			worst = minf(worst, _past_kerb(track, xf.origin + xf.basis.z.normalized() * walk * k))
	metric("taksim_crowd_min_road_gap_m", worst)
	check(worst >= 0.5, "a person comes within %.2f m of the road edge" % worst)
	await cleanup([track])


## 2026-12-15 city lane: from the chase camera the pavement showed backs, the people facing the shop windows. Standing people
## face the street, and the walkers mostly come toward the camera.
func test_standing_people_face_the_street() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var crowd: Node = track.get_node("Crowd")
	var standing: int = 0
	var backs: int = 0
	for rec: Array in crowd.placed:
		var xf: Transform3D = rec[0]
		if (rec[1] as Color).a > 0.0:
			continue
		var s: float = track.get_progress(xf.origin)
		var t: Vector3 = track.get_tangent_at(s)
		var out: Vector3 = Vector3(t.x, 0.0, t.z).normalized().cross(Vector3.UP) * signf(track.get_lateral_offset(xf.origin, s))
		standing += 1
		if xf.basis.z.dot(out) > 0.5:  # looks out from the road, into the shop front
			backs += 1
	metric("taksim_standing_back_to_street_share", float(backs) / maxf(float(standing), 1.0))
	check(standing > 100, "only %d standing people" % standing)
	check(float(backs) / float(standing) < 0.2, "%d of %d standing people face the shop fronts" % [backs, standing])
	await cleanup([track])


## Metres past the nearer real kerb, negative on the road.
func _past_kerb(track: Track, p: Vector3) -> float:
	var s: float = track.get_progress(p)
	var lat: float = track.get_lateral_offset(p, s)
	var span: Vector2 = track.get_kerb_span(s)
	return maxf(span.x - lat, lat - span.y)


func test_dressing_and_vistas() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var dr: Node = track.get_node("Dressing")
	check(dr != null, "Taksim has no Dressing node")
	if dr == null:
		return
	metric("taksim_garlands", dr.garlands.size())
	metric("taksim_flags", dr.flags.size())
	check(dr.garlands.size() >= 15, "only %d garlands" % dr.garlands.size())
	check(dr.flags.size() >= 15, "only %d flags" % dr.flags.size())
	check(dr.vistas == 3, "vista landmarks: %d" % dr.vistas)  # watch tower, Galata-type tower, gateway arch
	for site: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(dr.SITES)):
		if site.has("s"):  # the gateway arch spans the road: its opening must clear the real kerbs
			var span: Vector2 = track.get_kerb_span(float(site["s"]))
			var opening: float = (dr.get_node("Vista_" + String(site["name"])) as Node3D).transform.basis.x.length() * dr.ARCH_OPENING_HALF_M
			check(opening >= maxf(-span.x, span.y), "arch %s: opening half %.2f m, kerbs %s" % [site["name"], opening, span])
	metric("taksim_balcony_flags", dr.balcony_flags)
	metric("taksim_toned_blocks", dr.toned)
	check(dr.balcony_flags == 8, "balcony flags: %d" % dr.balcony_flags)
	metric("taksim_flower_boxes", dr.flower_boxes)
	check(dr.flower_boxes >= 40, "only %d balcony flower boxes" % dr.flower_boxes)
	metric("taksim_shop_bays", dr.shop_bays)
	check(dr.shop_bays >= 150, "only %d first-row shop bays glazed" % dr.shop_bays)
	check(dr.toned > 0, "no kit block got a stone tone")
	metric("taksim_infills", dr.infills)
	check(dr.infills >= 50, "only %d slots between first-row blocks closed" % dr.infills)  # ~170 slots of 0.4-9.5 m in the layout
	var shops: Node = track.get_node_or_null("Shops")
	check(shops != null and shops.shops == 2, "hero shop fronts: %s" % (str(shops.shops) if shops != null else "none"))
	var half: float = track.width * 0.5
	for xf: Transform3D in dr.garlands:  # hung high over the road, hooks inside the facades
		check(xf.origin.y - track.get_point_at(track.get_progress(xf.origin)).y > 6.5, "garland hung too low")
	for xf: Transform3D in dr.flags:  # the pole and cloth stay over the sidewalk
		var tip: Vector3 = xf.origin + xf.basis.x * 1.6
		check(absf(track.get_lateral_offset(tip, track.get_progress(tip))) > half + 0.5, "a flag reaches over the road")
	await cleanup([track])


func test_tram_beside_the_line() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var tram: Node = track.get_node_or_null("Tram")
	check(tram != null, "Taksim has no Tram node")
	if tram == null:
		return
	check(tram.lods == 2, "tram LODs: %d" % tram.lods)
	check(tram.rail_length_m >= 1500.0, "rails only %.0f m" % tram.rail_length_m)
	check(tram.catenary_spans >= 20, "overhead line spans: %d" % tram.catenary_spans)
	check(tram.route_boards == 2, "route boards: %d" % tram.route_boards)
	var xf: Transform3D = tram.tram_xf
	var half: float = track.width * 0.5
	var crowd: Node = track.get_node("Crowd")
	# on the centre rails: 4 m of road beside the body on each side, clear of both traffic lanes, and the AI knows it
	for k: float in [-6.5, 0.0, 6.5]:
		var p: Vector3 = xf.origin + xf.basis.x * k
		var lat: float = track.get_lateral_offset(p, track.get_progress(p))
		check(absf(lat) < 0.3, "tram off the centre rails by %.2f m" % lat)
		check(half - absf(lat) - 1.2 >= 4.0, "only %.2f m of road beside the tram" % (half - absf(lat) - 1.2))
	check(absf(track.get_curvature(tram.TRAM_S)) < 1.0 / 1000.0, "tram stands on a bend")
	var obstacles: Array = track.get_tree().get_nodes_in_group(AIDriver.STATIC_OBSTACLE_GROUP)
	check(obstacles.size() == tram.OBSTACLE_POINTS.size(), "AI obstacle points: %d" % obstacles.size())
	# the AI finds each point where it stands, on the forward and on the reversed route (taksim_reverse, 2026-12-11)
	for rev: bool in [false, true]:
		track.set_reversed(rev)
		for o: Node3D in obstacles:
			var at: float = track.get_progress(o.global_position)
			check(absf(wrapf(o.s - at, -track.length * 0.5, track.length * 0.5)) < 2.0, "obstacle s %.0f, stands at %.0f (reversed %s)" % [o.s, at, rev])
	track.set_reversed(false)
	# no one stands under the arch piers
	var spans: Array = (track.get_node("Dressing") as Node).span_offsets()
	check(spans.size() == 1, "spanning landmarks: %d" % spans.size())
	for rec: Array in crowd.placed:
		var o: Vector3 = (rec[0] as Transform3D).origin
		for a: float in spans:
			check(absf(track.get_progress(o) - float(a)) >= 3.0, "a person stands under the arch")
	await cleanup([track])


func test_street_setts_and_bollards() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var st: Node = track.get_node_or_null("Street")
	check(st != null, "Taksim has no Street node")
	if st == null:
		return
	metric("taksim_bollards", st.bollards)
	check(st.cobbled >= 18, "only %d road surfaces paved with setts" % st.cobbled)
	check(st.hidden_markings >= 18, "lane markings still drawn (%d hidden)" % st.hidden_markings)
	check(st.hidden_walls >= 9, "concrete kerb wall still drawn (%d hidden)" % st.hidden_walls)
	check(st.bollards >= 1800, "only %d bollards" % st.bollards)
	metric("taksim_rope_gaps", st.rope_gaps)
	check(st.rope_gaps >= 40, "the rope runs unbroken (%d open bays)" % st.rope_gaps)
	var nearest: float = 1e9  # posts stand on the pavement on both sides, also where the road is off-centre
	for i: int in int(track.length / 2.0):
		var s: float = float(i) * 2.0
		for side: float in [-1.0, 1.0]:
			nearest = minf(nearest, _past_kerb(track, track.get_point_at(s) + st._right_at(track, s) * side * st._bollard_lat(track, s, side)))
	metric("taksim_bollard_min_past_kerb_m", nearest)
	check(nearest >= 0.3, "a bollard stands %.2f m past the kerb" % nearest)
	var road: Node = track.find_child("Road", true, false)
	var asphalt: int = 0
	var colliders: int = 0
	for n: Node in road.find_children("*", "", true, false):
		if n is StaticBody3D and String(n.get_parent().name).begins_with("structure"):
			colliders += 1
		if n is MeshInstance3D and (n as MeshInstance3D).layers != 0 and (n as MeshInstance3D).mesh != null:
			for s: int in (n as MeshInstance3D).mesh.get_surface_count():
				var m: Material = (n as MeshInstance3D).get_surface_override_material(s)
				if m != null and m.resource_name == "M_Asphalt":
					asphalt += 1
	check(asphalt == 0, "%d road surfaces still asphalt" % asphalt)
	check(colliders >= 9, "the kerb wall lost its colliders (%d)" % colliders)
	await cleanup([track])


## Cafe terraces (lead 2026-12-08): tables on the pavement, clear of the racing corridor, and no crowd card or figure
## standing among them.
func test_cafe_terraces_clear() -> void:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	add(track)
	await frames(3)
	var shops: Node = track.get_node_or_null("Shops")
	var crowd: Node = track.get_node_or_null("Crowd")
	check(shops != null and crowd != null, "Taksim has no Shops or Crowd node")
	if shops == null or crowd == null:
		return
	metric("taksim_terrace_tables", shops.tables)
	check(shops.tables >= 6, "only %d terrace tables" % shops.tables)
	var half: float = track.width * 0.5
	var inside: int = 0
	for tr: Dictionary in shops.TERRACES:
		for rec: Array in crowd.placed:
			var p: Vector3 = (rec[0] as Transform3D).origin
			var s: float = track.get_progress(p)
			var lat: float = track.get_lateral_offset(p, s)
			if absf(s - float(tr["s"])) < float(tr["len"]) * 0.5 and (lat < 0.0) == (int(tr["side"]) == 0) and absf(lat) > half + float(shops.TERRACE_IN_M) and absf(lat) < half + float(shops.TERRACE_OUT_M):
				inside += 1
	metric("taksim_people_in_terraces", inside)
	check(inside == 0, "%d people stand among the cafe tables" % inside)
	await cleanup([track])


## 2026-12-15 perf lane: the crowd built over many frames (CityBuilder.spread_build, what RaceScene does on a screen) is the same
## crowd as the one built in a single piece: the same people, at the same transforms with the same card data.
func test_spread_crowd_equals_plain() -> void:
	var plain: Dictionary = await _crowd_signature(false)
	var spread: Dictionary = await _crowd_signature(true)
	metric("taksim_crowd_spread_frames", spread["frames"])
	check(int(plain["people"]) > 300, "plain build placed only %d people" % int(plain["people"]))
	check(int(spread["frames"]) > 5, "the spread build took %d frames: it was not given back" % int(spread["frames"]))
	check(plain["people"] == spread["people"], "people %d (plain) vs %d (spread)" % [plain["people"], spread["people"]])
	check(plain["chunks"] == spread["chunks"], "chunks %d vs %d" % [plain["chunks"], spread["chunks"]])
	check(plain["hash"] == spread["hash"], "the transform hash differs: %d vs %d" % [plain["hash"], spread["hash"]])


func _crowd_signature(spread: bool) -> Dictionary:
	var track: Track = (load(TRACK) as PackedScene).instantiate() as Track
	track.set("time_of_day", "night")
	if spread:
		(track as CityBuilder).spread_build = true
	add(track)
	var crowd: Node = track.get_node("Crowd")
	var n: int = 0
	var t0: int = Time.get_ticks_msec()
	while int(crowd.chunks) == 0 and Time.get_ticks_msec() - t0 < 120000:  # chunks is set when the last chunk is placed
		await tree.process_frame
		n += 1
	var lines: PackedStringArray = PackedStringArray()
	for rec: Array in crowd.placed:
		var xf: Transform3D = rec[0]
		var c: Color = rec[1]
		lines.append("%d,%d,%d|%d,%d,%d|%d,%d,%d|%d,%d,%d|%d,%d,%d,%d" % [
			roundi(xf.origin.x * 1000.0), roundi(xf.origin.y * 1000.0), roundi(xf.origin.z * 1000.0),
			roundi(xf.basis.x.x * 1000.0), roundi(xf.basis.x.y * 1000.0), roundi(xf.basis.x.z * 1000.0),
			roundi(xf.basis.z.x * 1000.0), roundi(xf.basis.z.y * 1000.0), roundi(xf.basis.z.z * 1000.0),
			roundi(xf.basis.y.x * 1000.0), roundi(xf.basis.y.y * 1000.0), roundi(xf.basis.y.z * 1000.0),
			roundi(c.r * 1000.0), roundi(c.g * 1000.0), roundi(c.b * 1000.0), roundi(c.a * 1000.0)])
	var out: Dictionary = {"people": int(crowd.people), "chunks": int(crowd.chunks), "frames": n, "hash": "\n".join(lines).hash()}
	await cleanup([track])
	return out
