extends "res://devtools/capture_scenario.gd"
## One clip of the store preview video: a real race (autopilot player, mixed catalog rivals) from GO for --seconds.
## The frames are written by the engine's movie writer, so the clip is frame-exact whatever the machine speed:
##   godot --path game --resolution 1920x1080 --position 20000,0 --fixed-fps 30 --write-movie <dir>/f.png
##         res://devtools/capture_boot.tscn -- --capture=preview_clip --track=bogaz --tod=sunset --seconds=13
## The scenario prints "PREVIEW_CLIP first=<n> last=<n>": the movie frame numbers of the clip (the frames before
## them are loading, grid and countdown). docs/release/preview/README.md has the ffmpeg command.

const RACE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
	"city": "res://world/city_01/city_01.tscn",
}
const GUARD_FRAMES: int = 3600


func run() -> void:
	var track_key: String = "bogaz"
	var tod: String = "sunset"
	var seconds: float = 13.0
	var lead_s: float = 0.0  ## seconds after GO before the clip starts
	var fps: float = 30.0  ## the --fixed-fps of the run
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			track_key = a.trim_prefix("--track=")
		elif a.begins_with("--tod="):
			tod = a.trim_prefix("--tod=")
		elif a.begins_with("--seconds="):
			seconds = a.trim_prefix("--seconds=").to_float()
		elif a.begins_with("--lead="):
			lead_s = a.trim_prefix("--lead=").to_float()
		elif a.begins_with("--fps="):
			fps = a.trim_prefix("--fps=").to_float()
	if not TRACKS.has(track_key):
		cap.fail("preview_clip: unknown --track=" + track_key)
		return
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 2
	cfg.opponent_count = 5
	cfg.track_scene = TRACKS[track_key]
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = tod
	cfg.rival_mix = true
	var scene: RaceScene = (load(RACE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	var waited: int = 0
	while waited < GUARD_FRAMES and (scene.race == null or scene.race.state != RaceManager.State.RACING):
		await cap.wait_frames(1)
		waited += 1
	if scene.race == null or scene.race.state != RaceManager.State.RACING:
		cap.fail("preview_clip: the race never started")
		return
	await cap.wait_frames(int(lead_s * fps))
	var first: int = Engine.get_frames_drawn()
	await cap.wait_frames(int(seconds * fps))
	print("PREVIEW_CLIP first=%d last=%d track=%s tod=%s" % [first, Engine.get_frames_drawn(), track_key, tod])
	# Verify a real frame after marking the clip so the image probe stays outside the edit.
	await cap.shot("preview_end")
	scene.queue_free()
	await cap.wait_frames(3)
