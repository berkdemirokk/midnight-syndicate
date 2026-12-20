class_name CarMaterials
extends RefCounted
## Engine materials for the Noctra Sable model, chosen by material NAME (the names from docs/art/CAR_01_BRIEF.md).
## Textures come from the imported GLB. The Godot glTF importer keeps emissive strength and normal maps but
## drops KHR_materials_clearcoat, so clearcoat is set here (see docs/design/CAR_INTEGRATION.md).
## Shared materials are cached by name. M_Paint, M_Rim and M_LightRear are per car, so one car never changes another.
## Textured materials seen at grazing angles ask for the viewport's anisotropy through _grazing_filter (2026-12-03):
## the BaseMaterial3D default filter (linear with mipmaps) never used the 16x the presets set.

const PER_CAR: PackedStringArray = ["M_Paint", "M_Rim", "M_LightRear", "M_Plate"]  ## the plate is per car: shared, every car wore the first loaded car's number
const KNOWN: PackedStringArray = [
	"M_Paint", "M_Pillar", "M_Glass", "M_Lens", "M_LightFront", "M_LightRear", "M_Carbon", "M_Rim", "M_Tire", "M_TireFar",
	"M_BrakeDisc", "M_Caliper", "M_Trim", "M_Chrome", "M_Interior", "M_Plate", "M_Wood",
	"M_TrimTail", "M_TrimTip", "M_Grille", "M_ChromeSteel",  # surfaces carved out of M_Trim at apply time (_carve)
]
const DEFAULT_PAINT: Color = Color(0.557, 0.059, 0.118)  ## #8E0F1E candy red from the brief
## The player's default silver (GameState.DEFAULT_RIM "c0c0c0" = 0.753; tests/test_car_materials.gd keeps the two equal).
## This is the rim of every car nobody picked a rim for: AI rivals, police, the studio scenarios. Until 2026-12-03 it was
## a 0.40 gunmetal (0.40, 0.40, 0.41), so rivals ran dull dark wheels next to the player's silver ones. Before that:
## 0.314, 0.333, 0.369 had a blue bias baked in; 0.08 read as black.
const DEFAULT_RIM: Color = Color("c0c0c0")
const GLASS_TINT: Color = Color(0.09, 0.13, 0.16, 0.54)  ## blue-grey tint, opacity inside the test range (0.5-0.7). (0.015, 0.024, 0.03, 0.7) until 2026-12-15 read as a black hole with seats in it: the lit glass surface had no colour to show, so a windscreen looked like no glass (R4 V3-CAR-01)
const REFLECTION_BLUR_MAX: float = 1.6  ## mip cap on the street mirror: 2.5 smeared the paint reflections into flat bands (2026-11-28 carpaint)
const GLASS_SPECULAR: float = 0.39  ## 0.3 until 2026-12-14 (clearer reflections on the dark tint); was 0.08 (carpaint 2026-11-28): real window reflections (0.25 read as a white plate)
const GLASS_RIM: float = 1.6  ## rim light on the edges of the glass: the Fresnel edge that hints the interior (0.45 was barely visible)
const WHITE_PAINT_METALLIC: float = 0.25  ## share of the finish's metallic a white paint keeps (see paint_metallic)
const FINISH_SOLID: int = 0
const FINISH_METALLIC: int = 1
const FINISH_PEARL: int = 2
const DEFAULT_FINISH: int = FINISH_METALLIC
const PAINT_METALLIC: float = 0.7  ## metallic finish; solid uses 0.0, pearl PAINT_PEARL_METALLIC. 0.32 until 2026-12-07: silver read as milky white plastic at night (concept parity phase 6)
const PAINT_PEARL_METALLIC: float = 0.6
const PAINT_PEARL_RIM: float = 0.35  ## pearl sheen at grazing angles (no iridescence in StandardMaterial3D on Godot 4.7)
const PAINT_ROUGHNESS: float = 0.26  ## base; the flake roughness map (0.67..1.0 red) gives 0.16..0.24: a tight lobe, so night lamps make crisp highlights instead of a pink wash
## Clear coat strength. Godot maps clearcoat_roughness into a near-mirror lobe whatever its value, so a full coat mirrored
## the probe strips and the sky through the small ripples of the licensed bodies as white crumpled-foil blotches (the
## Vampa bonnet, wings and bumper in the garage and the menu, every preset; 2026-12-04 captures: clearcoat_roughness
## 0.04 -> 0.30 left them, normals smoothed left them, clearcoat 0.35 removed them). 0.35 keeps a lacquer sheen; the
## base lobe (PAINT_ROUGHNESS with the flake map) carries the soft gloss. (0.5 for one round on 2026-12-14: back to 0.35,
## the bonnet of the Aurelion showed the same blotches in the garage close-up.)
const PAINT_CLEAR: float = 0.35
const PAINT_CLEAR_ROUGHNESS: float = 0.04
const PAINT_DEPTH: float = 0.17  ## layer_paint: candy depth, share of the albedo taken away face-on (car_paint.gdshader)
const PAINT_FLAKE_STRENGTH: float = 0.0  ## layer_paint: object-space metallic flake micro normal
const PAINT_FLAKE_SCALE: float = 0.035  ## flake normal strength, low on purpose (0.12 read as sandpaper on the wheel close-up)
const PAINT_PEEL_SCALE: float = 0.04  ## solid paint: orange peel only, no sparkle
const PAINT_FLAKE_TILING: float = 48.0  ## fine tiling of the 512 px flake normal: at race distance it averages out, no sandpaper
const EDGE_SHEEN_LOW: float = 0.4  ## Low race: paint rim strength (set_edge_sheen)
const EDGE_SHEEN_TINT: float = 0.35  ## 0 = the light's colour, 1 = the paint's: warm white tipped with red
const MIRROR_MAX: float = 1.2  ## race paint (car_paint.gdshader mirror_max): cap of the street mirror's emission, under the night glow threshold (1.3), so the painted street and its light strips never bloom into white patches on their own (night peak was (1 + STREET_STRIP) x 0.55 = 1.43 at grazing)
const STREET_STRIP: float = 1.6  ## race night: street-light strip bands in the paint mirror (shaders/car_reflection.gdshader): a continuous highlight line on shoulders and haunches
const STREET_ROAD_DAMP: float = 0.35  ## share of the panorama's wet-road half left in the paint: its orange smears made blotches on the bumper
const STREET_TINT: float = 0.6  ## races (by day too since 2026-12-14: the sunlit stone of Nisantasi turned a red roof and flank cream): share of the street mirror that takes the paint's hue (car_paint.gdshader mirror_tint). Untinted, the mirror at a grazing angle (weight near 1) laid the lamps' beige over a flat bonnet whatever the paint (0.4 still read copper, 0.8 lost the warmth of the lamps)
const RAIN_BEAD_SCALE: float = 0.08  ## bead normal strength on wet paint (0.4 glittered like sand in the race view; 0.2 until 2026-12-04 crumpled the deck highlight into foil blotches)
const RAIN_BEAD_TILING: float = 1.5  ## repeats per metre: beads of 5 to 20 mm (2.4 read as sand)
const RAIN_PAINT_ROUGHNESS: float = 0.16  ## a wet clear coat is glossier than a dry one
## Low (the phone default: 0.67 render scale, no MSAA): a 5-20 mm bead is one or two pixels in the chase view, so every bead
## that caught a lamp flickered as a white speck over the rear deck (gpu_verify 20261204_032442 night frames). Shallower
## beads and a slightly wider lobe keep the wet sheen without the speckle. 2026-12-04 night frames: even 0.04 crumpled the
## deck highlight into foil (a High 0.2 was worse), so Low carries no beads at all: the wide wet lobe is the sheen, and the
## normal map and its triplanar samples drop out of the phone's paint shader.
const RAIN_BEAD_SCALE_LOW: float = 0.0
## High/Medium since 2026-12-07 (concept parity phase 6, the Istiklal concept's beaded silver coupe): discrete domed drops
## in the layered paint shader (car_paint.gdshader "drops") replace the bead normal map. Each drop is its own sharp point
## of lamp light and the coat between them stays one smooth mirror; drops under 2 px fade into the wet sheen. Low keeps none.
## Lane B round 3 (lead review 2026-12-08): 0.55 tilt at 70 cells/m read as a coarse red glitter over the whole body
## at race distance. Half the tilt and finer cells: the beads stay as points of lamp light up close and fade into the wet
## sheen sooner (the shader fades a drop under ~2 px).
const RAIN_DROPS: float = 0.28
const RAIN_DROP_CELLS: float = 100.0  ## per metre: 10 mm cells (car_paint.gdshader default 70)
const RAIN_PAINT_ROUGHNESS_LOW: float = 0.22
const RIM_ROUGHNESS: float = 0.44  ## times the brushed map (0.55..1.0): satin alloy. 0.28, then 0.24 for a few hours on 2026-12-14: with the metallic at 0.95 a silver rim was a chrome mirror of black and white patches (Vantaro)
const RIM_METALLIC: float = 0.80  ## a silver rim (0.75, then 0.95 for a few hours on 2026-12-14); a dark rim gets less, see rim_metallic
const RIM_METALLIC_DARK: float = 0.45  ## a gunmetal or black rim is paint over the alloy: as full metal it mirrored the dark room and went black (Kagero)
const RIM_ANISOTROPY: float = 0.75  ## stretched highlight across the brushing
## Satin rims: a wider lobe for the wheels that show large faces to the lamps. The Vantaro's turbine wheel is one dished
## plate: at RIM_ROUGHNESS it mirrored the floor and the lamps as near-white patches (studio, garage, day race). The
## Lumessa's thin spokes get the same satin so they catch the room from every side and stand off the disc behind them.
const RIM_ROUGHNESS_SATIN: float = 0.6
const RIM_SATIN_CARS: PackedStringArray = ["kestrel_revenant", "kestrel_vanta", "arden_havoc", "noctra_azure", "kestrel_apex", "noctra_titan", "kestrel_strike"]
## production_finish.py maps the steel sweep into UV0. The caliper samples the white corner.
const ROTOR_UV: StringName = &"rotor_uv"
const ROTOR_CARS: PackedStringArray = [
	"noctra_sable", "arden_havoc", "noctra_azure", "kestrel_apex", "kestrel_revenant",
	"kestrel_vanta", "bosfor_yildirim", "kestrel_gtr", "kestrel_marten", "noctra_meridian",
	"noctra_titan", "kestrel_strike",
]
const TIRE_ROUGHNESS: float = 0.88  ## rubber: matte, with sidewall variation from the map
const TIRE_ALBEDO: Color = Color(0.36, 0.36, 0.37)  ## near-black rubber, clearly darker than the rim (0.55 until 2026-12-14: the tyre and a grey rim shared one tone)
## Kagero, the starter car (2026-12-14): its whole rear tread stands below the bumper in the race view. With the shared tint
## over the dark tyre picture (0.023 linear) the rubber kept 0.0025, the tone of the shadow under the car: no tyre at all.
## At 1.2 the garage lamps turned it as light as the rim, at 0.95 still dusty grey.
const TIRE_ALBEDO_KAGERO: Color = Color(0.62, 0.62, 0.63)
const TIRE_FILL_KAGERO: float = 0.9  ## the tyre picture as a faint glow (0.02 linear): in the race the treads stand in the car's own contact shadow and were exact black
const FAR_WHEEL_ROUGHNESS: float = 0.85  ## LOD2 wheel (tyre and rim in one surface): satin, the rim reads as light alloy at 40 m
const TIRE_SPECULAR: float = 0.3  ## faint sidewall sheen (0.25 until 2026-12-14)
const TRIM_ROUGHNESS: float = 0.42  ## satin black plastic
const TRIM_GRAIN_SCALE: float = 0.25  ## fine grain normal on trim
## The licensed cars carry their black plastic at 0.0035-0.012 linear, a quarter of real black plastic: grilles, diffusers, wings
## and arches were exact black holes in every view (2026-12-14). Multiplies the vertex colour by 3.5 (linear).
const TRIM_LIFT: Color = Color(1.72, 1.72, 1.72)
const TRIM_LIT_CARS: PackedStringArray = ["kestrel_vanta", "noctra_sable", "police_interceptor", "police_patrol", "police_suv"]  ## their trim has real greys already (the lift turned the Kagero's wing and diffuser light grey)
const INTERIOR_GRAIN_SCALE: float = 0.35  ## leather grain on part-coloured interiors
const INTERIOR_GRAIN_TILING: float = 6.0  ## repeats per metre
const CHROME_ROUGHNESS: float = 0.08
const GLASS_ROUGHNESS: float = 0.1  ## base; the streak map scales it to 0.06..0.1 so reflections break into streaks
const GLASS_STREAK_SCALE: Vector3 = Vector3(1.5, 1.0, 1.5)  ## triplanar repeats per metre of the streak map (about 2 cm columns)
const LENS_CELLS_PER_M: float = 25.0  ## one lens cell is 4 cm
const LENS_CELLS_FINE_PER_M: float = 70.0
const LENS_CELL_CORE: float = 1.0  ## emission share at the middle of a cell: the core stays past the tonemap knee (hot), the edges and joints do not, so the structure survives. The albedo is dark (LENS_ALBEDO): a white lamp mesh lit by the garage washed the cells out
const LENS_CELL_EDGE: float = 0.35
const LENS_ALBEDO: Color = Color(0.1, 0.1, 0.1)
const LENS_CELL_JOINT: float = 0.08
const LENS_ALPHA: float = 0.1  ## clear cover: at 0.25 it laid a white veil over the lamp and hid the ring and the projector
## Aurelion splitter, intake louvres, sills and wing: the tint over the weave picture (mean 0.037 linear). White keeps the
## picture's own carbon grey, a diffuse of 0.02 to 0.07. Until 2026-12-14 a 0.42 grey: as an sRGB tint that is 0.15 linear,
## a diffuse of 0.005, and with the sheen below taken away the splitter, the louvres and the black trim behind them were
## one black mass. Its pale grey was never this colour (0.48 and 0.06 looked alike): it was the sheen below, which stays low.
const SPLITTER_SATIN: Color = Color(0.80, 0.81, 0.82)
const SATIN_ROUGHNESS: float = 0.7  ## Aurelion splitter and louvres: a wide lobe
const SATIN_SPECULAR: float = 0.08  ## and a low one. The garage's rim light reaches a lying panel at a flat angle, where the mirror share is this value squared times 2.6: at 0.3 the splitter was mid grey, at 0.15 still grey
## Aurelion tail (R4-CAR-01): the rear panel is satin trim that read as a flat grey, blocky slab (its vertex colours are near black, the
## garage lamps and the satin reflection made it grey). A deliberate dark lacquer instead, and the tail pipes as brushed titanium
## with a dark bore (the part colours of the tips stay as authored, lifted by TIP_LIFT).
const TAIL_DARK: Color = Color(0.045, 0.13, 0.25)  # the Aurelion's petrol blue, one step down: the panel joins the quarter instead of splitting from it
const TAIL_ROUGHNESS: float = 0.3
const TAIL_SPECULAR: float = 0.22
const TIP_SPECULAR: float = 0.9  ## a dielectric gloss on the dark lip: the part colours stay untinted (test_part_colours_reach_the_right_materials), so a metal would be as dark as they are
const TIP_ROUGHNESS: float = 0.28
## Muscle car chrome (Ironclad, R4-CAR-05 and V4-CAR-02): a mirror bumper and sill reflect the sky as one thick white bar and
## white tubes. Satin steel keeps the metal and loses the white.
const CHROME_SATIN_CARS: PackedStringArray = ["arden_bruiser", "arden_havoc", "noctra_meridian", "kestrel_marten", "noctra_titan", "kestrel_strike"]
const CHROME_SATIN_ALBEDO: Color = Color(0.46, 0.47, 0.5)  ## one steel tone for every chrome part of the car (its part colours are dropped: the bumper's was white)
const CHROME_SATIN_ROUGHNESS: float = 0.38
const CHROME_SATIN_METALLIC: float = 0.75
## Kagero tyres (V4-CAR-01): a soft sheen on the tyre wall so the rim stands against it.
const TIRE_KAGERO_RIM: float = 0.55
const TIRE_KAGERO_SPECULAR: float = 0.55
## Tenryu R (R4-CAR-02): cobalt with more candy depth and a livelier lobe, same hue.
const LYNX_PAINT_DEPTH: float = 0.34
const LYNX_PAINT_ROUGHNESS: float = 0.2
const CARBON_CLEAR: float = 0.6
const CARBON_CLEAR_ROUGHNESS: float = 0.2
const CARBON_TILING: float = 10.0  ## repeats per metre of the 16-tow weave: a tow of 6 mm, twice life size so it reads at 3 m
const CARBON_WEAVE_SCALE: float = 0.6  ## weave normal strength under the clear coat
const REAR_REST: float = 0.75  ## rear lamp emission multiplier at rest. The tonemap (ACES) turns a red above about 1.2 orange and above 3 nearly white, and an LED bar stands 2.2 times over this mean: 2.8 (2026-12-09 to 2026-12-14) drew every lamp as an orange strip by day and, with the bloom over 1.3, as a red fireball at night. Deep red now; the glow round the lamp is the small halo of LampGlow, not the bloom
const REAR_RED: Color = Color(1.0, 0.06, 0.14)  ## glow colour of the tail lamps, sRGB: hardly any green, and a little blue that cancels the orange the tonemap adds to a bright red
const REVERSE_LAMP_Z_M: float = -1.4  ## model space, front is +Z: M_LightFront faces behind this are the reverse lamps
const LENS_SMOKE: Color = Color(0.42, 0.42, 0.44)  ## tail lens albedo: unlit LED segments read as smoked plastic, lit ones add the glow
const FRONT_LAMP: float = 2.6  ## headlamp lens emission floor: past the bloom threshold, so the projector blooms
const REAR_BRAKE: float = 1.9  ## rear lamp emission multiplier while braking: 2.5 times the running light, hot red and still the lamp's own shape (6.0 until 2026-12-14, 7.5 before: near white under the tonemap). The halo grows four times with it (CarVisual.BRAKE_HALO)
## Rear lamps whose faces carry no UVs (apply(), tail_lamps). Ten modern licensed cars and the six vintage ones have such
## lamps; one flat red emission turned a modern lamp into a glowing slab next to the atlas cars' LED strips.
const TAIL_AUTO: int = -1  ## apply() asks led_tail_lamps(car)
const TAIL_PLAIN: int = 0  ## one uniform red glow (the only look until 2026-12-03): bulb lamps
const TAIL_LED: int = 1  ## LED rows by projection (_led_lamp)
const RING_LAMP_CARS: PackedStringArray = ["kestrel_vanta"]  ## round ring tail lamps (glowing torus, dark centre): LED rows would stripe the ring, so a plain glow
const TAIL_BULB_SEGMENT: String = "heritage"  ## CarBrands segment whose cars keep bulb lamps: the vintage maker
## LED rows: one segment of one row is one tile of _led_map(). Measured on the ten cars' LOD0 lamps (2026-12-03): the lamp
## clusters are 12 to 14 cm tall (five rows), the light bars 3 to 7 cm (one or two), the tallest lamp 27 cm (ten).
const LED_ROW_PITCH_M: float = 0.025  ## bar to bar, vertically
const LED_SEGMENT_M: float = 0.10  ## one bar segment along the car's width, its dark joint included
const LED_BAR_CORE: float = 0.28  ## share of the pitch at full brightness (7 mm)
const LED_BAR_EDGE: float = 0.16  ## soft edge on each side of the bar, share of the pitch: it mips down to an even glow
const LED_SEGMENT_GAP: float = 0.06  ## dark joint between two segments, share of the segment (6 mm)
const LED_SEGMENT_EDGE: float = 0.03  ## soft edge on each side of the joint, share of the segment
const LED_GAP_LEVEL: float = 0.1  ## lens glow between the bars as a share of the bar: a lit lamp is never black between its rows
const LED_LENS: Color = Color(0.35, 0.02, 0.02)  ## dark red lens, times the map: red bars over a near-black red by day, never grey
const LED_SHARPNESS: float = 8.0  ## projection blend: rows hold their contrast on a face raked up to about 40 degrees
const LED_MAP_SIZE: Vector2i = Vector2i(128, 32)  ## texels per segment, per row
## Surfaces of these materials use the mesh's vertex colours when it has them: the licensed cars carry every part's
## own colour there (assets_src/pipeline/prepare_vehicle.py, VC_TARGETS), so one material shows chrome, amber lamps,
## tan seats and black seals without one more surface.
const WOOD_TILING: float = 0.9  ## one grain tile = 1.1 m: a few growth rings per panel
const VERTEX_COLOURED: PackedStringArray = ["M_Trim", "M_Chrome", "M_Interior", "M_BrakeDisc", "M_Caliper", "M_Rim", "M_Paint", "M_Wood", "M_TrimTip", "KageroSlat"]
const SHADOW_CASTERS: PackedStringArray = [
	"body", "underbody", "trim", "wheel_FL", "wheel_FR", "wheel_RL", "wheel_RR", "wheel_rig",
]

static var _shared: Dictionary = {}
static var _glass_streaks: ImageTexture
static var _lens_cells: ImageTexture
static var _led_tex: ImageTexture
static var _led_top_v: float = 0.0  ## map row whose mean is the map's mean: what an upward lamp face samples
static var _tex: Dictionary = {}


## Model-specific mesh splits hold source and result geometry for the previous grid.
static func clear_mesh_cache() -> void:
	_carved.clear()
	_reverse_split.clear()


## Shared finishes and generated textures stay warm unless the OS requests memory.
static func clear_cache() -> void:
	clear_mesh_cache()
	_shared.clear()
	_tex.clear()
	_glass_streaks = null
	_lens_cells = null
	_led_tex = null


## Gives every known surface its engine material and sets shadow casting by node name. Call once per car.
## finish is FINISH_SOLID, FINISH_METALLIC (flake, default) or FINISH_PEARL (flake plus iridescence).
## tail_lamps is TAIL_AUTO, TAIL_PLAIN or TAIL_LED: the look of rear lamps without UVs. Each call builds on the materials
## the car wears, so a car that got TAIL_LED once does not go back to TAIL_PLAIN: instantiate it again.
static func apply(car: Node, paint: Color = DEFAULT_PAINT, finish: int = DEFAULT_FINISH, tail_lamps: int = TAIL_AUTO) -> void:
	var per_car: Dictionary = {}
	var car_id: String = CarBadge.car_id_of(car)
	for mi: MeshInstance3D in _mesh_instances(car):
		if mi.mesh == null:
			continue
		if mi.name.begins_with("lights_front") and not car_id.begins_with("police_"):  # a police car's blue lamps sit there
			mi.mesh = _reverse_lamps_out(mi.mesh as ArrayMesh)
		var far_lod: bool = mi.get_parent() != null and mi.get_parent().name == "LOD3"  # LOD3 keeps its few materials (test_car_lod3)
		if far_lod:
			pass
		elif car_id == "bosfor_yildirim" and mi.name == "trim":
			mi.mesh = _carve(mi.mesh as ArrayMesh, "M_Trim", PackedStringArray(["M_TrimTail", "M_TrimTip"]), _tail_group)
		elif car_id == "kestrel_lynx" and (mi.name == "underbody" or mi.name == "trim"):
			mi.mesh = _carve(mi.mesh as ArrayMesh, "M_Trim", PackedStringArray(["M_Grille"]), _grille_group)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if SHADOW_CASTERS.has(mi.name) \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: int in mi.mesh.get_surface_count():
			var src: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if src == null or not KNOWN.has(src.resource_name):
				continue
			var nm: String = src.resource_name
			var am: ArrayMesh = mi.mesh as ArrayMesh
			var vc: bool = VERTEX_COLOURED.has(nm) and am != null and (am.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR) != 0
			var slot: String = nm + "#vc" if vc else nm  # a mesh without part colours keeps the plain material
			# Licensed cars: the rear lamp faces carry UVs into one cell of the shared tail-light atlas (tail_cell in the
			# vehicle config); the pictures are set here, the GLBs do not embed them.
			var tail_atlas: bool = nm == "M_LightRear" and am != null 				and (am.surface_get_format(s) & (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV)) == (Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV)
			# No UVs at all on the lamp of a car with LED lamps: rows by projection instead of one flat glow.
			var tail_led: bool = false
			if nm == "M_LightRear" and am != null and (am.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV) == 0:
				if tail_lamps == TAIL_AUTO:  # asked once per car, and only for a car that has such a lamp
					tail_lamps = TAIL_LED if led_tail_lamps(car) else TAIL_PLAIN
				tail_led = tail_lamps == TAIL_LED
			if tail_atlas:
				slot += "#atlas"
			elif tail_led:
				slot += "#led"
			var mat: StandardMaterial3D
			if nm == "M_Tire" and String(mi.name).begins_with("wheel"):
				# per wheel size: the tyre picture is projected along the axle and must span one tyre diameter
				var own_tint: bool = car_id in ["noctra_sable", "kestrel_lynx"]
				var road_tint: bool = not own_tint and ROTOR_CARS.has(car_id)
				var key: String = "M_Tire:%.2f%s" % [mi.mesh.get_aabb().size.y, "#kagero" if own_tint else ("#road" if road_tint else "")]
				if not _shared.has(key):
					_shared[key] = _tyre_photo(_build(nm, src, paint, finish), mi.mesh.get_aabb().size.y)
					if own_tint or road_tint:
						var tyre: StandardMaterial3D = _shared[key]
						tyre.albedo_color = TIRE_ALBEDO_KAGERO if own_tint else Color(0.52, 0.52, 0.53)
						tyre.emission_enabled = true
						tyre.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
						tyre.emission = Color.WHITE
						tyre.emission_texture = tyre.albedo_texture
						tyre.emission_energy_multiplier = TIRE_FILL_KAGERO if own_tint else 0.42
						tyre.rim_enabled = true
						tyre.rim = TIRE_KAGERO_RIM if own_tint else 0.32
						tyre.rim_tint = 0.5
						tyre.metallic_specular = TIRE_KAGERO_SPECULAR if own_tint else 0.4
				mat = _shared[key]
			elif nm == "M_TireFar":
				# LOD2 wheels (assets_src/pipeline/fix_lod2_rims.py): tyre and rim faces in one surface, told apart by vertex
				# colour (dark rubber, the LOD0 rim shade times the car's rim colour). Still named M_Tire for CarWheelBatch's tyre draw.
				if not _shared.has(nm):
					var far: StandardMaterial3D = _build(nm, src, paint, finish)
					far.resource_name = "M_Tire"
					far.set_meta("far_wheel", true)
					far.vertex_color_use_as_albedo = true
					far.albedo_color = Color.WHITE
					far.roughness = FAR_WHEEL_ROUGHNESS
					far.metallic_specular = TIRE_SPECULAR
					_shared[nm] = far
				mat = _shared[nm]
			elif nm == "M_Carbon" and am != null and (am.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV) == 0:
				# carbon parts without UVs (the licensed cars): the weave by projection, as the tyre picture
				# Aurelion's horizontal splitter reflects the entire garage ceiling. Keep its
				# satin weave separate from the clear-coated carbon used on other models.
				var satin: bool = car_id == "bosfor_yildirim"
				var twill: bool = car_id in ["noctra_sable", "kestrel_apex"]
				var weave_key: String = "M_Carbon#satin" if satin else ("M_Carbon#twill" if twill else "M_Carbon#weave")
				if not _shared.has(weave_key):
					mat = _carbon_weave(_build(nm, src, paint, finish))
					if satin:
						mat.albedo_color = SPLITTER_SATIN
						mat.uv1_scale = Vector3.ONE * 16.0
						mat.normal_scale = 0.28
						mat.clearcoat_enabled = false
						mat.roughness = SATIN_ROUGHNESS
						mat.metallic_specular = SATIN_SPECULAR
					elif twill:
						# Tight twill on the flank. The large bright weave read as a silver cloth patch.
						mat.albedo_color = Color(0.77, 0.78, 0.80)
						mat.uv1_scale = Vector3.ONE * 16.0
						mat.clearcoat = 0.32
						mat.clearcoat_roughness = 0.32
						mat.metallic_specular = 0.20
						mat.normal_scale = 0.31
					_shared[weave_key] = mat
				mat = _shared[weave_key]
			elif nm == "M_TrimTail" or nm == "M_TrimTip" or nm == "M_Grille":
				if not _shared.has(nm):
					_shared[nm] = _carved_material(nm)
				mat = _shared[nm]
			elif PER_CAR.has(nm):
				if not per_car.has(slot):
					per_car[slot] = _build(nm, src, paint, finish, vc, tail_atlas)
					if nm == "M_Paint" and car_id == "kestrel_lynx":
						per_car[slot].roughness = LYNX_PAINT_ROUGHNESS
						per_car[slot].set_meta("paint_depth", LYNX_PAINT_DEPTH)
					if nm == "M_Paint" and car_id == "kestrel_revenant":
						# Let the hood channels carry a broad base reflection under a narrow clear coat.
						per_car[slot].roughness = 0.29
						per_car[slot].clearcoat = 0.39
						per_car[slot].clearcoat_roughness = 0.16
					if nm == "M_Rim" and RIM_SATIN_CARS.has(car_id):
						per_car[slot].roughness = RIM_ROUGHNESS_SATIN
					if tail_led:  # the first lamp mesh found (LOD0) sets the row phase for every LOD of this car
						_led_lamp(per_car[slot], am.get_aabb())
				mat = per_car[slot]
			else:
				# Kagero's sill and underbody share dark vertex-coloured trim. Their
				# grazing highlights need a wider lobe without changing other cars.
				# So do the Aurelion's black wing panels and intake surround: they lie open to the
				# lights above and read as pale grey patches with the default trim.
				# And the Lumessa: the bonnet shut line and windscreen seal shone white in the sun.
				var sill_trim: bool = car_id in ["noctra_sable", "bosfor_yildirim", "kestrel_vanta", "noctra_titan", "kestrel_strike"] and nm == "M_Trim" and vc
				if sill_trim:
					slot += "#satin"
				# The Aurelion's headlamp pods sit behind covers that are part of its window glass
				# (one surface, tinted to 0.7): the lamps showed as grey discs. Drawn after the glass
				# (which writes no depth) they glow through the cover, and the cover keeps its own
				# reflections round them.
				var under_glass: bool = car_id == "bosfor_yildirim" and nm == "M_LightFront"
				if under_glass:
					slot += "#under_glass"
				var fine_cells: bool = car_id in ["noctra_sable", "noctra_titan", "kestrel_strike"] and nm == "M_LightFront"  # Narrow LED strips need 1.4 cm cells.
				if fine_cells:
					slot += "#fine"
				var chrome_satin: bool = nm == "M_Chrome" and CHROME_SATIN_CARS.has(car_id)
				if chrome_satin:
					slot = "M_ChromeSteel"
				# the police cars are not in the catalog, so car_id is empty for them: their scene's name instead
				var lift: bool = nm == "M_Trim" and vc and not TRIM_LIT_CARS.has(car_id if car_id != "" else car.scene_file_path.get_file().get_basename())
				if lift:
					slot += "#lift"
				var canopy := nm == "M_Glass" and car_id == "kestrel_revenant"
				if canopy:
					slot += "#vantaro"
				var smoked_cover := nm == "M_Lens" and car_id in ["noctra_meridian", "kestrel_marten", "kestrel_gtr", "noctra_titan"]
				if smoked_cover:
					slot += "#smoke"
				var rotor := nm == "M_BrakeDisc" and vc and ROTOR_CARS.has(car_id) and (am.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV) != 0
				if rotor:
					slot += "#rotor"
				if not _shared.has(slot):
					mat = _build(nm, src, paint, finish, vc)
					if rotor:
						mat.albedo_texture = _tex_file("car_rotor.png")
						mat.texture_repeat = false
						mat.metallic = 0.54
						mat.roughness = 0.53
						mat.set_meta(ROTOR_UV, true)
						_grazing_filter(mat)
					if canopy:
						mat.albedo_color = Color(0.095, 0.145, 0.17, 0.50)
						mat.roughness = 0.19
						mat.rim = 1.05
					if smoked_cover:
						mat.albedo_color = Color(0.045, 0.067, 0.095, 0.42)
						mat.roughness = 0.14
						mat.metallic_specular = 0.28
					if lift:
						mat.albedo_color = TRIM_LIFT
					if sill_trim:
						mat.roughness = 0.8
						mat.metallic_specular = 0.16
					if fine_cells:
						mat.uv1_scale = Vector3.ONE * LENS_CELLS_FINE_PER_M
					if chrome_satin:
						mat.resource_name = "M_ChromeSteel"
						mat.vertex_color_use_as_albedo = false
						mat.albedo_color = CHROME_SATIN_ALBEDO
						mat.roughness = CHROME_SATIN_ROUGHNESS
						mat.metallic = CHROME_SATIN_METALLIC
					if under_glass:
						mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						mat.render_priority = 2  # the glass has 1
					_shared[slot] = mat
				mat = _shared[slot]
			mi.set_surface_override_material(s, mat)
	if car_id == "noctra_sable":
		KageroDetails.attach(car)


## Whether this car's rear lamps without UVs are LED lamps: a catalog car of any maker but the heritage one (the brand
## table decides, there is no car list here). The vintage cars keep their bulb glow, and so does every car outside the
## catalog (police, traffic, the project-made sedans). A caller that knows better passes TAIL_PLAIN or TAIL_LED to apply().
static func led_tail_lamps(car: Node) -> bool:
	var id: String = CarBadge.car_id_of(car)
	if RING_LAMP_CARS.has(id):
		return false
	return id != "" and str(CarBrands.brand(id).get("segment", TAIL_BULB_SEGMENT)) != TAIL_BULB_SEGMENT


## Metallic of a paint: the finish's value, and WHITE_PAINT_METALLIC of it for a white. A white base under metallic 0.7
## is a two-thirds mirror that keeps a third of its own light: in the garage it read grey-beige, and holding its value at
## 0.74 on top of that (one round, 2026-12-14) made it muddy. A white keeps its colour and most of its diffuse light
## instead and takes only soft grey reflections. Silver (value under 0.8) and every coloured paint keep the full metallic.
static func paint_metallic(c: Color, finish: int = DEFAULT_FINISH) -> float:
	var full: float = 0.0 if finish == FINISH_SOLID else (PAINT_PEARL_METALLIC if finish == FINISH_PEARL else PAINT_METALLIC)
	return full * _white_share(c)


static func _white_share(c: Color) -> float:
	return lerpf(1.0, WHITE_PAINT_METALLIC, smoothstep(0.8, 0.92, c.v) * (1.0 - smoothstep(0.08, 0.16, c.s)))


## The colour, and the metallic that goes with it (paint_metallic). A finish from set_finish stays as chosen: only the
## gloss values it keeps for the way back are rescaled.
static func set_paint(car: Node, colour: Color) -> void:
	_each_material(car, "M_Paint", func(m: StandardMaterial3D) -> void:
		var k: float = _white_share(colour) / _white_share(m.albedo_color)
		var gloss: Dictionary = m.get_meta("fin0", {})
		if gloss.is_empty() or is_equal_approx(m.metallic, float(gloss["metallic"])):
			m.metallic *= k
		if not gloss.is_empty():
			gloss["metallic"] = float(gloss["metallic"]) * k
		m.albedo_color = colour)
	for mi: MeshInstance3D in _mesh_instances(car):  # a car that went through layer_paint wears ShaderMaterials
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var sm: ShaderMaterial = mi.get_active_material(s) as ShaderMaterial
			if sm != null and sm.resource_name == "M_Paint":
				var was: Variant = sm.get_shader_parameter("albedo")
				var k: float = _white_share(colour) / _white_share(was) if was is Color else 1.0
				var gloss: Dictionary = sm.get_meta("fin0", {})
				var metal: float = float(sm.get_shader_parameter("metallic"))
				if gloss.is_empty() or is_equal_approx(metal, float(gloss["metallic"])):
					sm.set_shader_parameter("metallic", metal * k)
				if not gloss.is_empty():
					gloss["metallic"] = float(gloss["metallic"]) * k
				sm.set_shader_parameter("albedo", colour)


## Dark paint in the garage (directive #036): the fill a dark paint needs, written into the paint. A navy metallic keeps
## 30 % of its diffuse light and its albedo is 0.04 linear at best, so under the garage's lights the flank is black with a
## few highlights, and a real fill strong enough to show the hue would turn the tyres, the trim and the rims of the same
## car grey (a light cannot be told to light the paint alone). A dome fill on the paint's own colour is an emission: the
## paint times a gain, capped so its brightest channel ends at PAINT_FLOOR. No glint, so no white bonnet; black stays
## black (twice next to nothing); a paint that is bright enough by itself (red, silver, white) gets none.
const PAINT_FLOOR: float = 0.035  ## linear, the paint's brightest channel
const PAINT_FLOOR_GAIN: float = 2.0  ## at most this many times the paint's own linear colour
const PAINT_FLOOR_FADE: Vector2 = Vector2(0.05, 0.25)  ## the paint's brightest linear channel: the whole floor below x, none above y


static func paint_floor(colour: Color) -> Color:
	var lin: Color = colour.srgb_to_linear()
	var top: float = maxf(lin.r, maxf(lin.g, lin.b))
	if top <= 0.0:
		return Color.BLACK
	var k: float = minf(PAINT_FLOOR_GAIN, PAINT_FLOOR / top) * (1.0 - smoothstep(PAINT_FLOOR_FADE.x, PAINT_FLOOR_FADE.y, top))
	return Color(lin.r * k, lin.g * k, lin.b * k).linear_to_srgb()


## Garage: call after the paint is set or changed (the floor follows the paint's colour).
static func set_paint_floor(car: Node) -> void:
	_each_material(car, "M_Paint", func(m: StandardMaterial3D) -> void:
		var glow: Color = paint_floor(m.albedo_color)
		m.emission_enabled = glow.v > 0.0
		m.emission = glow)


## Paint finishes (owner 2026-12-12): "gloss" is the car's own paint untouched; "metallic" and "matte" overwrite metallic /
## roughness / clear coat on the paint surfaces. The first call keeps the originals in meta, so gloss restores them exactly.
const FINISHES: PackedStringArray = ["gloss", "metallic", "matte"]
const FINISH_PARAMS: Dictionary = {
	"metallic": {"metallic": 0.9, "roughness": 0.26, "clearcoat": 0.5},
	"matte": {"metallic": 0.08, "roughness": 0.88, "clearcoat": 0.0},
}


static func set_finish(car: Node, finish: String) -> void:
	for mi: MeshInstance3D in _mesh_instances(car):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			if mat == null or mat.resource_name != "M_Paint":
				continue
			if mat is StandardMaterial3D:
				var m := mat as StandardMaterial3D
				if not m.has_meta("fin0"):
					m.set_meta("fin0", {"metallic": m.metallic, "roughness": m.roughness, "clearcoat": m.clearcoat, "cc_on": m.clearcoat_enabled, "rough_tex": m.roughness_texture})
				var o: Dictionary = m.get_meta("fin0")
				var f: Dictionary = FINISH_PARAMS.get(finish, o)
				m.metallic = float(f["metallic"])
				m.roughness = float(f["roughness"])
				# Match the layered shader: the flake map would multiply the selected finish's roughness.
				m.roughness_texture = null if FINISH_PARAMS.has(finish) else o["rough_tex"]
				m.clearcoat_enabled = bool(o["cc_on"]) if not FINISH_PARAMS.has(finish) else float(f["clearcoat"]) > 0.0
				m.clearcoat = float(f["clearcoat"])
			elif mat is ShaderMaterial:
				var sm := mat as ShaderMaterial
				if not sm.has_meta("fin0"):
					var keep: Dictionary = {}
					for k: String in ["metallic", "roughness", "clearcoat", "rough_tex_on", "rough_override"]:
						keep[k] = sm.get_shader_parameter(k)
					sm.set_meta("fin0", keep)
				var o2: Dictionary = sm.get_meta("fin0")
				if FINISH_PARAMS.has(finish):
					var f2: Dictionary = FINISH_PARAMS[finish]
					sm.set_shader_parameter("metallic", f2["metallic"])
					sm.set_shader_parameter("roughness", f2["roughness"])
					sm.set_shader_parameter("clearcoat", f2["clearcoat"])
					sm.set_shader_parameter("rough_tex_on", 0.0)
					sm.set_shader_parameter("rough_override", f2["roughness"])
				else:
					for k: String in o2:
						sm.set_shader_parameter(k, o2[k])


## Brake caliper colour of this car only: each caliper surface gets its own plain-colour copy of the shared material
## (the shared one carries per-part vertex colours and is used by every car).
static func set_caliper(car: Node, colour: Color) -> void:
	var own_of: Dictionary = {}  ## one copy per shared material, so the batched wheel mesh still merges the four calipers
	for mi: MeshInstance3D in _mesh_instances(car):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m != null and m.resource_name == "M_Caliper":
				if not own_of.has(m):
					var own: StandardMaterial3D = m.duplicate() as StandardMaterial3D
					own.vertex_color_use_as_albedo = false
					own.albedo_color = colour
					own_of[m] = own
				mi.set_surface_override_material(s, own_of[m])


## Swaps this car's number picture (M_Plate is per car, and the PlatePicture decal of a merged plate). Cars whose plate
## carries no picture keep theirs. Used for the city's own plates (Barcelona races, RaceScene).
static func set_plate_picture(car: Node, tex: Texture2D) -> void:
	_each_material(car, "M_Plate", func(m: StandardMaterial3D) -> void:
		if m.albedo_texture != null:
			m.albedo_texture = tex)
	for d: Node in car.find_children("PlatePicture", "Decal", true, false):
		(d as Decal).texture_albedo = tex


## Garage: the inside of the body shell and of the trim in flat black, as one more draw of each of those LOD0 meshes (not
## a pass on the paint). The licensed bodies have no arch liners or inner panels and their back faces are culled: the gap
## between a tyre and its arch showed the lit floor behind the car as a white sliver, and through the Aurelion's side
## intakes the lens met the under-tray from above and saw the floor as two pale slabs.
static func add_shell_liner(car: Node) -> void:
	var lod0: Node = car.get_node_or_null("LOD0")
	if lod0 == null or lod0.find_child("ShellLiner", true, false) != null:
		return
	var has_inner_panels := CarBadge.car_id_of(car) in ["noctra_azure", "kestrel_vanta"]
	for mi: MeshInstance3D in _mesh_instances(lod0):
		# These cars have inner panels. The extra back-face pass cut black slivers
		# through Windmere's door crease and the lip over Lumessa's tail lamps.
		if has_inner_panels and mi.name == "body":
			continue
		var shell: bool = false
		for s: int in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m: Material = mi.get_active_material(s)
			shell = shell or (m != null and (m.resource_name == "M_Paint" or m.resource_name == "M_Trim"))
		if not shell:
			continue
		if not _shared.has("ShellLiner"):
			var black := StandardMaterial3D.new()
			black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			black.albedo_color = Color.BLACK
			black.cull_mode = BaseMaterial3D.CULL_FRONT
			_shared["ShellLiner"] = black
		var liner := MeshInstance3D.new()
		liner.name = "ShellLiner"
		liner.mesh = mi.mesh
		liner.material_override = _shared["ShellLiner"]
		liner.layers = mi.layers
		liner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(liner)


static func set_rim_color(car: Node, colour: Color) -> void:
	var metal: float = rim_metallic(colour)
	_each_material(car, "M_Rim", func(m: StandardMaterial3D) -> void:
		m.albedo_color = colour
		m.metallic = metal
	)


## A dark rim is a painted rim: its highlight is the lacquer's white one, not the dark metal's own colour.
static func rim_metallic(colour: Color) -> float:
	return lerpf(RIM_METALLIC_DARK, RIM_METALLIC, smoothstep(0.1, 0.7, colour.get_luminance()))


## Clear coat roughness of this car's paint.
static func set_clearcoat_roughness(car: Node, rough: float, base_rough: float = -1.0) -> void:
	_each_material(car, "M_Paint", func(m: StandardMaterial3D) -> void:
		m.clearcoat_roughness = rough
		if base_rough >= 0.0:
			m.roughness = base_rough)


## Rain on the clear coat: beads replace the flake normal on the paint (object-space triplanar, so every model
## gets them whatever its UVs are). Call once after apply() when it rains. low: the Low-preset beads (RAIN_BEAD_SCALE_LOW).
static func set_wet(car: Node, wet: bool, low: bool = false) -> void:
	if not wet:
		return
	_each_material(car, "M_Paint", func(m: StandardMaterial3D) -> void:
		m.set_meta("rain_drops", 0.0 if low else RAIN_DROPS)  # read by layer_paint
		m.normal_scale = RAIN_BEAD_SCALE_LOW if low or RAIN_DROPS > 0.0 else RAIN_BEAD_SCALE
		m.normal_enabled = m.normal_scale > 0.0
		m.normal_texture = _tex_file("car_rain_beads_normal.png")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(RAIN_BEAD_TILING, RAIN_BEAD_TILING, RAIN_BEAD_TILING)
		m.roughness_texture = null
		m.roughness = RAIN_PAINT_ROUGHNESS_LOW if low else RAIN_PAINT_ROUGHNESS)


## Grazing-angle sheen on the paint, one pass, no extra geometry (the Low preset has no mirror pass): the edges of shoulders and
## haunches catch the car's own lights as one continuous line. strength 0 switches it off; a pearl finish keeps its own.
static func set_edge_sheen(car: Node, strength: float, tint: float = EDGE_SHEEN_TINT) -> void:
	_each_material(car, "M_Paint", func(m: StandardMaterial3D) -> void:
		if m.rim_enabled and m.rim == PAINT_PEARL_RIM:
			return
		m.rim_enabled = strength > 0.0
		m.rim = strength
		m.rim_tint = tint)


## Mirrors a street panorama in the paint (second pass, res://shaders/car_reflection.gdshader); null removes it.
## blur is the mip level read (2.5 = soft, hides the facets of a low-poly body at speed); highlight lifts the lamps.
## turn: fixed yaw of the panorama in turns (the garage aims the photo's dark wall away from the flanks).
static func set_reflection(car: Node, pano: Texture2D, strength: float = 0.5, blur: float = 2.5, highlight: float = 0.0, turn: float = 0.0, street_strip: float = 0.0, road_damp: float = 1.0) -> void:
	# paint only: a glass pass was tried on 2026-11-27, it was barely visible and took the Bosphorus night over the primitive budget
	for spec: Array in [["M_Paint", strength, blur]]:
		_each_material(car, spec[0], func(m: StandardMaterial3D) -> void:
			if pano == null:
				m.next_pass = null
				return
			var mirror := ShaderMaterial.new()
			mirror.shader = load("res://shaders/car_reflection.gdshader")
			mirror.set_shader_parameter("pano", pano)
			mirror.set_shader_parameter("strength", spec[1])
			mirror.set_shader_parameter("blur", minf(spec[2], REFLECTION_BLUR_MAX))
			mirror.set_shader_parameter("highlight", highlight)
			mirror.set_shader_parameter("turn", turn)
			mirror.set_shader_parameter("strip", street_strip)
			mirror.set_shader_parameter("road_damp", road_damp)
			m.next_pass = mirror)


## Layered automotive paint in one pass (res://shaders/car_paint.gdshader): swaps the car's StandardMaterial3D paint for a
## ShaderMaterial that carries the same base coat, flake map, clear coat, rim sheen and rain beads, and folds the street
## panorama mirror (set_reflection's second pass) into the same draw. The second pass doubled the body's primitives, which
## kept the Low phone preset from having any mirror at all (2026-12-04, art_hero_car README: 229,006 of 230,000). Call once
## after apply(), set_wet, set_edge_sheen and set_reflection: their state is read from the StandardMaterial3D and from its
## mirror pass. pano null keeps whatever mirror set_reflection left. Returns the number of materials swapped.
## tint: share of the street mirror that takes the paint's hue (race night: STREET_TINT). sun_glare: knee of the sun's
## highlight on the paint (TimeOfDay.car_sun_glare by day), 0 = the engine's plain lobes.
static func layer_paint(car: Node, pano: Texture2D = null, strength: float = -1.0, blur: float = 2.5, highlight: float = 0.0, turn: float = 0.0, street_strip: float = 0.0, road_damp: float = 1.0, depth: float = PAINT_DEPTH, flake: float = PAINT_FLAKE_STRENGTH, tint: float = 0.0, sun_glare: float = 0.0) -> int:
	var shader: Shader = load("res://shaders/car_paint.gdshader") as Shader
	var made: Dictionary = {}
	for mi: MeshInstance3D in _mesh_instances(car):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var src: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if src == null or src.resource_name != "M_Paint":
				continue
			if not made.has(src):
				made[src] = _paint_shader_material(shader, src, pano, strength, blur, highlight, turn, street_strip, road_damp, depth, flake, tint, sun_glare)
			mi.set_surface_override_material(s, made[src])
	return made.size()


static func _paint_shader_material(shader: Shader, src: StandardMaterial3D, pano: Texture2D, strength: float, blur: float, highlight: float, turn: float, street_strip: float, road_damp: float, depth: float, flake: float, tint: float, sun_glare: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.resource_name = "M_Paint"
	sm.shader = shader
	sm.set_shader_parameter("albedo", src.albedo_color)
	sm.set_shader_parameter("use_vertex_colour", src.vertex_color_use_as_albedo)
	sm.set_shader_parameter("metallic", src.metallic)
	sm.set_shader_parameter("roughness", src.roughness)
	if src.roughness_texture != null:
		sm.set_shader_parameter("rough_tex", src.roughness_texture)
		sm.set_shader_parameter("rough_tex_on", 1.0)
	else:
		sm.set_shader_parameter("rough_tex_on", 0.0)
		sm.set_shader_parameter("rough_override", src.roughness)
	sm.set_shader_parameter("clearcoat", src.clearcoat if src.clearcoat_enabled else 0.0)
	sm.set_shader_parameter("clearcoat_roughness", src.clearcoat_roughness)
	sm.set_shader_parameter("rim", src.rim if src.rim_enabled else 0.0)
	sm.set_shader_parameter("rim_tint", src.rim_tint)
	sm.set_shader_parameter("depth", maxf(depth, float(src.get_meta("paint_depth", 0.0))))
	sm.set_shader_parameter("flake_strength", flake)
	sm.set_shader_parameter("mirror_max", MIRROR_MAX)
	sm.set_shader_parameter("mirror_tint", tint)
	sm.set_shader_parameter("sun_glare", sun_glare)
	sm.set_shader_parameter("drops", float(src.get_meta("rain_drops", 0.0)))
	sm.set_shader_parameter("drop_cells", RAIN_DROP_CELLS)
	var normal_on: bool = src.normal_enabled and src.normal_texture != null
	if normal_on and src.uv1_triplanar:  # rain beads
		sm.set_shader_parameter("bead_nrm", src.normal_texture)
		sm.set_shader_parameter("bead_scale", src.normal_scale)
		sm.set_shader_parameter("bead_tiling", src.uv1_scale.x)
		sm.set_shader_parameter("flake_nrm_scale", 0.0)
	elif normal_on:
		sm.set_shader_parameter("flake_nrm", src.normal_texture)
		sm.set_shader_parameter("flake_nrm_scale", src.normal_scale)
		sm.set_shader_parameter("flake_nrm_tiling", Vector2(src.uv1_scale.x, src.uv1_scale.y))
	else:
		sm.set_shader_parameter("flake_nrm_scale", 0.0)
	var old: ShaderMaterial = src.next_pass as ShaderMaterial
	if pano == null and old != null:  # carry the mirror set_reflection left on the second pass
		for k: String in ["pano", "strength", "blur", "highlight", "turn", "strip", "road_damp", "floor_level", "ground_level", "ground_soft", "slide_period_m"]:
			sm.set_shader_parameter(k, old.get_shader_parameter(k))
	elif pano != null:
		sm.set_shader_parameter("pano", pano)
		sm.set_shader_parameter("strength", strength if strength >= 0.0 else 0.5)
		sm.set_shader_parameter("blur", minf(blur, REFLECTION_BLUR_MAX))
		sm.set_shader_parameter("highlight", highlight)
		sm.set_shader_parameter("turn", turn)
		sm.set_shader_parameter("strip", street_strip)
		sm.set_shader_parameter("road_damp", road_damp)
	return sm


## The lamp level is the emission multiplier alone (also CarVisual, every frame of a race): the tail atlas and the LED map
## only shape it, and the LED map's mean is 1, so REAR_REST and REAR_BRAKE mean the same light on every kind of lamp.
static func set_brake_lights(car: Node, on: bool) -> void:
	var level: float = REAR_BRAKE if on else REAR_REST
	_each_material(car, "M_LightRear", func(m: StandardMaterial3D) -> void: m.emission_energy_multiplier = level)


static var _carved: Dictionary = {}


## Aurelion tail: 1 = the rear panel and the lower bumper face, 2 = the tail pipes (centre of the tail, under the plate).
static func _tail_group(a: Vector3, b: Vector3, c: Vector3) -> int:
	var m: Vector3 = (a + b + c) / 3.0
	if m.z < -2.1 and m.z > -2.3 and Vector2(absf(m.x) - 0.1034, m.y - 0.495).length() < 0.075:  # inside a pipe's circle: the panel between the pipes stays panel
		return 2
	if m.z < -1.95 and absf(m.x) < 0.92 and m.y > 0.14 and m.y < 0.78:
		return 1
	return 0


## Tenryu R grille: the big front-facing triangles of its flat black grille planes (z 2.1 to 2.3, between the head lamps).
static func _grille_group(a: Vector3, b: Vector3, c: Vector3) -> int:
	var m: Vector3 = (a + b + c) / 3.0
	var n: Vector3 = (b - a).cross(c - a)
	var area: float = n.length() * 0.5
	return 1 if area > 0.008 and absf(n.normalized().z) > 0.85 and m.z > 2.05 and absf(m.x) < 0.6 and m.y > 0.25 and m.y < 0.7 else 0


## Moves the triangles of the surface whose material is `base` that `pick` assigns to group g (1-based, index g-1 in names) into
## surfaces of their own, named by names[g-1], so apply() can give them a material. The same mesh comes back when nothing matches.
## Split once per mesh.
static func _carve(mesh: ArrayMesh, base: String, names: PackedStringArray, pick: Callable) -> ArrayMesh:
	if mesh == null:
		return null
	var key: String = "%d:%s" % [mesh.get_instance_id(), ",".join(names)]
	if _carved.has(key):
		return _carved[key]
	var out := ArrayMesh.new()
	var changed: bool = false
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var mat: Material = mesh.surface_get_material(s)
		var parts: Array = []
		var split: bool = false
		if mat != null and mat.resource_name == base and arrays[Mesh.ARRAY_INDEX] != null:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var groups: Array[PackedInt32Array] = []
			for g: int in names.size() + 1:
				groups.append(PackedInt32Array())
			for t: int in range(0, ix.size(), 3):
				groups[int(pick.call(verts[ix[t]], verts[ix[t + 1]], verts[ix[t + 2]]))].append_array(ix.slice(t, t + 3))
			for g: int in range(1, groups.size()):
				if not groups[g].is_empty():
					changed = true
					parts.append([g, groups[g]])
			if not parts.is_empty():
				arrays[Mesh.ARRAY_INDEX] = groups[0]
				split = true
		if split:
			if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				out.surface_set_material(out.get_surface_count() - 1, mat)
		else:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			out.surface_set_material(out.get_surface_count() - 1, mat)
		for part: Array in parts:
			var extra: Array = arrays.duplicate()
			extra[Mesh.ARRAY_INDEX] = part[1]
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, extra)
			var m := StandardMaterial3D.new()
			m.resource_name = names[int(part[0]) - 1]
			out.surface_set_material(out.get_surface_count() - 1, m)
	if not changed:
		out = mesh
	_carved[key] = out
	return out


static func _carved_material(nm: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = nm
	match nm:
		"M_TrimTail":
			m.albedo_color = TAIL_DARK
			m.roughness = TAIL_ROUGHNESS
			m.metallic_specular = TAIL_SPECULAR
			m.clearcoat_enabled = true
			m.metallic = 0.5
			m.clearcoat = 0.6
			m.clearcoat_roughness = 0.2
		"M_TrimTip":
			m.vertex_color_use_as_albedo = true
			m.metallic = 0.0
			m.metallic_specular = TIP_SPECULAR
			m.roughness = TIP_ROUGHNESS
		"M_Grille":
			_grille_look(m)
	return m


## A woven mesh by object-space projection: a dark hole in a lighter wire grid with a bump on the wires, 3 cm cells.
static func _grille_look(m: StandardMaterial3D) -> void:
	const N: int = 32
	var alb := Image.create(N, N, false, Image.FORMAT_RGB8)
	var nrm := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y: int in N:
		for x: int in N:
			var dx: float = absf((x + 0.5) / N - 0.5) * 2.0  # 0 centre of the cell, 1 on the wire
			var dy: float = absf((y + 0.5) / N - 0.5) * 2.0
			var wire: float = smoothstep(0.62, 0.86, maxf(dx, dy))
			alb.set_pixel(x, y, Color(0.02, 0.02, 0.022).lerp(Color(0.42, 0.43, 0.46), wire))
			var nx: float = signf((x + 0.5) / N - 0.5) * smoothstep(0.55, 0.9, dx) * wire * -0.7
			var ny: float = signf((y + 0.5) / N - 0.5) * smoothstep(0.55, 0.9, dy) * wire * 0.7
			var n := Vector3(nx, ny, 1.0).normalized()
			nrm.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	alb.generate_mipmaps()
	nrm.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(alb)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(nrm)
	m.normal_scale = 1.0
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = Vector3(33.0, 33.0, 33.0)
	m.texture_repeat = true
	m.metallic = 0.7
	m.roughness = 0.4
	_grazing_filter(m)


static var _reverse_split: Dictionary[Mesh, ArrayMesh] = {}


## Three licensed cars (Tenryu R, Cassira, Marlowe) model their reverse lamps with the head lamp material, so both burned
## as white-hot blocks under the tail lamps all race long. Those faces move to a surface of their own with a dark red lens.
## The same mesh comes back when a car has none. Split once per mesh, shared by every car that wears it.
static func _reverse_lamps_out(mesh: ArrayMesh) -> ArrayMesh:
	if mesh == null:
		return null
	if _reverse_split.has(mesh):
		return _reverse_split[mesh]
	var out := ArrayMesh.new()
	var rear: Array = []
	for s: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var mat: Material = mesh.surface_get_material(s)
		if mat != null and mat.resource_name == "M_LightFront" and arrays[Mesh.ARRAY_INDEX] != null:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var front_ix := PackedInt32Array()
			var rear_ix := PackedInt32Array()
			var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for t: int in range(0, ix.size(), 3):
				(rear_ix if minf(verts[ix[t]].z, minf(verts[ix[t + 1]].z, verts[ix[t + 2]].z)) < REVERSE_LAMP_Z_M else front_ix).append_array(ix.slice(t, t + 3))
			if not rear_ix.is_empty() and not front_ix.is_empty():
				rear = arrays.duplicate()
				rear[Mesh.ARRAY_INDEX] = rear_ix
				arrays[Mesh.ARRAY_INDEX] = front_ix
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(s, mat)
	if rear.is_empty():
		out = mesh
	else:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rear)
		var lens := StandardMaterial3D.new()
		lens.resource_name = "M_ReverseLamp"
		lens.albedo_color = Color(0.30, 0.02, 0.03)
		lens.roughness = 0.12
		lens.emission_enabled = true  # the light of the lamp beside it in the lens: not a black hole at night
		lens.emission = REAR_RED
		lens.emission_energy_multiplier = 0.12
		out.surface_set_material(out.get_surface_count() - 1, lens)
	_reverse_split[mesh] = out
	_reverse_split[out] = out
	return out


static func _build(nm: String, src: StandardMaterial3D, paint: Color, finish: int, part_colours: bool = false, tail_atlas: bool = false) -> StandardMaterial3D:
	var m: StandardMaterial3D = src.duplicate() as StandardMaterial3D
	m.resource_name = nm
	m.vertex_color_use_as_albedo = false  # set here, not by the importer (it turns it on for every surface with COLOR_0)
	match nm:
		"M_Paint":
			m.albedo_color = paint
			m.metallic = paint_metallic(paint, finish)
			m.roughness = PAINT_ROUGHNESS
			m.roughness_texture = _tex_file("car_flake_roughness.png")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.clearcoat_enabled = true
			m.clearcoat = PAINT_CLEAR
			m.clearcoat_roughness = PAINT_CLEAR_ROUGHNESS
			m.normal_enabled = true
			m.normal_texture = _tex_file("car_flake_normal.png")  # orange peel + flake, one map
			m.normal_scale = PAINT_PEEL_SCALE if finish == FINISH_SOLID else PAINT_FLAKE_SCALE
			m.uv1_scale = Vector3(PAINT_FLAKE_TILING, PAINT_FLAKE_TILING, 1.0)
			m.rim_enabled = finish == FINISH_PEARL  ## pearl: grazing sheen on the body
			m.rim = PAINT_PEARL_RIM
		"M_Pillar":
			m.clearcoat_enabled = true
			m.clearcoat = PAINT_CLEAR
			m.clearcoat_roughness = PAINT_CLEAR_ROUGHNESS
		"M_Chrome":
			m.metallic = 1.0
			m.roughness = CHROME_ROUGHNESS
		"M_Tire":
			m.roughness = TIRE_ROUGHNESS
			m.roughness_texture = _tex_file("car_rubber_roughness.png")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		"M_Trim":
			m.roughness = TRIM_ROUGHNESS
			m.normal_enabled = true
			m.normal_texture = _tex_file("car_grain_normal.png")
			m.normal_scale = TRIM_GRAIN_SCALE
		"M_Rim":
			m.albedo_color = DEFAULT_RIM
			m.metallic = RIM_METALLIC  # 0.5 since the day sky mirrored blue; the day ground half is street-dark now (2026-11-28)
			m.roughness = RIM_ROUGHNESS
			m.roughness_texture = _tex_file("car_brushed_roughness.png")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.anisotropy_enabled = true
			m.anisotropy = RIM_ANISOTROPY
		"M_Glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY  ## no depth write: the interior behind shows through
			m.metallic = 0.0
			# Smoked glass: dark, a reduced specular so a bright ceiling bar does not turn the whole
			# windscreen into a white plate, and a roughness map so the reflections break into streaks.
			m.albedo_color = GLASS_TINT
			m.metallic_specular = GLASS_SPECULAR
			m.roughness = GLASS_ROUGHNESS
			m.roughness_texture = _glass_streak_map()
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = GLASS_STREAK_SCALE
			m.rim_enabled = true  ## Fresnel-like edge sheen: the glass reads as glass, not a black plate
			m.rim = GLASS_RIM
			m.rim_tint = 0.4
			m.render_priority = 1  ## draw after opaque, so the glass sits over the interior
		"M_Lens":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			m.albedo_color = Color(1.0, 1.0, 1.0, LENS_ALPHA)
			m.roughness = 0.05  ## clear glass by day: crisp reflections, not a frosted lens
			m.metallic_specular = 0.9
			m.render_priority = 1
		"M_LightRear":
			m.emission_enabled = true
			m.emission = REAR_RED
			m.emission_energy_multiplier = REAR_REST
			if tail_atlas:  # day picture as albedo, the lit picture times the red as the glow
				m.albedo_color = LENS_SMOKE
				m.albedo_texture = _tex_file("tail_atlas_day.jpg")
				m.emission_texture = _tex_file("tail_atlas_lit.jpg")
				m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				m.texture_repeat = false
				_grazing_filter(m)  # thin LED strips on a lamp that wraps round the corner
		"M_LightFront":
			m.emission_enabled = true
			m.emission_energy_multiplier = maxf(m.emission_energy_multiplier, FRONT_LAMP)  ## hot core of the projector
			# a lit lamp that is not one flat white: a cell lens (bright cores, darker joints) by object-space projection, the models carry no lens UVs
			m.albedo_color = LENS_ALBEDO
			m.vertex_color_use_as_albedo = false
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_texture = _lens_cell_map()
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(LENS_CELLS_PER_M, LENS_CELLS_PER_M, LENS_CELLS_PER_M)
		"M_Interior":
			# quilted upholstery, object-space triplanar (most interiors have no UVs)
			m.albedo_color = Color(0.85, 0.85, 0.85)
			m.albedo_texture = _tex_file("car_interior_quilt.jpg")
			m.roughness = 0.7
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(3.0, 3.0, 3.0)  # one tile = 33 cm, a diamond about 4 cm
			_grazing_filter(m)  # seats and dash through the glass, mostly edge-on (also the grain of a part-coloured interior)
		"M_Plate":
			_grazing_filter(m)  # the number picture from the GLB, read from the chase camera at a flat angle
		"M_Carbon":
			m.clearcoat_enabled = true
			m.clearcoat = CARBON_CLEAR
			m.clearcoat_roughness = CARBON_CLEAR_ROUGHNESS
		"M_Wood":
			# varnished woodie panels: the part's own tone (vertex colour) times a grain picture, under a deep clear coat.
			# Object-space triplanar (the licensed cars have no UVs); grain along the car's length on sides and tailgate.
			m.albedo_texture = _tex_file("car_wood_grain.jpg")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(WOOD_TILING, WOOD_TILING, WOOD_TILING)
			m.roughness = 0.42
			m.metallic = 0.0
			m.clearcoat_enabled = true
			m.clearcoat = PAINT_CLEAR
			m.clearcoat_roughness = PAINT_CLEAR_ROUGHNESS
			_grazing_filter(m)
	if part_colours:
		_use_part_colours(m, nm)
	return m


## The mesh carries each part's own colour (the source model's material colours) as a vertex colour, so the albedo is
## white and the vertex colour does the work. M_Rim and M_Paint are the exceptions: their vertex colour is a shade under
## the colour the player picks (rim: 1 = the main alloy, darker = caps, nuts and the inner barrel; paint: 1 = the body,
## darker = the maker's livery stripes, paint_shade in the vehicle config).
static func _use_part_colours(m: StandardMaterial3D, nm: String) -> void:
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = false  # glTF COLOR_0 is linear
	if nm == "M_Rim" or nm == "M_Paint":
		return
	m.albedo_color = Color.WHITE
	if nm == "M_Interior":
		m.albedo_texture = null  # the quilt picture is black cloth: it would hide the seat and dash colours
		m.normal_enabled = true  # fine leather grain instead, object-space (these interiors have no UVs)
		m.normal_texture = _tex_file("car_grain_normal.png")
		m.normal_scale = INTERIOR_GRAIN_SCALE
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(INTERIOR_GRAIN_TILING, INTERIOR_GRAIN_TILING, INTERIOR_GRAIN_TILING)


## Tyre picture (sidewall ring, tread in the middle) projected in wheel-local space: it turns with the wheel and needs
## no UVs, so every car model gets it. Only for meshes whose origin is the wheel centre (nodes named wheel_*).
static func _tyre_photo(m: StandardMaterial3D, diameter: float) -> StandardMaterial3D:
	m.albedo_color = TIRE_ALBEDO  # the picture alone read as tan rubber under warm night lamps
	m.albedo_texture = _tex_file("car_tyre_face.jpg")
	m.normal_enabled = true
	m.normal_texture = _tex_file("car_tyre_face_normal.png")
	m.normal_scale = 1.0
	m.metallic_specular = TIRE_SPECULAR  # the dusty grey-blue sheen on day sidewalls was grazing specular, not the albedo
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 8.0  # hard switch between sidewall and tread projections
	var k: float = 1.0 / maxf(diameter, 0.1)
	m.uv1_scale = Vector3(k, k, k)
	m.uv1_offset = Vector3(0.5, 0.5, 0.5)
	return _grazing_filter(m)  # the tread runs away from the camera on every wheel


## 2x2 twill weave in object space (three-way projection): for carbon surfaces that carry no UVs.
static func _carbon_weave(m: StandardMaterial3D) -> StandardMaterial3D:
	m.albedo_color = Color.WHITE
	m.albedo_texture = _tex_file("car_carbon_weave.png")
	m.normal_enabled = true
	m.normal_texture = _tex_file("car_carbon_normal.png")
	m.normal_scale = CARBON_WEAVE_SCALE
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0  # a narrow blend: two weaves on top of each other read as noise
	m.uv1_scale = Vector3(CARBON_TILING, CARBON_TILING, CARBON_TILING)
	return _grazing_filter(m)  # splitters, sills and diffusers lie flat to the view


## Mipmaps plus anisotropic filtering at the viewport's level (GraphicsPreset.anisotropy: 16x on Medium and High, 4x on
## Low). For the textured materials that are seen at grazing angles; the BaseMaterial3D default is linear with mipmaps only.
static func _grazing_filter(m: StandardMaterial3D) -> StandardMaterial3D:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## LED rows on a rear lamp without UVs: the LED map times the lens red as albedo and times the lamp red as glow, by
## object-space projection (the lamp is rigid on the body). The three projections cannot print two patterns over each
## other, whatever the blend: rear and side faces read the same row at the same height (the map's rows run along U, and
## the side reads one fixed column inside a segment), and with a depth scale of zero an upward face reads one fixed row,
## _led_top_v, so it shows the segment joints of the rear face and no rows. lamp is the box of the car's lights_rear
## mesh, which holds every rear lamp piece of the car: a bar is centred on that box's height. A car whose lamp is one
## light bar so shows one whole bar and not two halves round a dark middle; a piece at another height gets the phase its
## height gives it (review probe 2026-12-03: noctra_regent's 1 cm high stop lamp sits at v 0.83, mostly in a gap).
static func _led_lamp(m: StandardMaterial3D, lamp: AABB) -> void:
	var map: ImageTexture = _led_map()
	var rows: float = 1.0 / LED_ROW_PITCH_M
	m.albedo_color = LED_LENS
	m.albedo_texture = map
	m.emission_texture = map
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.texture_repeat = true
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_triplanar_sharpness = LED_SHARPNESS
	m.uv1_scale = Vector3(1.0 / LED_SEGMENT_M, rows, 0.0)
	# x: a segment centred on the car's centre line, so left and right lamps mirror; y: a bar centred on the lamp
	# (the engine reads the rear face at v = -(y * rows + offset.y), the bar sits at v = 0.5); z: the upward faces' row
	m.uv1_offset = Vector3(0.5, fposmod(0.5 - lamp.get_center().y * rows, 1.0), _led_top_v)
	_grazing_filter(m)


## One LED segment per tile: a soft-edged bright bar across U (the row), dark above and below it, with a soft dark joint
## at the tile's left and right edge (the end of the segment). Half-float and divided by its own mean, for two reasons:
## - the mean is 1 at every mip level down to the 1 x 1 one (0.9998 at full size and 0.9985 at 1 x 1 after half-float
##   rounding, tests/test_car_materials.gd): a lamp emits the same light as the uniform lamp it replaces (REAR_REST and
##   REAR_BRAKE were tuned on that) and settles to that lamp with distance, while up close the bars stand above it
##   (2.17) and the gaps below (0.22);
## - a float texture is read as stored. An 8-bit RGB one is decoded from sRGB when it is the emission or albedo texture,
##   and generate_mipmaps() averages the stored values, so its small mips would glow about a quarter darker than its
##   bars and gaps do together (0.76 of the mean for this profile): the lamp would dim as the car drives away.
static func _led_map() -> ImageTexture:
	if _led_tex != null:
		return _led_tex
	var w: int = LED_MAP_SIZE.x
	var h: int = LED_MAP_SIZE.y
	var level := PackedFloat32Array()
	level.resize(w * h)
	var row_sum := PackedFloat32Array()
	row_sum.resize(h)
	var total: float = 0.0
	for y: int in h:
		var bar: float = 1.0 - smoothstep(LED_BAR_CORE * 0.5, LED_BAR_CORE * 0.5 + LED_BAR_EDGE, absf((y + 0.5) / h - 0.5))
		for x: int in w:
			var u: float = (x + 0.5) / w
			var joint: float = smoothstep(LED_SEGMENT_GAP * 0.5, LED_SEGMENT_GAP * 0.5 + LED_SEGMENT_EDGE, minf(u, 1.0 - u))
			var v: float = lerpf(LED_GAP_LEVEL, 1.0, bar * joint)
			level[y * w + x] = v
			row_sum[y] += v
		total += row_sum[y]
	var gain: float = float(w * h) / total
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBAH)
	for y: int in h:
		for x: int in w:
			var v: float = level[y * w + x] * gain
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	img.generate_mipmaps()  # a plain box filter on the stored floats: every level keeps the mean
	# The row an upward face reads: on the bar's upper soft edge, where the row mean crosses the map mean (1 after the
	# gain), found between two texel rows as the bilinear filter will read it.
	_led_top_v = 0.5
	for y: int in h >> 1:
		var a: float = row_sum[y] * gain / w
		var b: float = row_sum[y + 1] * gain / w
		if a <= 1.0 and b > 1.0:
			_led_top_v = (y + 0.5 + (1.0 - a) / (b - a)) / h
			break
	_led_tex = ImageTexture.create_from_image(img)
	return _led_tex


## Procedural maps from tools/gen_car_textures.py (original, project-owned). Loaded once, shared by every car.
static func _tex_file(file: String) -> Texture2D:
	if not _tex.has(file):
		_tex[file] = load("res://assets/vehicles/shared/" + file) as Texture2D
	return _tex[file]


## One cell of the head lamp lens: a bright core falling off to the edge, a dark joint ring. Tiles (one cell per tile).
static func _lens_cell_map() -> ImageTexture:
	if _lens_cells != null:
		return _lens_cells
	var n: int = 64
	var img: Image = Image.create(n, n, false, Image.FORMAT_L8)
	for y: int in n:
		for x: int in n:
			var d: float = maxf(absf((float(x) + 0.5) / n * 2.0 - 1.0), absf((float(y) + 0.5) / n * 2.0 - 1.0))
			var v: float = lerpf(LENS_CELL_CORE, LENS_CELL_EDGE, smoothstep(0.25, 0.85, d))
			if d > 0.86:
				v = LENS_CELL_JOINT
			img.set_pixel(x, y, Color(v, v, v))
	_lens_cells = ImageTexture.create_from_image(img)
	return _lens_cells


## Vertical streak map for glass roughness: constant down each column, random across. Red channel 0.6..1.0.
static func _glass_streak_map() -> ImageTexture:
	if _glass_streaks != null:
		return _glass_streaks
	var size: int = 32
	var img: Image = Image.create(size, size, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # fixed, so every run and every car gets the same streaks
	for x: int in size:
		var v: float = 0.6 + 0.4 * rng.randf()
		if rng.randf() < 0.25:
			v = 1.0  # a few columns at the top of the range: stronger streak contrast
		for y: int in size:
			img.set_pixel(x, y, Color(v, v, v))
	_glass_streaks = ImageTexture.create_from_image(img)
	return _glass_streaks


static func _mesh_instances(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	return out


static func _each_material(root: Node, nm: String, fn: Callable) -> void:
	for mi: MeshInstance3D in _mesh_instances(root):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m != null and m.resource_name == nm:
				fn.call(m)
