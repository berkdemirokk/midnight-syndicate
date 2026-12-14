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


## Low hides the pass: a track's split tone must reach the picture another way (the Bogaz dusk and night lost their cool
## shade on Low until 2026-12-14). It rides in the environment's colour correction there, and nowhere else.
func test_low_preset_carries_the_track_tone_in_the_environment() -> void:
	var prev: String = Settings.get_preset_id()
	var prev_autosave: bool = Settings.autosave
	Settings.autosave = false
	var fx := PostFx.new()
	add(fx)
	await frames(2)
	var env := Environment.new()
	var shadow := Vector3(0.9, 0.95, 1.12)
	var highlight := Vector3(1.0, 1.0, 1.0)
	Settings.set_preset("low")
	fx.set_environment(env)
	check(env.adjustment_color_correction == null, "no track tone: Low leaves the environment alone")
	fx.set_track_tone(shadow, highlight, 0.9)
	check(env.adjustment_enabled, "the table needs adjustments on")
	var tex: Texture2D = env.adjustment_color_correction as Texture2D
	check(tex != null, "Low: the track tone is in the environment")
	if tex != null:
		var img: Image = tex.get_image()
		check(img.get_width() == 256 and img.get_height() == 1, "a 256 x 1 table, got %d x %d" % [img.get_width(), img.get_height()])
		var dark: Color = img.get_pixel(5, 0)  # input 5.5 / 256 = 0.021: all shadow tint
		var x_dark: float = 5.5 / 256.0
		check(absf(dark.r - x_dark * shadow.x) < 0.001 and absf(dark.b - x_dark * shadow.z) < 0.001, "shadows take the shadow tint, got %s" % str(dark))
		check(dark.b > dark.r * 1.2, "the Bogaz night shade is cool (blue %.4f, red %.4f)" % [dark.b, dark.r])
		var bright: Color = img.get_pixel(230, 0)  # input 0.9: all highlight tint
		var x_bright: float = 230.5 / 256.0
		check(absf(bright.r - x_bright) < 0.001 and absf(bright.b - x_bright) < 0.001, "highlights take the highlight tint, got %s" % str(bright))
		var last: float = -1.0
		var rising: bool = true
		for i: int in 256:
			var g: float = img.get_pixel(i, 0).g
			rising = rising and g > last
			last = g
		check(rising, "the table never folds back (no inverted tones)")
	Settings.set_preset("high")
	check(fx.visible and env.adjustment_color_correction == null, "High: the pass carries the tone, the environment is clean (no double tint)")
	Settings.set_preset("low")
	check(env.adjustment_color_correction != null, "back on Low the tone returns")
	var next_env := Environment.new()
	fx.set_environment(next_env)
	check(env.adjustment_color_correction == null and next_env.adjustment_color_correction != null, "a new race environment takes the tone, the old one gives it back")
	fx.clear_track_tone()
	check(next_env.adjustment_color_correction == null, "the track is gone: so is its tone")
	Settings.set_preset(prev)
	Settings.autosave = prev_autosave
	await cleanup([fx])
