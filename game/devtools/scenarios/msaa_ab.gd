extends "res://devtools/capture_scenario.gd"
## MSAA A/B on one frozen race frame (lane F, 2026-12-08, NFS/Asphalt study gap 10). Real race scene, autopilot, 5
## rivals; --at=<s> after GO (default 1) the simulation freezes (Engine.time_scale 0), then the root viewport draws the
## same frame with MSAA off, 2x and 4x: a shot of each, draw calls, primitives and the measured GPU and CPU render time
## (mean of GPU_FRAMES frames). DESKTOP numbers (the machine that runs it), never iPhone numbers.
## Run with --preset=<low|medium|high> -- --phone-profile for the phone detail. --track=taksim (default) --tod=night.
## Shots: msaa_<preset>_<track>_<tod>_<off|2x|4x>. Rows on stdout: "msaa_ab: ROW ...".
## --post: the same frame with screen-space AA off and FXAA instead (MSAA stays at the preset value).

const SCENE: String = "res://race/race_scene.tscn"
const TRACKS: Dictionary = {
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"maslak": "res://world/istanbul_maslak/istanbul_maslak.tscn",
}
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const SETTLE_FRAMES: int = 20
const GPU_FRAMES: int = 90
const WAIT_MAX_S: float = 240.0
const MODES: Array = [["off", Viewport.MSAA_DISABLED], ["2x", Viewport.MSAA_2X], ["4x", Viewport.MSAA_4X]]
const POST_MODES: Array = [["post_off", Viewport.SCREEN_SPACE_AA_DISABLED], ["fxaa", Viewport.SCREEN_SPACE_AA_FXAA]]

var _go_ms: int = 0


func run() -> void:
	var track: String = "taksim"
	var tod: String = "night"
	var at_s: float = 1.0
	var post: bool = false
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--track="):
			track = a.trim_prefix("--track=")
		elif a.begins_with("--tod="):
			tod = a.trim_prefix("--tod=")
		elif a == "--post":
			post = true
		elif a.begins_with("--at="):
			at_s = float(a.trim_prefix("--at="))
	if not TRACKS.has(track):
		cap.fail("msaa_ab: unknown --track=" + track)
		return
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 1
	cfg.opponent_count = 5
	cfg.track_scene = TRACKS[track]
	cfg.time_of_day = tod
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	await cap.wait_frames(SETTLE_FRAMES)
	if scene.dev_track_used or scene.dev_car_used:
		cap.fail("dev track or dev car in use: not the real race")
		return
	tree.auto_accept_quit = false
	scene.race.race_started.connect(func() -> void: _go_ms = Time.get_ticks_msec())
	var t0: int = Time.get_ticks_msec()
	while _go_ms == 0 and (Time.get_ticks_msec() - t0) / 1000.0 < WAIT_MAX_S:
		await cap.wait_frames(1)
	await cap.wait_seconds(at_s)
	Engine.time_scale = 0.0
	scene.hud.visible = false  # the crops look at edges, not the HUD
	var vp: Viewport = tree.root
	var rid: RID = vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var preset: String = Settings.get_preset_id()
	var keep: Viewport.MSAA = vp.msaa_3d
	var keep_post: Viewport.ScreenSpaceAA = vp.screen_space_aa
	print("msaa_ab: preset=%s preset_msaa=%d scale=%.2f size=%s phone_profile=%s adapter=%s" % [preset, keep,
		vp.scaling_3d_scale, str(vp.get_visible_rect().size), GraphicsPreset.is_phone_profile(),
		RenderingServer.get_video_adapter_name()])
	for m: Array in (POST_MODES if post else MODES):
		if post:
			vp.screen_space_aa = m[1]
		else:
			vp.msaa_3d = m[1]
		await cap.wait_frames(SETTLE_FRAMES)
		var gpu: float = 0.0
		var cpu: float = 0.0
		var draws: int = 0
		var prims: int = 0
		var vram: float = 0.0
		for i: int in GPU_FRAMES:
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			prims = maxi(prims, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			vram = maxf(vram, float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1048576.0)
		print("msaa_ab: ROW preset=%s msaa=%s gpu_ms=%.3f cpu_ms=%.3f draws=%d prims=%d vram_mb=%.0f (DESKTOP)" % [
			preset, m[0], gpu / GPU_FRAMES, cpu / GPU_FRAMES, draws, prims, vram])
		await cap.shot("msaa_%s_%s_%s_%s" % [preset, track, tod, m[0]])
	vp.msaa_3d = keep
	vp.screen_space_aa = keep_post
	Engine.time_scale = 1.0
