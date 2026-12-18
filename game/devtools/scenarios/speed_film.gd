extends "res://devtools/scenarios/speed_ladder.gd"
## A film, not stills: the car drives the same stretch of road from the same start point for SECONDS at each speed (60, 120 and
## 200 km/h, then 200 with nitro), HUD off, with the near chase as the player has it. Options of speed_ladder.gd.
## Record it with the engine's movie writer (--fixed-fps 60 --write-movie <file>.avi). The log names the first movie frame of
## every pass ("speed_film: 120 km/h nitro false frame 1234"), so ffmpeg can put the passes side by side.

const SECONDS: float = 5.0
const SETTLE_FRAMES: int = 20  ## the road streak and the dust ease in before the pass counts
const START_BEFORE_M: float = 110.0  ## the start point, before the spot speed_ladder photographs


func _pass(scene: RaceScene, at: float, kmh: float, nitro: bool, pre: String) -> void:
	_put_on_line(scene, at - START_BEFORE_M - kmh / 3.6 * SETTLE_FRAMES / 60.0, kmh, nitro)
	await cap.wait_frames(SETTLE_FRAMES)
	print("speed_film: %.0f km/h nitro %s frame %d at %.1f m" % [_car.speed_kmh, _car.nitro_active, Engine.get_process_frames(),
		scene.track.get_progress(_car.global_position)])
	await cap.wait_frames(int(SECONDS * 60.0))
	await cap.shot("film_%s_%03d%s" % [pre, int(kmh), "_nitro" if nitro else ""])
	print("speed_film: end fov %.1f at %.1f m" % [scene.camera.fov, scene.track.get_progress(_car.global_position)])
