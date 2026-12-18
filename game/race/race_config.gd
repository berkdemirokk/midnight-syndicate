class_name RaceConfig
extends Resource
## Race setup read by race_scene.gd. Tunables for a race live here, not in code.
## The player starts mid-grid in a race (player_grid_slot), else on the last slot. Driver names are fictional.

@export var track_scene: String = "res://world/city_01/city_01.tscn"  ## missing file = development circuit
@export var car_scene: String = "res://vehicles/noctra_sable/noctra_sable.tscn"  ## missing file = dev mule
@export var car_spec_path: String = "res://vehicles/specs/noctra_sable.tres"
@export_range(1, 10) var laps: int = 3
@export_range(0, 7) var opponent_count: int = 5  ## the grid has 8 slots
@export var opponent_skills: PackedFloat32Array = PackedFloat32Array([0.93, 0.91, 0.89, 0.87, 0.85, 0.83, 0.81])
@export var opponent_names: PackedStringArray = PackedStringArray(["Kade Vorne", "Mira Halloway", "Dex Ormond", "Ilse Crane", "Tomas Vey", "Runa Sable", "Pell Adair"])
## Saturated mid-value paints that read under the night car fill light. All distinct; the player keeps candy red.
@export var opponent_paints: PackedColorArray = PackedColorArray([Color("#1F5BFF"), Color("#FF6A13"), Color("#7BE000"), Color("#E8ECF2"), Color("#8A3BFF"), Color("#F2C200"), Color("#12B5A5")])
@export var player_name: String = "Nova Rike"  ## the default; race_scene uses the profile's driver name instead
@export var boss_rival_key: String = ""  ## i18n key of the boss rival's name (boss races): grid seat 0
@export var player_paint: Color = Color("#8E0F1E")  ## candy red (car brief); used when the profile has no saved paint
## true: the player car wears the paint saved in the garage (GameState), false: always player_paint.
@export var use_garage_paint: bool = true
@export var autopilot: bool = false  ## the player car is driven by an AIDriver (tests and captures)
@export_range(0.8, 1.0) var autopilot_skill: float = 0.97
@export var time_of_day: String = "night"  ## "day", "sunset" or "night" (TimeOfDay presets); unknown values race at night
@export var weather: String = ""  ## "wet" or "dry" overrides the hour's own rain; "" keeps the preset (night rains, day and sunset do not)
@export var event_id: String = "dev_circuit"  ## key for GameState.record_result
@export_range(0.1, 1.0, 0.01) var reflection_fraction_high: float = 0.5  ## wet road mirror size, High preset (0.4 showed stepped texel blocks on Taksim; 0.5 is ~1.56x mirror pixels, not measured on iPhone)
@export_range(0.5, 16.0, 0.1) var reflection_mesh_lod_threshold_high: float = 8.0 ## mirror mesh LOD error in pixels, High preset (Bogaz night: 25k primitives fewer than 1 px, no visible change in the blurred reflection)
@export_range(20.0, 400.0, 1.0) var reflection_max_distance_m: float = 60.0 ## mirror far clip, High preset (100 m put the replay orbit at 470k primitives)
@export_range(20.0, 400.0, 1.0) var reflection_max_distance_phone_m: float = 50.0 ## mirror far clip on the phone profile (Bogaz High launch at 450k with 60 m, fx/perf; the desktop profile keeps reflection_max_distance_m)
@export_range(5.0, 60.0, 0.5) var rival_lod1_start_m: float = 6.0 ## rival cars drop from LOD0 to LOD1 here (18 m put 513k primitives in the replay orbit) (the player keeps CarLod's default)
@export_range(10.0, 120.0, 0.5) var rival_lod2_start_m: float = 20.0 ## rivals drop to LOD2 here (CarLod default 70): 28k -> 7k triangles each; 35 m kept three grid rivals on LOD1 at the race start (High launch peaks 477-735k, gpu_verify 20261202_001304)
## Phone Medium (20 m until 2026-12-14): the rival the player chases lost its stripes, wing and rims while still about 80 px
## wide; at 32 m it is about 50 px. High keeps 20 m: its road mirror draws the cars again (the launch peaks above).
@export_range(10.0, 120.0, 0.5) var rival_lod2_start_medium_m: float = 32.0
## Medium and High off the phone profile (GraphicsPreset.is_phone_profile): rivals keep LOD1 to here. At 20 m the grid
## rivals ahead started on LOD2, whose wheels have no rim surface on 29 of the 39 car files; LOD1 is about 21k triangles more per rival.
@export_range(10.0, 120.0, 0.5) var rival_lod2_start_desktop_m: float = 50.0
## Low preset only: rivals switch earlier (LOD1 is 14 draws per car, LOD2 8), the Low budget is 250 draws.
## Rivals never draw LOD0 on Low (CarLod.min_lod = 1), so rival_lod1_start_low_m only ends the hidden LOD0 range.
@export_range(3.0, 60.0, 0.5) var rival_lod1_start_low_m: float = 6.0
@export_range(5.0, 120.0, 0.5) var rival_lod2_start_low_m: float = 12.0 ## 16 m kept the grid rival 12.8 m ahead on LOD1 (24k) and city Low at 240k primitives
@export_range(10.0, 200.0, 0.5) var rival_lod3_start_low_m: float = 28.0 ## Low: rivals take LOD3 (about 2k triangles, 3 materials) here instead of 140 m: LOD2 is 7k and 8+ draws (Bogaz/Taksim Low launch at 277-285 draws, fx/perf)
## Phone profile, Medium/High: rivals take LOD3 (about 2k triangles, 3 materials) here instead of CarLod's 140 m. LOD2 is
## 7k triangles and 8+ draws; a rival 60 m ahead of the chase camera is about 40 px wide on a 2556 px iPhone screen.
@export_range(10.0, 200.0, 0.5) var rival_lod3_start_phone_m: float = 60.0
@export_range(0.1, 1.0, 0.01) var reflection_fraction_medium: float = 0.2  ## unused: Medium has no mirror since 2026-11-24 (draw-call budget); kept for a future Medium+ preset
@export_range(0.0, 4.0, 0.01) var car_fill_energy: float = 1.0 ## fill light on the car layer only, see RaceScene.CAR_FILL_LAYER
@export var car_fill_color: Color = Color(0.82, 0.9, 1.0)
@export_range(1.0, 60.0, 0.5) var car_fill_range_m: float = 25.0
## Warm rim from behind the car toward the camera, car layer only: edges of the body catch it, so the paint colour
## still reads when the violet sky and the cool fill dominate the reflections.
@export_range(0.0, 4.0, 0.01) var car_rim_energy: float = 0.5
@export var car_rim_color: Color = Color(1.0, 0.86, 0.78)
@export_range(0.0, 80.0, 1.0) var car_rim_elevation_deg: float = 28.0
@export var traffic_enabled: bool = false  ## ambient civilian traffic (TrafficSystem); career events switch it on
@export var rival_mix: bool = false  ## rivals drive a mix of the available car models (CarCatalog), else the player's model
@export var rival_class: String = ""  ## with rival_mix: only rival models of this catalog class ("street", ...); empty = every rival model
@export var force_nitro_above_kmh: float = -1.0  ## capture only: autopilot nitro gate opens above this speed; 0 or less = off
@export var net_hold_grid: bool = false  ## online race (net/): the grid waits for the server start message; no AI opponents are spawned
@export var tutorial: bool = false  ## "How to play" replay of the first race: the coach runs, nothing is recorded or paid (GameState untouched)
@export var pursuit: bool = false  ## police pursuit (race/pursuit/PursuitMode); only with PursuitMode.ENABLED, normal races never add it
const MODE_RACE: String = "race"  ## finish the laps, placed by finish order
const MODE_DRIFT: String = "drift"  ## timed solo run, scored by the drift chains (time_limit_s, no rivals)
const MODE_ELIMINATION: String = "elimination"  ## last car out at the end of each lap; laps = cars - 1
@export var player_grid_slot: int = -2  ## -2 = mid-grid in a race (half the rivals start ahead, half behind), -1 = last slot, 0.. = that slot
@export var mode: String = MODE_RACE  ## MODE_RACE, MODE_DRIFT or MODE_ELIMINATION (see RaceManager)
@export var time_limit_s: float = 0.0  ## drift: race time limit in seconds; 0 = not timed
@export var reverse_route: bool = false  ## the track runs the other way: Track.set_reversed (grid and racing line mirrored)
@export var pursuit_event: bool = false  ## set by an event that opts in (EventCatalog "pursuit": true); the gate accepts it without ENABLED


const STORE_DRIVE_ID: String = "store_drive"


## A one-lap loaner. The garage never selects, owns or customises this car.
static func store_drive(car_id: String, paint: Color) -> RaceConfig:
	if not CarCatalog.is_available(car_id):
		return null
	var cfg := RaceConfig.new()
	cfg.event_id = STORE_DRIVE_ID
	cfg.track_scene = EventCatalog.TRACK_GALATA
	cfg.time_of_day = "day"
	cfg.car_scene = CarCatalog.scene_path(car_id)
	cfg.car_spec_path = CarCatalog.spec_path(car_id)
	cfg.player_paint = paint
	cfg.use_garage_paint = false
	cfg.opponent_count = 0
	cfg.laps = 1
	return cfg


## Where rivals drop from LOD1 to LOD2 on this preset: the Low value on Low, else the phone values on the phone profile
## (the iPhone budgets are measured with it) and the desktop value everywhere else.
func rival_lod2_start(preset_id: String, phone_profile: bool) -> float:
	if preset_id == "low":
		return rival_lod2_start_low_m
	if not phone_profile:
		return rival_lod2_start_desktop_m
	return rival_lod2_start_medium_m if preset_id == "medium" else rival_lod2_start_m


## Opponent paint by index, cycling through the list. Falls back to the player colour when no list is set.
func opponent_paint(index: int) -> Color:
	if opponent_paints.is_empty():
		return player_paint
	return opponent_paints[index % opponent_paints.size()]


## The player's grid slot (0 = pole) for RaceManager. Only a plain race starts mid-grid; drift, elimination and online keep the last slot.
func resolved_player_slot(opponents: int) -> int:
	if mode != MODE_RACE or net_hold_grid or player_grid_slot == -1:
		return -1
	if player_grid_slot >= 0:
		return player_grid_slot
	return (opponents + 1) >> 1


func opponent_skill(index: int) -> float:
	if opponent_skills.is_empty():
		return 0.9
	return opponent_skills[index % opponent_skills.size()]
