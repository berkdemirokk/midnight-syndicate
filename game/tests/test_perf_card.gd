extends "res://tests/test_case.gd"
## Perf card: ring buffer cap, p95 order, running mean after the ring wraps, numeric fields after 120 frames, the
## settings gate, and the first-use warm-up (nodes added at once, all freed after its frames).

const WARM: GDScript = preload("res://core/pipeline_warmup.gd")


## The store build's main menu names its build number and nothing else; commit, branch and run are for test builds.
func test_store_version_line_has_no_commit() -> void:
	var tag: String = "8f5352a5 rc/v1.0-final-production run 45"
	check(BuildInfo.suffix(tag, false) == " (45)", "store: got '%s'" % BuildInfo.suffix(tag, false))
	check(BuildInfo.suffix(tag, true).ends_with(tag), "test build: the whole stamp")
	check(BuildInfo.suffix("", false) == "" and BuildInfo.suffix("", true) == "", "no stamp, no text")


func test_ring_buffer_caps_at_36000() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in 36005:
		c.record(16.0 + float(i % 3))
	check(c.sample_count() == 36000, "ring caps at 36000, got %d" % c.sample_count())
	check_range(c.stats().mean_ms, 16.0, 17.0, "mean ms of a 16-18 ms ring")
	c.free()


func test_running_mean_is_exact_after_the_ring_wraps() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in PerfCard.RING_CAP:
		c.record(10.0)
	for i: int in PerfCard.RING_CAP / 2:
		c.record(4.0)  # overwrites the oldest half: 18000 x 4 and 18000 x 10 remain
	check_range(c.stats().mean_ms, 6.999, 7.001, "running mean after the wrap is 7.0")
	# Histogram drops the overwritten slots too: half the ring is 10 ms, so p95/p99 are 10, not a stale bucket.
	check(is_equal_approx(float(c.stats().p99_ms), 10.0), "p99 after the wrap is 10, got %s" % str(c.stats().p99_ms))
	for i: int in PerfCard.RING_CAP:
		c.record(4.0)
	check(is_equal_approx(float(c.stats().p99_ms), 4.0), "p99 after a full overwrite is 4, got %s" % str(c.stats().p99_ms))
	c.free()


func test_p95_picks_the_95th_sample() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in range(1, 101):
		c.record(float(i))
	check(is_equal_approx(float(c.stats().p95_ms), 95.0), "p95 of 1..100 is 95, got %s" % str(c.stats().p95_ms))
	c.free()


func test_p50_picks_the_median_sample() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in range(1, 101):
		c.record(float(i))
	check(is_equal_approx(float(c.stats().p50_ms), 50.0), "p50 of 1..100 is 50, got %s" % str(c.stats().p50_ms))
	c.free()


func test_card_fields_are_numbers_after_120_frames() -> void:
	var c: PerfCard = PerfCard.new()
	add(c)
	c.reset()
	await frames(130)
	var s: Dictionary = c.stats()
	check(int(s.frames) >= 120, "frames counted: %s" % str(s.frames))
	for key: String in ["mean_ms", "p95_ms", "minutes"]:
		check(typeof(s[key]) == TYPE_FLOAT and not is_nan(float(s[key])), "%s is a number" % key)
	for key: String in ["draws", "draw_min", "draw_peak", "prims"]:
		check(typeof(s[key]) == TYPE_INT, "%s is an int" % key)
	check(float(s.mean_ms) > 0.0, "frame time recorded")
	check(c._label.text != "", "card text filled after the refresh")
	await cleanup([c])


func test_card_is_off_by_default_and_only_allowed_in_test_builds() -> void:
	var s: Node = load("res://core/settings.gd").new()
	check(not s.perf_card, "perf card is off by default in every build")
	s.free()
	check(Settings.perf_card_allowed() == (OS.has_feature("testflight") or OS.is_debug_build()), "allowed only in device-test or debug builds")


func test_card_never_created_headless() -> void:
	# Headless-only by design: the suite runs headless, and the DisplayServer guard in begin_session is what keeps
	# captures and tests free of the card. A windowed run skips this check rather than creating a card in the tree.
	if DisplayServer.get_name() != "headless":
		return
	var before: int = tree.root.get_child_count()
	var was_on: bool = Settings.perf_card
	Settings.perf_card = true
	PerfCard.begin_session(tree)
	Settings.perf_card = was_on
	check(tree.root.get_child_count() == before, "headless run adds no card to root, even with the setting on")


func test_warmup_adds_nodes_then_frees_them() -> void:
	var host := Node.new()
	add(host)
	WARM.run(host)  # runs synchronously up to its first await, so the nodes exist right after the call
	check(host.get_child_count() > 0, "warm-up adds its nodes at once, got %d" % host.get_child_count())
	await frames(WARM.FRAMES + 2)
	check(host.get_child_count() == 0, "warm-up left %d node(s)" % host.get_child_count())
	await cleanup([host])


func test_p99_picks_the_99th_sample() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in range(1, 101):
		c.record(float(i))
	check(is_equal_approx(float(c.stats().p99_ms), 99.0), "p99 of 1..100 is 99, got %s" % str(c.stats().p99_ms))
	c.free()


func test_slow_share_counts_frames_over_20_ms() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in 97:
		c.record(16.0)
	for i: int in 3:
		c.record(25.0)
	c.record(20.0)  # exactly 20 ms is not over the line
	check_range(c.stats().slow_share, 3.0 / 101.0 - 0.0001, 3.0 / 101.0 + 0.0001, "3 of 101 frames over 20 ms")
	c.free()


func test_longest_frame_counts_only_after_go() -> void:
	var c: PerfCard = PerfCard.new()
	c.record(400.0)  # loading
	c.on_countdown(3)
	c.record(150.0)  # countdown
	c.on_countdown(0)
	c.record(16.0)
	c.record(48.0)
	check(is_equal_approx(float(c.stats().max_after_go_ms), 48.0), "max after GO 48 ms, got %s" % str(c.stats().max_after_go_ms))
	c.on_countdown(3)  # retry: the countdown frames are out again
	c.record(300.0)
	check(is_equal_approx(float(c.stats().max_after_go_ms), 48.0), "retry countdown frame not counted")
	c.free()


func test_minute_averages_from_frame_time() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in 3600:
		c.record(1000.0 / 60.0)  # one minute at 60 fps
	for i: int in 1500:
		c.record(40.0)  # one minute at 25 fps
	var s: Dictionary = c.stats()
	var mins: PackedFloat32Array = s.minute_fps
	check(mins.size() == 2, "two full minutes, got %d" % mins.size())
	check_range(s.first_minute_fps, 59.9, 60.1, "first minute 60 fps")
	check_range(s.last_minute_fps, 24.9, 25.1, "last minute 25 fps")
	check(PerfCard.card_text(s).contains("drift -35.0 fps"), "card shows the fps drift as the heat proxy")
	c.free()


func test_verdict_follows_the_pass_line() -> void:
	var base: Dictionary = {"slow_share": 0.01, "max_after_go_ms": 60.0, "mem_warnings": 0, "minute20_fps": 58.0}
	var mins := PackedFloat32Array()
	mins.resize(20)
	mins.fill(58.0)
	var s: Dictionary = base.merged({"minute_fps": mins})
	check(PerfCard.verdict(s) == "PASS", "20 good minutes pass, got %s" % PerfCard.verdict(s))
	check(PerfCard.verdict(base.merged({"minute_fps": PackedFloat32Array([58.0])})).begins_with("wait"), "one minute waits")
	check(PerfCard.verdict(s.merged({"slow_share": 0.031}, true)) == "MISS >20ms", "3.1 % slow frames miss")
	check(PerfCard.verdict(s.merged({"max_after_go_ms": 101.0}, true)) == "MISS hitch", "101 ms after GO misses")
	check(PerfCard.verdict(s.merged({"mem_warnings": 1}, true)) == "MISS memwarn", "a memory warning misses")
	check(PerfCard.verdict(s.merged({"minute20_fps": 54.9}, true)) == "MISS min20", "54.9 fps at minute 20 misses")


func test_memory_warning_is_counted() -> void:
	var c: PerfCard = PerfCard.new()
	c.notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	check(int(c.stats().mem_warnings) == 1, "one memory warning counted")
	c.free()


func test_card_text_names_preset_percentiles_memory_and_thermal() -> void:
	var c: PerfCard = PerfCard.new()
	for i: int in range(1, 101):
		c.record(float(i))
	var t: String = PerfCard.card_text(c.stats())
	for part: String in ["PERF " + Settings.get_preset_id(), "p50", "p95", "p99", ">20ms", "max after GO", "mem ", "vram ",
			"mem warnings 0", "thermal n/a", "step 0", "min20", OS.get_name(), "gpu ", "msaa ", "mirror off", "lightmaps 0", "dev build"]:  # no build_info.txt outside a CI export
		check(t.contains(part), "card text shows '%s'" % part)
	check(t.split("\n").size() == 6, "six lines")
	tree.root.add_child(c)
	c._observe_heat(ThermalGuard.THERMAL_SERIOUS)
	c.reset()
	c._observe_heat(ThermalGuard.THERMAL_FAIR)
	check(PerfCard.card_text(c.stats()).contains("thermal fair peak serious"), "retain peak between races")
	c._observe_heat(ThermalGuard.THERMAL_UNKNOWN)
	check(PerfCard.card_text(c.stats()).contains("thermal n/a peak serious"), "missing reading cannot imply cooling")
	c.free()


func test_lightmap_usage_counts_layers() -> void:
	var root := Node3D.new()
	var lm := LightmapGI.new()
	root.add_child(lm)
	var img := Image.create_empty(64, 32, false, Image.FORMAT_RGBAH)  # 64 x 32 x 8 bytes = 16 KiB per layer
	var arr := Texture2DArray.new()
	arr.create_from_images([img, img, img])
	var data := LightmapGIData.new()
	data.set("lightmap_textures", [arr])
	lm.light_data = data
	var u: Vector2 = PerfCard.lightmap_usage(root)
	check(int(u.x) == 1, "one LightmapGI, got %d" % int(u.x))
	check_range(u.y, 0.0468, 0.0470, "3 layers x 16 KiB = 0.0469 MB")
	var empty := Node3D.new()
	check(PerfCard.lightmap_usage(empty) == Vector2.ZERO, "no lightmap, no memory")
	empty.free()
	root.free()


func test_mirror_line_reads_off_without_a_race() -> void:
	var c: PerfCard = PerfCard.new()
	add(c)
	c.reset()
	await frames(2)
	c._sample_mirror()
	check(c._mirror_line == "mirror off", "no race scene: mirror off, got %s" % c._mirror_line)
	check(float(c.stats().gpu_ms) >= 0.0, "gpu ms is a number")
	await cleanup([c])
