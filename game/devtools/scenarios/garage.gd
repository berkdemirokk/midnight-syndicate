extends "res://devtools/capture_scenario.gd"
## Garage captures: overview, front, rear34, paint_tab (blue paint applied), upgrades_tab, closeup_wheel at 1920x1080,
## and overview at phone landscape 2556x1179. Runs on a temporary save, so the player's profile is never written.

const GARAGE: String = "res://ui/garage/garage.tscn"
const TEMP_SAVE: String = "user://capture_garage_save.json"
const DESKTOP_W: int = 1920
const DESKTOP_H: int = 1080
const PHONE_W: int = 2556
const PHONE_H: int = 1179
const SETTLE_FRAMES: int = 40
const TRANSITION_S: float = 1.3  ## preset transitions take 0.9 s
const BLUE: Color = Color("0A1A5C")
## Rear wheel close-up. At the golden's pose (yaw 0.5, pitch 4, aimed at the car's centre; golden_match.gd keeps it) the
## rear wing filled the top of the frame and the wheel ran under the collection strip: now more from the side, and
## aimed so the rear wheel nearest the lens sits in the free area, over the golden's "wheel" region
## (evidence/golden/manifest.json, rect 0.5-0.62 x 0.4-0.8).
const CLOSEUP_YAW: float = 1.0
const CLOSEUP_PITCH: float = 6.0
const CLOSEUP_DIST: float = 3.8
const CLOSEUP_WHEEL_AT: Vector2 = Vector2(0.53, 0.5)
const CLOSEUP_AIM_STEPS: int = 6


## Aims the garage camera (its fitted aim shift, under a view name of its own) so the rear wheel nearest the lens sits
## at CLOSEUP_WHEEL_AT. Returns the wheel's final pixel distance from that spot.
func _aim_at_rear_wheel(g: Variant) -> float:
	var cam: Camera3D = g.get_camera()
	var wheels: Array[Node3D] = g.car.get_wheel_nodes()
	var wheel: Node3D = null
	for w: Node3D in wheels:
		if w.name.begins_with("wheel_R") and (wheel == null or cam.global_position.distance_to(w.global_position) < cam.global_position.distance_to(wheel.global_position)):
			wheel = w
	if wheel == null:
		cap.fail("closeup_wheel: no rear wheel node on %s" % g.car_id)
		return INF
	var vp: Vector2 = g.get_viewport().get_visible_rect().size
	var want: Vector2 = vp * CLOSEUP_WHEEL_AT
	var per_px: float = 2.0 * tan(deg_to_rad(cam.fov) * 0.5) / vp.y
	var sh: Vector2 = Vector2.ZERO
	var off: Vector2 = Vector2.ZERO
	var f: float = (vp.y * 0.5) / tan(deg_to_rad(cam.fov) * 0.5)
	for _i: int in CLOSEUP_AIM_STEPS:
		# Projected through the pose the garage will use (its own _pose_xform), not the Camera3D: unproject_position read
		# the camera's last drawn transform, so the solve never saw its own correction.
		var p: Vector3 = g._pose_xform(g.orbit.yaw, g.orbit.pitch, g.orbit.dist, sh).affine_inverse() * wheel.global_position
		var px: Vector2 = vp * 0.5 + Vector2(p.x, -p.y) * (f / maxf(-p.z, 0.01))
		off = px - want
		sh += Vector2(off.x, -off.y) * per_px
	g._view = "closeup_wheel"
	g._view_shift["closeup_wheel"] = sh
	g._shift = sh
	return off.length()


func run() -> void:
	var old_path: String = GameState.save_path
	var old_profile: Dictionary = GameState.profile.duplicate(true)
	GameState.open_profile(TEMP_SAVE)
	GameState.reset_profile()
	# mid-career wallet: level 4 like the city map test profile; REP and cash are picked so Voile R shows a price (a fresh profile showed REP 0 / $5 000)
	GameState.profile["xp"] = GameState.xp_for_level(4)
	GameState.add_rep(600)
	GameState.add_cash(13000)
	# one tyre level, as a mid-career player has: the first-upgrade guide (upgrades page, lit BUY) stays off, so the
	# frames open on the paint page like the 11-29 goldens (the guide has its own capture in ui_d1_sweep)
	GameState.upgrade(GameState.get_selected_car(), "tires")
	cap.set_size(DESKTOP_W, DESKTOP_H)
	var g: Variant = await cap.load_scene(GARAGE)
	await cap.wait_frames(SETTLE_FRAMES)
	g.orbit.touch()
	await cap.shot("overview")

	g.go_view("front")
	await cap.wait_seconds(TRANSITION_S)
	g.orbit.touch()
	await cap.shot("front")

	g.go_view("rear34")
	await cap.wait_seconds(TRANSITION_S)
	g.orbit.touch()
	await cap.shot("rear34")

	g.go_view("overview")
	await cap.wait_seconds(TRANSITION_S)
	g.commit_paint(BLUE)
	g.get_hud().set_active_page("paint")
	await cap.wait_frames(SETTLE_FRAMES)
	g.orbit.touch()
	await cap.shot("paint_tab")

	g.get_hud().set_active_page("upgrades")
	await cap.wait_frames(SETTLE_FRAMES)
	g.orbit.touch()
	await cap.shot("upgrades_tab")

	g.get_hud().set_active_page("rims")
	await cap.wait_frames(SETTLE_FRAMES)
	g.orbit.touch()
	await cap.shot("rims_tab")

	g.get_hud().set_active_page("paint")
	g.orbit.set_pose(CLOSEUP_YAW, CLOSEUP_PITCH, CLOSEUP_DIST)
	await cap.wait_frames(SETTLE_FRAMES)
	g.orbit.touch()
	print("CLOSEUP wheel off %.1f px" % _aim_at_rear_wheel(g))
	await cap.wait_frames(2)
	await cap.shot("closeup_wheel")
	g._view = "overview"

	MSTheme.set_phone(true)  # the phone layout is built at load: reload the scene so the HUD and framing really are the phone ones
	cap.set_size(PHONE_W, PHONE_H)
	g = await cap.load_scene(GARAGE)
	await cap.wait_frames(SETTLE_FRAMES)
	g.go_view("overview")
	await cap.wait_seconds(TRANSITION_S)
	g.orbit.touch()
	await cap.wait_frames(SETTLE_FRAMES)
	await cap.shot("overview_%dx%d" % [PHONE_W, PHONE_H])

	MSTheme.set_phone(false)
	GameState.save_path = old_path
	GameState.profile = old_profile
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(TEMP_SAVE + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE + suffix))
