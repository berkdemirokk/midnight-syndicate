extends "res://tests/test_case.gd"
## City sound (WorldAudio): the bed follows the place, the hum follows the car's speed and distance, the world files load.


func test_bosphorus_gets_the_water_bed() -> void:
	check(WorldAudio.bed_for_hint("Track res://world/istanbul_bogaz/istanbul_bogaz.tscn") == WorldAudio.BED_WATER, "Bosphorus road without the water bed")
	check(WorldAudio.bed_for_hint("Track res://world/istanbul_taksim/istanbul_taksim.tscn") == WorldAudio.BED_STREET, "a city street with the water bed")


func test_hum_pitch_and_distance() -> void:
	check(is_equal_approx(WorldAudio.hum_pitch(0.0), WorldAudio.HUM_PITCH_LOW), "standing hum pitch")
	check(is_equal_approx(WorldAudio.hum_pitch(40.0), WorldAudio.HUM_PITCH_HIGH), "hum pitch is not capped at the top")
	check(WorldAudio.hum_pitch(12.0) > WorldAudio.hum_pitch(6.0), "hum pitch does not rise with speed")
	check(is_equal_approx(WorldAudio.hum_distance_gain(10.0), 1.0), "hum not at full level close by")
	check(is_equal_approx(WorldAudio.hum_distance_gain(WorldAudio.HUM_FAR_M), 0.0), "hum not silent at its far limit")


func test_voices_by_preset() -> void:
	for preset: String in ["low", "medium", "high"]:
		check(2 + WorldAudio.hum_voices_for_preset(preset, true) == 1 + WorldAudio.hum_voices_for_preset(preset), "Galata preserves voice budget on " + preset)
	check(1 + WorldAudio.hum_voices_for_preset("medium") + WorldAudio.HORN_VOICES <= 6, "more than 6 world voices on Balanced")
	check(WorldAudio.hum_voices_for_preset("low") < WorldAudio.hum_voices_for_preset("high"), "Low has as many hum voices as High")


func test_world_files_load() -> void:
	for id: StringName in [WorldAudio.BED_WATER, WorldAudio.BED_STREET, WorldAudio.HUM, WorldAudio.HORN]:
		check(AudioLib.get_stream(id) != null, "world sound %s does not load" % id)


func test_galata_water_fades_between_the_quay_and_the_bank_street() -> void:
	check(WorldAudio.galata_water_mix(150.0) == 0.0, "starting grid has street ambience")
	check(WorldAudio.galata_water_mix(312.0) == 1.0, "quay has water ambience")
	check(is_equal_approx(WorldAudio.galata_water_mix(272.5), 0.5), "equal power at the midpoint")
	check(WorldAudio.galata_water_mix(230.0) == 0.0, "water fades before the bank street")
