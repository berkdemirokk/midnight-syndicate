extends "res://devtools/capture_scenario.gd"
## Bakes the night street the car paint mirrors, one per district: the real race scene at night, cars hidden, six
## 90-degree views from 1 m above the player's grid slot, folded into an equirect panorama in the paint shader's own
## mapping (u = atan(x, z) / 2pi + 0.5, v = acos(y) / pi). Writes res://assets/vehicles/shared/street_pano_<track>_night.jpg,
## the file race_scene.gd already looks for. Original in-engine render, no outside imagery.
## User args: --tracks=bogaz,galata (default: every Istanbul district without a panorama), --road-fill (the road half
## becomes the street-level colour fading to dark: on Nisantasi the six views lit the road differently, which left
## hard seams; the paint damps that half at night anyway).

const SCENE: String = "res://race/race_scene.tscn"
const CAR_SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const CAR_SPEC: String = "res://vehicles/specs/noctra_sable.tres"
const TRACKS: Dictionary = {
	"bogaz": "res://world/istanbul_bogaz/istanbul_bogaz.tscn",
	"galata": "res://world/istanbul_galata/istanbul_galata.tscn",
	"yildirim": "res://world/istanbul_yildirim/istanbul_yildirim.tscn",
	"dolapdere": "res://world/istanbul_dolapdere/istanbul_dolapdere.tscn",
	"taksim": "res://world/istanbul_taksim/istanbul_taksim.tscn",
	"nisantasi": "res://world/istanbul_nisantasi/istanbul_nisantasi.tscn",
}
const FACE_PX: int = 512
const OUT_W: int = 1024  ## the paint reads it at mip ~2.5, so 1024 x 512 carries all the detail it shows
const OUT_H: int = 512
const EYE_UP_M: float = 1.0
const SETTLE_FRAMES: int = 30
const FACE_FRAMES: int = 4
## +X, -X, +Y, -Y, +Z, -Z with the up vector each view uses
const FACES: Array = [
	[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP],
	[Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.FORWARD],
	[Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP],
]


func run() -> void:
	var keys: PackedStringArray = PackedStringArray(TRACKS.keys())
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tracks="):
			keys = a.trim_prefix("--tracks=").split(",")
	tree.auto_accept_quit = false
	for k: String in keys:
		await _bake(k)


func _bake(key: String) -> void:
	var cfg := RaceConfig.new()
	cfg.use_garage_paint = false
	cfg.autopilot = true
	cfg.laps = 1
	cfg.opponent_count = 0
	cfg.track_scene = String(TRACKS[key])
	cfg.car_scene = CAR_SCENE
	cfg.car_spec_path = CAR_SPEC
	cfg.time_of_day = "night"
	var scene: RaceScene = (load(SCENE) as PackedScene).instantiate() as RaceScene
	scene.config = cfg
	tree.root.add_child(scene)
	await cap.wait_frames(SETTLE_FRAMES)
	if scene.dev_track_used:
		cap.fail("%s: dev track in play, nothing baked" % key)
		scene.queue_free()
		return
	for c: ArcadeCar in scene.cars:
		c.visible = false
	var eye: Vector3 = scene.player.global_position + Vector3.UP * EYE_UP_M
	var vp := SubViewport.new()
	vp.size = Vector2i(FACE_PX, FACE_PX)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.fov = 90.0
	cam.near = 0.1
	cam.far = 2000.0
	vp.add_child(cam)
	tree.root.add_child(vp)
	cam.current = true
	var imgs: Array[Image] = []
	var inv: Array[Basis] = []
	for f: Array in FACES:
		cam.look_at_from_position(eye, eye + (f[0] as Vector3), f[1] as Vector3)
		for i in FACE_FRAMES:
			await RenderingServer.frame_post_draw
		imgs.append(vp.get_texture().get_image())
		inv.append(cam.global_transform.basis.inverse())
	var out := Image.create(OUT_W, OUT_H, false, Image.FORMAT_RGB8)
	for y in OUT_H:
		var th: float = (float(y) + 0.5) / OUT_H * PI
		for x in OUT_W:
			var ph: float = ((float(x) + 0.5) / OUT_W - 0.5) * TAU
			var d := Vector3(sin(ph) * sin(th), cos(th), cos(ph) * sin(th))
			var a := d.abs()
			var fi: int
			if a.x >= a.y and a.x >= a.z:
				fi = 0 if d.x > 0.0 else 1
			elif a.y >= a.z:
				fi = 2 if d.y > 0.0 else 3
			else:
				fi = 4 if d.z > 0.0 else 5
			var l: Vector3 = inv[fi] * d
			var px: int = clampi(int((l.x / -l.z + 1.0) * 0.5 * FACE_PX), 0, FACE_PX - 1)
			var py: int = clampi(int((1.0 - l.y / -l.z) * 0.5 * FACE_PX), 0, FACE_PX - 1)
			out.set_pixel(x, y, imgs[fi].get_pixel(px, py))
	if "--road-fill" in OS.get_cmdline_user_args():
		_road_fill(out)
	var name: String = cfg.track_scene.get_file().get_basename()
	var path: String = "res://assets/vehicles/shared/street_pano_%s_night.jpg" % name
	var err: Error = out.save_jpg(ProjectSettings.globalize_path(path), 0.95)
	print("bake_street_pano: %s eye=%s -> %s (err %d)" % [key, str(eye), path, err])
	if err != OK:
		cap.fail("could not write %s" % path)
	vp.queue_free()
	scene.queue_free()
	await cap.wait_frames(10)


## Below the horizon: the colour just under the horizon, blurred along the row, fading to near black at the nadir.
func _road_fill(out: Image) -> void:
	var h0: int = OUT_H / 2 + 3
	var band: int = 6
	var row := PackedColorArray()
	row.resize(OUT_W)
	for x in OUT_W:
		var c := Color(0, 0, 0)
		for y in range(h0, h0 + band):
			c += out.get_pixel(x, y)
		row[x] = c / float(band)
	var blur: int = 24
	var smooth := PackedColorArray()
	smooth.resize(OUT_W)
	for x in OUT_W:
		var c := Color(0, 0, 0)
		for k in range(-blur, blur + 1):
			c += row[posmod(x + k, OUT_W)]
		smooth[x] = c / float(2 * blur + 1)
	for y in range(h0, OUT_H):
		var k: float = float(y - h0) / float(OUT_H - h0)
		var f: float = pow(1.0 - k, 2.0) * 0.8
		for x in OUT_W:
			var c: Color = smooth[x] * f
			c.a = 1.0
			out.set_pixel(x, y, c)
