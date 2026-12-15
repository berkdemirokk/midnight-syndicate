extends "res://tests/test_case.gd"
## Contact sound (2026-12-15): what ArcadeCar knows about a contact (kind, closing speed, touch signal), the wall scrape loop,
## the three strengths (touch, hit, crash) and the quiet end (no click, no sound for landings). CarAudio is stepped with a
## stub car like test_audio_engine.gd; the first two tests use real physics.

const FlatWorld = preload("res://tests/helpers/flat_world.gd")
const SPEC_DIR := "res://vehicles/specs/"
const DT: float = 1.0 / 60.0


func _rig(spec_name: String = "noctra_sable") -> Array:
	var car := ArcadeCar.new()
	add(car)
	car.spec = load(SPEC_DIR + spec_name + ".tres") as CarSpec
	car.is_grounded = true
	car.speed_kmh = 120.0
	car.input.throttle = 1.0
	car.rpm_norm = 0.7
	var ca := CarAudio.new()
	car.add_child(ca)
	for i: int in 30:
		ca.update_audio(DT)
	return [car, ca]


func _box(layer: int, size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	return body


func _shots_playing(ca: CarAudio) -> int:
	var n: int = 0
	for p: AudioStreamPlayer3D in ca._shots:
		if p.playing:
			n += 1
	return n


## A car at 20 m/s into a guard wall: the touch signal says wall and a closing speed near the real one; hit still fires.
func test_car_into_a_wall_knows_it_hit_a_wall() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var wall := _box(32, Vector3(20.0, 6.0, 1.0), Vector3(0.0, 3.0, -60.0))
	var material := PhysicsMaterial.new()
	material.friction = 0.0
	wall.physics_material_override = material
	add(wall)
	var car := ArcadeCar.new()
	car.spec = load(SPEC_DIR + "noctra_sable.tres") as CarSpec
	add(car)
	car.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, -30.0)))
	await frames(2)
	var v: float = 20.0
	car.linear_velocity = Vector3(0.0, 0.0, -v)
	var hits: Array = []
	var touches: Array = []
	car.hit.connect(func(imp: float, _p: Vector3) -> void: hits.append([imp, car.last_hit_kind, car.last_hit_speed_ms]))
	car.touch.connect(func(kind: StringName, sp: float, _p: Vector3) -> void: touches.append([kind, sp]))
	await frames(90)
	metric("wall_hit_20ms", [hits.size(), touches.size(), hits[0] if hits.size() > 0 else [], touches[0] if touches.size() > 0 else []])
	print("CONTACT wall hits=%s touches=%s" % [str(hits), str(touches)])
	check(hits.size() >= 1 and touches.size() >= 1, "no hit (%d) or no touch (%d) on a 72 km/h wall hit" % [hits.size(), touches.size()])
	if hits.size() >= 1 and touches.size() >= 1:
		check(touches[0][0] == &"wall" and hits[0][1] == &"wall", "kind is %s / %s, not wall" % [touches[0][0], hits[0][1]])
		check_range(touches[0][1], v * 0.75, v * 1.25, "touch speed against a closing speed of 20 m/s")
	await cleanup([car, ground, wall])


## One car runs into another car: the contact is a car.
func test_car_into_a_car_is_a_car() -> void:
	var ground: StaticBody3D = FlatWorld.make_ground(0.0)
	add(ground)
	var a := ArcadeCar.new()
	a.spec = load(SPEC_DIR + "noctra_sable.tres") as CarSpec
	add(a)
	a.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
	var b := ArcadeCar.new()
	b.spec = load(SPEC_DIR + "noctra_vela.tres") as CarSpec
	add(b)
	b.reset_to(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, -12.0)))
	await frames(2)
	a.linear_velocity = Vector3(0.0, 0.0, -10.0)
	var kinds: Array = []
	a.touch.connect(func(kind: StringName, sp: float, _p: Vector3) -> void: kinds.append([kind, sp]))
	await frames(120)
	print("CONTACT car touches=%s" % str(kinds))
	metric("car_touch_10ms", kinds.slice(0, 2))
	check(kinds.size() >= 1 and kinds[0][0] == &"car", "no car touch: %s" % str(kinds))
	await cleanup([a, b, ground])


func test_scrape_follows_the_wall_and_speed() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	check(ca.scrape_level == 0.0 and ca.scrape.volume_db < -60.0, "scrape sounds with no wall")
	car.speed_kmh = 150.0
	car._guard_contact_s = 1.0
	for i: int in 12:
		ca.update_audio(DT)
	var loud: float = ca.scrape.volume_db
	var pitch_fast: float = ca.scrape.pitch_scale
	check(loud > -20.0, "scrape at 150 km/h on the wall is %.1f dB" % loud)
	check(ca.scrape.playing, "scrape loop does not play on the wall")
	car.speed_kmh = 60.0
	for i: int in 30:
		ca.update_audio(DT)
	var slow: float = ca.scrape.volume_db
	check(slow < loud - 4.0, "scrape at 60 km/h (%.1f dB) is not 4 dB under 150 km/h (%.1f dB)" % [slow, loud])
	check(pitch_fast > ca.scrape.pitch_scale, "scrape pitch does not rise with speed")
	car.speed_kmh = 150.0
	for i: int in 12:
		ca.update_audio(DT)
	car._guard_contact_s = 0.0
	var t_gone: float = -1.0
	for i: int in 30:
		ca.update_audio(DT)
		if ca.scrape.volume_db < -60.0 and t_gone < 0.0:
			t_gone = (i + 1) * DT
	metric("scrape_db_150_60_and_gone_s", [snappedf(loud, 0.1), snappedf(slow, 0.1), snappedf(t_gone, 0.001)])
	print("CONTACT scrape 150=%.1f dB 60=%.1f dB gone after %.3f s" % [loud, slow, t_gone])
	check(t_gone > 0.0 and t_gone <= 0.3, "scrape still above -60 dB 0.3 s after the wall (gone at %.3f s)" % t_gone)
	check(not ca.scrape.playing, "scrape loop still plays after the wall")
	await cleanup([car])


func test_no_tap_train_over_a_scrape() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.speed_kmh = 150.0
	car._guard_contact_s = 1.0
	car.last_hit_kind = &"wall"
	car.last_hit_speed_ms = 2.5
	var before: int = 0
	for i: int in 120:
		if i % 6 == 0:
			car.hit.emit(3000.0, Vector3.ZERO)
		if i == 30:
			before = ca._shot_next
		ca.update_audio(DT)
	var taps: int = (ca._shot_next - before + ca._shots.size() * 10) % ca._shots.size()
	metric("scrape_taps_in_1_5s", taps)
	check(ca._shot_next == before, "%d tap one-shots over a loud scrape" % taps)
	await cleanup([car])


func _class_of(strength: String, car: ArcadeCar, ca: CarAudio) -> Dictionary:
	for i: int in 30:
		ca.update_audio(DT)  # let ducks and cooldowns settle
	var duck_before: float = ca._hit_duck
	var shot_before: int = ca._shot_next
	match strength:
		"touch":
			car.last_hit_kind = &"car"
			car.last_hit_speed_ms = 1.0
			car.touch.emit(&"car", 1.0, Vector3.ZERO)
		"hit":
			car.last_hit_kind = &"wall"
			car.last_hit_speed_ms = 5.0
			car.hit.emit(3500.0, Vector3.ZERO)
		"crash":
			car.last_hit_kind = &"wall"
			car.last_hit_speed_ms = 12.0
			car.hit.emit(12000.0, Vector3.ZERO)
	var started: int = (ca._shot_next - shot_before + ca._shots.size()) % ca._shots.size()
	var playing_now: int = _shots_playing(ca)  # same frame as the signal: no update_audio between
	var first: AudioStreamPlayer3D = ca._shots[shot_before % ca._shots.size()]
	var start_db: float = first.volume_db
	for i: int in 6:
		ca.update_audio(DT)
	return {"class": ca.last_contact_class, "db": ca.last_contact_db, "duck": ca._hit_duck, "duck_before": duck_before,
		"voices": started, "playing": playing_now, "start_db": start_db, "end_db": first.volume_db, "pitch": first.pitch_scale,
		"stream": first.stream, "tail": ca._tail_t}


func test_three_contact_strengths_sound_different() -> void:
	var results: Dictionary = {}
	for strength: String in ["touch", "hit", "crash"]:
		var rig := _rig()
		results[strength] = await _class_of(strength, rig[0], rig[1])
		await cleanup([rig[0]])
	var t: Dictionary = results["touch"]
	var h: Dictionary = results["hit"]
	var c: Dictionary = results["crash"]
	print("CONTACT classes touch=%s hit=%s crash=%s" % [str(t), str(h), str(c)])
	metric("contact_classes_db_duck_voices", {"touch": [t["db"], t["duck"], t["voices"]], "hit": [h["db"], h["duck"], h["voices"]], "crash": [c["db"], c["duck"], c["voices"]]})
	check(t["class"] == &"touch" and h["class"] == &"hit" and c["class"] == &"crash", "classes %s %s %s" % [t["class"], h["class"], c["class"]])
	check(t["playing"] >= 1 and h["playing"] >= 1 and c["playing"] >= 1, "a contact sound did not start in the frame of the signal")
	check(t["duck"] >= t["duck_before"] - 0.001, "a touch ducks the engine")
	check(h["duck"] < 0.9 and c["duck"] < 0.9, "a hit or crash does not duck the engine")
	check(t["db"] <= h["db"] - 4.0, "touch %.1f dB is not 4 dB under hit %.1f dB" % [t["db"], h["db"]])
	check(c["voices"] > t["voices"], "a crash is not heavier than a touch in voices")
	check(t["pitch"] > h["pitch"], "a touch is not higher than a hit")
	check(c["stream"] != t["stream"], "crash and touch play the same sample")


func test_crash_adds_a_low_tail_a_touch_does_not() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	car.last_hit_kind = &"wall"
	car.last_hit_speed_ms = 12.0
	car.hit.emit(12000.0, Vector3.ZERO)
	var after_hit: int = ca._shot_next
	check(ca._tail_t > 0.0, "no tail armed on a crash")
	for i: int in 4:
		ca.update_audio(DT)
	check(ca._shot_next != after_hit, "the low tail never played")
	await cleanup([car])


func test_soft_touches_fade_in_and_landings_are_silent() -> void:
	var rig := _rig()
	var car: ArcadeCar = rig[0]
	var ca: CarAudio = rig[1]
	var n0: int = ca._shot_next
	car.last_hit_kind = &"ground"
	car.last_hit_speed_ms = 1.5
	car.hit.emit(2200.0, Vector3.ZERO)
	car.touch.emit(&"ground", 1.5, Vector3.ZERO)
	car.touch.emit(&"ground", 0.5, Vector3.ZERO)
	check(ca._shot_next == n0 and ca.last_contact_class == &"", "a soft landing or kerb contact makes a sound")
	await frames(2)  # the hit of the same physics tick would already have covered a touch
	car.last_hit_kind = &"prop"
	car.last_hit_speed_ms = 0.6
	car.touch.emit(&"prop", 0.6, Vector3.ZERO)
	check(ca._shot_next != n0, "a light prop touch is silent")
	var p: AudioStreamPlayer3D = ca._shots[n0 % ca._shots.size()]
	var first_db: float = p.volume_db
	ca.update_audio(DT)
	var second_db: float = p.volume_db
	for i: int in 8:
		ca.update_audio(DT)
	metric("touch_fade_db_first_second_end", [first_db, second_db, p.volume_db])
	check(first_db < ca.last_contact_db - 20.0, "touch starts at %.1f dB, no fade-in" % first_db)
	check(second_db > first_db, "touch does not ramp up")
	check(is_equal_approx(p.volume_db, ca.last_contact_db), "touch ends at %.1f dB, not at %.1f" % [p.volume_db, ca.last_contact_db])
	await cleanup([car])
