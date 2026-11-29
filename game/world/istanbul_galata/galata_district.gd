class_name GalataDistrict
extends RefCounted
## Scenery of the Karakoy - Galata track beyond what CityBuilder places: the far shore, ferry and water lights across
## the strait (FarScenery without its bridge: this quay looks at open water), the tower on its square, the photo-fronted
## rows with 3D shop fronts, and the race-day dressing. RaceScene calls dress() for a track scene with TRACK_KEY.

const TRACK_KEY: String = "istanbul_galata"


static func dress(world: Node, track: Track, time_of_day_id: String, night: bool) -> void:
	var far := FarScenery.new()
	far.name = "FarScenery"
	far.with_bridge = false
	world.add_child(far)
	far.setup(track, time_of_day_id)
	var tower := GalataTower.new()
	tower.name = "Landmarks"
	world.add_child(tower)
	tower.setup(track)
	tower.set_night(1.0 if night else (0.6 if time_of_day_id == "sunset" else 0.0))
	var rows := PhotoFronts.new()
	rows.name = "StreetFronts"
	world.add_child(rows)
	rows.setup(track, time_of_day_id)
	if Settings.get_preset_id() != "low":
		var dressing := EventDressing.new()
		dressing.name = "EventDressing"
		world.add_child(dressing)
		dressing.setup(track, time_of_day_id)
