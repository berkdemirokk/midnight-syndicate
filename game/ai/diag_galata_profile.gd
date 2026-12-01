extends SceneTree
## Diagnostic (not a test): curvature and target speed of Galata every 10 m around the start line.
## godot --headless --path game -s res://ai/diag_galata_profile.gd -- --len=400


func _initialize() -> void:
	call_deferred("_start")


func _start() -> void:
	var len_m: float = 400.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--len="):
			len_m = float(a.trim_prefix("--len="))
	var track: Track = (load("res://world/istanbul_galata/istanbul_galata.tscn") as PackedScene).instantiate() as Track
	root.add_child(track)
	await process_frame
	var s0: float = track.finish_offset_m
	var d: float = -40.0
	while d <= len_m:
		var s: float = s0 + d
		print("PROFILE d=%4.0f s=%6.1f curv=%.4f target_kmh=%5.1f" % [d, s, track.get_curvature(s), track.get_target_speed(s) * 3.6])
		d += 10.0
	quit(0)
