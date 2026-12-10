extends "res://tests/test_case.gd"
## PostFx: speed blur mapping, per-hour grade and the Low preset switch.


func test_blur_mapping_and_low_preset() -> void:
	# Nitro-only blur (speed-feel lane 2026-12-09): no blur without nitro at any speed (the 2026-11-30 speed blur ban stands).
	check(PostFx.blur_for(60.0, false) == 0.0, "no blur at city speed")
	check(PostFx.blur_for(300.0, false) == 0.0, "no speed blur at top speed without nitro")
	check(PostFx.blur_for(200.0, true) > 0.4, "nitro blurs at speed")
	check(PostFx.blur_for(20.0, true) < PostFx.blur_for(200.0, true), "a boost from a crawl blurs less")
	check(PostFx.blur_for(200.0, true, true) < PostFx.blur_for(200.0, true), "Steady style halves the nitro blur")
	var prev: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	var fx := PostFx.new()
	add(fx)
	await frames(2)
	Settings.set_preset("low")
	check(not fx.visible, "PostFx must be off on Low")
	Settings.set_preset("high")
	check(fx.visible, "PostFx must be on on High")
	fx.set_time_of_day("night")
	fx.set_speed(300.0, false)
	await frames(60)
	check(fx.get_blur() == 0.0, "speed blur must stay off on High without nitro, got %.2f" % fx.get_blur())
	fx.set_speed(300.0, true)
	await frames(60)
	check(fx.get_blur() > 0.3, "nitro blur on High, got %.2f" % fx.get_blur())
	Settings.set_preset("medium")
	check(PostFx.blur_taps_for("medium", "high") > 0 and PostFx.blur_taps_for("medium", "high") <= 3, "Medium: at most 3 taps")
	fx.set_speed(300.0, false)
	await frames(90)
	check(fx.get_blur() < 0.02, "the blur eases out after nitro, got %.3f" % fx.get_blur())
	Settings.set_preset(prev)
	Settings.autosave = prev_autosave
	await cleanup([fx])
