class_name MemoryRelief
extends RefCounted
## Gap audit row 3: what the game frees on the OS memory warning (iOS sends it shortly before it kills the app).
## Only things that rebuild on demand are dropped. Router (an autoload, so always in the tree) calls on_memory_warning();
## the garage drops its own off-screen thumbnails (GarageHud._notification). The perf card still counts the warnings.
##
## In a race the car and traffic caches stay: live cars share those meshes, so clearing them frees nothing and a car
## built later (retry) would make a second copy. Outside a race nothing references them, so they go.

static var warnings_handled: int = 0  ## read by tests and the perf card follow-up
static var last_report: Dictionary = {}  ## what the last warning freed: {preload: bool, wheel: int, merge: int, traffic: int, in_race: bool}


static func on_memory_warning(tree: SceneTree) -> Dictionary:
	warnings_handled += 1
	var in_race: bool = tree != null and tree.root != null and not tree.root.find_children("*", "RaceScene", true, false).is_empty()
	var rep: Dictionary = {"preload": RaceScene.preloaded_track != null, "wheel": 0, "merge": 0, "traffic": 0, "in_race": in_race}
	RaceScene.release_preloaded_track()
	RimPreview._cache.clear()
	if not in_race:
		rep["wheel"] = CarWheelBatch._cache.size()
		rep["merge"] = CarDrawMerge._cache.size()
		rep["traffic"] = TrafficModels._cache.size()
		CarWheelBatch.clear_cache()
		CarDrawMerge._cache.clear()
		TrafficModels._cache.clear()
		# Active players own their streams. Drop idle audio only outside races to avoid mid-lap loads.
		AudioLib._cache.clear()
		CarMaterials.clear_cache()  # kept between races (RaceScene.release_after_race); low memory is the reason to drop it
	last_report = rep
	push_warning("MemoryRelief: OS memory warning %d, freed %s" % [warnings_handled, str(rep)])
	return rep
