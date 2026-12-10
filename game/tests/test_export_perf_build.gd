extends "res://tests/test_case.gd"
## Device-test feature "perf_build" (lane F, 2026-12-08): build-ios.yml adds it to the iOS preset only for ios-perf-N
## builds. The preset in the repo is the App Store build, so it must carry no custom feature. With the feature, free
## race opens every track (core/free_race.gd open_all).

const PRESET_PATH: String = "res://export_presets.cfg"
const FREE: GDScript = preload("res://core/free_race.gd")


## A store where nothing is unlocked.
class Closed:
	func is_event_unlocked(_id: String) -> bool:
		return false


func test_release_ios_preset_has_no_device_test_feature() -> void:
	var text: String = FileAccess.get_file_as_string(PRESET_PATH)
	var at: int = text.find("name=\"iOS\"")
	check(at > 0, "no iOS preset found")
	var end: int = text.find("[preset.", at)
	var sec: String = text.substr(at, end - at if end > 0 else -1)
	check(sec.contains("custom_features=\"\""), "the iOS preset in the repo has empty custom_features")
	for tag: String in [FREE.PERF_FEATURE, "testflight"]:
		check(not text.contains(tag), "export_presets.cfg never names '%s'" % tag)


func test_open_all_lists_every_track_and_only_then() -> void:
	var store := Closed.new()
	var free: GDScript = FREE  # a const script cannot take assignments; a variable can
	var was: bool = free.open_all
	free.open_all = false
	check(FREE.available_tracks(store).is_empty(), "nothing unlocked, no track")
	free.open_all = true
	var tracks: Array[String] = FREE.available_tracks(store)
	check(tracks.has("taksim") and tracks.has("nisantasi") and tracks.has("bogaz"), "perf_build opens Taksim, Nisantasi and Bogaz, got %s" % str(tracks))
	check(FREE.build(store, "taksim", "night", false, 3) != null, "a Taksim night free race builds")
	free.open_all = was
	check(not OS.has_feature(FREE.PERF_FEATURE), "tests run without perf_build")
