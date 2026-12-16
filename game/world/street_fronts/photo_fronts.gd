class_name PhotoFronts
extends StreetFronts
## Buildings with photo-textured fronts on the first-row frontages of a track: each kit building is replaced (its
## collider and occluder stay) by a row of plain bodies whose street face carries one building of a straight-on facade
## picture (res://assets/world/kits/photo_fronts/, generated for this project, see ASSET_MANIFEST.json and
## docs/art/PHOTO_TEXTURE_PIPELINE.md). A body is about 30 triangles and the bodies of one frontage are merged into one
## mesh per picture, so the rows need no LODs. At night the night picture of the same facade is the glow map.

const ATLAS_DIR: String = "res://assets/world/kits/photo_fronts/"
const HOUSES_PER_ATLAS: int = 4  ## buildings side by side in one picture, 384 x 1024 px each
const PUSH_MAX_M: float = 6.0  ## a frontage whose corner reaches the lanes steps back up to this much
## Per track (key = part of the track scene path): its layout file and its groups. A group serves the kit buildings whose
## asset name starts with one of "match" (empty = every building no earlier group took): pictures (<name>.jpg and
## <name>_night.jpg), the size of one building of a picture, its depth and its roof rise (0 = flat roof). "textured" puts
## plaster walls and tile roofs on the side, back and roof planes (metre UVs), instead of the plain vertex colours.
## Optional per-group keys: "setback" (step back from the front line, SETBACK_MAX_M) and "height_vary" (roofline break,
## HEIGHT_VARY) let a dense old quarter and a modern office row read differently; "shop" is the 3D storefront share;
## "storeys" is the number of storeys above the shop band (WALL_STOREYS). "s_before" (m of lap) also gives the group every
## building nearer the start than that, whatever its kind; "keep_aspect" makes the height follow the slot width halfway
## (the picture keeps most of its proportions, the roofline steps a little with the plot).
## "pbr" (Ortakoy pilot): the pictures that ship a PBR set (<name>_delit / _nrm / _pbr / _lights.jpg, all optional, see
## build_facade_pbr.py) use it, and their houses get the bays, balconies, awnings and blade signs of facade_relief.json.
const SETS: Dictionary = {
	# Bogaz: the six Ortakoy elevations (three storeys, 6.6 m wide, no painted sign board: awning and blade sign only)
	# take every frontage from the grid to past the first bend (s_before), so the start reads as one Ortakoy street; further
	# on two kit kinds keep them, mixed along the shore with the two older pictures. 512 x 1024 px a house: 6.6 by 13.2 m
	# (13.6 stretched it 3 %), and keep_aspect scales the height with the slot width halfway. One eave line within a
	# frontage and a shallow setback: steps between neighbours bared tall brick party walls (round 2 review).
	# "near_back_m": back-row impostors (building_lod2_only, the painted LOD2 box that is the only model of a second-row
	# building) closer to the road than this get the same row houses as the first row: 17 of them stand 19-22 m off the
	# road, the next 39 m, so at speed they were the nearest buildings and read as flat white or blue-grey boxes.
	"istanbul_bogaz": {"near_back_m": 30.0, "open_back_s": Vector2(836.0, 895.0), "layout": "res://assets/world/istanbul_bogaz/istanbul_bogaz_layout.json", "groups": [
		{"match": ["bld_ahsap_row_b", "bld_yali_b"], "s_before": 860.0, "keep_aspect": true, "atlases": ["ortakoy_row_01", "ortakoy_row_02"], "w": 6.6, "h": 13.2, "storeys": 3, "depth": 7.0, "roof": 2.5, "textured": true, "wall_tex": "red_brick_plaster_patch_02", "wall": Color(0.62, 0.6, 0.58), "wall_sat": 0.85, "wall_gain": 1.8, "wall_uv": 2.4, "wall_fx": true, "shop": 0.25, "stone": Color(0.62, 0.57, 0.5), "night_look": true, "facade_depth": true, "setback": 0.12, "height_vary": 0.0, "pbr": true},
		{"match": [], "atlases": ["facade_row_01", "facade_row_02"], "w": 5.4, "h": 14.4, "depth": 7.0, "roof": 1.7, "textured": true, "wall_tex": "red_brick_plaster_patch_02", "wall": Color(0.62, 0.6, 0.58), "wall_sat": 0.85, "wall_gain": 1.8, "wall_uv": 2.4, "wall_fx": true, "shop": 0.22, "stone": Color(0.62, 0.57, 0.5), "signs": true, "night_look": true, "facade_depth": true, "setback": 0.36, "height_vary": 0.1, "pbr": true}]},
	# Karakoy - Galata: the market blocks get the brick apartment and the neon-sign pictures (eight houses, so a block
	# never shows a house twice), the bank street slots the office pictures, and only the wooden rows around the tower
	# square keep the bay-window pictures the Ortakoy track uses. The market row is the most irregular of the city (a
	# deep setback spread, a broken roofline, smaller shop fronts); the bank street is a clean stone row.
	# Galata concept pass (2026-12-11, concept 02_Galata): the bank street and the wooden rows take the two Galata rows (stone and
	# terracotta houses with a cumba, iron balcony, arched cafe or antique shop, build_galata_rows.py; their bays and balconies
	# come from game/world/istanbul_galata/galata_relief.json through GalataFronts), same size in both groups (one material per
	# picture), with the Bogaz night look (warm street wash, more lit rooms: the left row read black); the market blocks keep only the brick market picture (the neon-board picture read as a modern strip).
	"istanbul_galata": {"layout": "res://assets/world/istanbul_galata/istanbul_galata_layout.json", "groups": [
		{"match": ["bld_market"], "atlases": ["market_row_01"], "w": 6.6, "h": 17.6, "depth": 8.0, "roof": 0.0, "textured": true, "wall_tex": "brick_wall_006", "roof_tex": "bitumen", "wall": Color(0.62, 0.6, 0.58), "wall_sat": 0.75, "wall_gain": 1.5, "wall_uv": 1.6, "wall_fx": true, "shop": 0.2, "stone": Color(0.5, 0.46, 0.42), "facade_depth": true, "setback": 0.3, "height_vary": 0.12},
		{"match": ["bld_yali"], "atlases": ["galata_row_02", "galata_row_01"], "w": 9.0, "h": 14.2, "storeys": 3, "depth": 8.0, "roof": 0.0, "textured": true, "wall_tex": "red_brick_plaster_patch_02", "roof_tex": "bitumen", "wall": Color(0.62, 0.58, 0.52), "wall_sat": 0.7, "wall_gain": 1.7, "wall_uv": 2.4, "wall_fx": true, "shop": 0.25, "stone": Color(0.55, 0.5, 0.44), "night_look": true, "facade_depth": true, "setback": 0.25, "height_vary": 0.08, "pbr": true},
		{"match": [], "atlases": ["galata_row_01", "galata_row_02"], "w": 9.0, "h": 14.2, "storeys": 3, "depth": 8.0, "roof": 0.0, "textured": true, "wall_tex": "red_brick_plaster_patch_02", "roof_tex": "bitumen", "wall": Color(0.62, 0.58, 0.52), "wall_sat": 0.7, "wall_gain": 1.7, "wall_uv": 2.4, "wall_fx": true, "shop": 0.25, "stone": Color(0.55, 0.5, 0.44), "night_look": true, "facade_depth": true, "setback": 0.25, "height_vary": 0.08, "pbr": true}]},
	# Maslak: the office towers (the bld_mt_* kit since 6d5d451b, bld_downtown_* before) take the 66.7 m tower picture;
	# only the mid-rise bld_mt_mid_* fall through to the 21 m street rows. Without the bld_mt_ prefixes every tower became
	# a 21 m row and the Maslak street canyon was lost (golden pairs 5beffe7b against 815b4b2f, tod_tracks_maslak_*).
	# Corporate plaza, not an old quarter: towers are flush and even, the street rows barely step back and carry few shops.
	# Round 2 (2026-12-11): the side walls at 0.6 x 1.9 read as pale stone slabs between the glass fronts (street-end pier in
	# maslak_day_low); a darker cool concrete sits with the curtain walls. Fix round: 0.34-0.40 crushed them to 2-8 of 255 at night
	# (flat black slabs, the vertex colour is the same day and night); 0.46-0.52 keeps the concrete grain after dark.
	# Round 3: neon_row_01 put a neon arcade (game cabinets) beside the start straight; maslak_row_02 (build_maslak_rows_02.py)
	# is four glass offices over lit lobbies, modern_row_01 stays for variety. Fix round: the 3D storefront (shop 0.18) laid a pale
	# cornice and a stepped fascia across the pictured lobby glass (0.22 only moved the step); both pictures carry a clean lobby.
	"istanbul_maslak": {"layout": "res://assets/world/istanbul_maslak/istanbul_maslak_layout.json", "groups": [
		{"match": ["bld_downtown", "bld_mt_chamfer", "bld_mt_drum", "bld_mt_slab", "bld_mt_sloped", "bld_mt_stepped", "bld_mt_twin", "bld_mt_twist"], "room": "boutique", "atlases": ["tower_row_01"], "glass_reflect": 0.85, "day_cool": 0.85, "relief": 0.2, "no_podium": true, "w": 25.0, "h": 66.7, "depth": 20.0, "roof": 0.0, "textured": true, "wall_tex": "concrete_wall_006", "roof_tex": "bitumen", "wall": Color(0.46, 0.48, 0.52), "wall_sat": 0.5, "wall_gain": 1.6, "wall_uv": 3.0, "shop": 0.12, "stone": Color(0.36, 0.36, 0.37), "stone_tex": "marble_01", "setback": 0.1, "height_vary": 0.03},
		{"match": [], "atlases": ["maslak_row_02", "modern_row_01"], "relief": 0.2, "day_cool": 0.85, "w": 8.0, "h": 21.3, "depth": 9.0, "roof": 0.0, "textured": true, "wall_tex": "concrete_wall_006", "roof_tex": "bitumen", "wall": Color(0.46, 0.48, 0.52), "wall_sat": 0.5, "wall_gain": 1.6, "wall_uv": 3.0, "shop": 0.0, "stone": Color(0.45, 0.44, 0.43), "stone_tex": "marble_01", "facade_depth": true, "setback": 0.25, "height_vary": 0.06}]},
	# Yildirim (Bayrampasa): hillside apartment blocks from two generated elevations (yildirim_facades/, packed with
	# repainted variants by build_yildirim_rows.py): concrete balconies, AC units, dishes and bay windows over a coffee-house
	# or bakery front. 10.5 by 15.75 m keeps the 2:3 elevation; plain plaster party walls with a modern window grid, flat
	# bitumen roofs, a broken roofline and a ragged setback; warm shop light after dark, as the concept's kiraathane front.
	# No 3D storefront or depth kit (shop 0, as Dolapdere): its fascia took the glass under the awning forward of the
	# recessed glass (a step tear across the cafe), and the kit bays doubled the picture's own balconies. Five storeys from
	# the pavement on the party walls; a tighter setback and roofline bared fewer of them (fix round review).
	"istanbul_yildirim": {"layout": "res://assets/world/istanbul_yildirim/istanbul_yildirim_layout.json", "groups": [
		{"match": [], "keep_aspect": true, "atlases": ["yildirim_row_01", "yildirim_row_02"], "w": 10.5, "h": 15.75, "storeys": 5, "depth": 10.0, "roof": 0.0, "textured": true, "wall_tex": "grey_plaster_03", "roof_tex": "bitumen", "wall": Color(0.56, 0.53, 0.5), "wall_sat": 0.45, "wall_gain": 1.55, "wall_uv": 2.2, "wall_fx": true, "wall_style": 1.0, "shop": 0.0, "stone": Color(0.5, 0.47, 0.43), "night_look": true, "setback": 0.12, "height_vary": 0.04, "pbr": true}]},
	# Dolapdere: the old wooden house kit (bld_ddh_*) on the start straight read as a Bogaz quarter; the concept is worn
	# three- and four-storey concrete blocks over car workshops. They take the Dolapdere elevations (lit garage bay in the
	# picture's ground floor, build_dolapdere_rows.py); the workshop sheds (bld_dd_f*) and tall blocks keep the kit.
	# No 3D storefront (shop 0): the picture's bay and shutters are the ground floor. Flat roofs, a rough setback.
	"istanbul_dolapdere": {"layout": "res://assets/world/istanbul_dolapdere/istanbul_dolapdere_layout.json", "groups": [
		{"match": ["bld_ddh"], "keep_aspect": true, "atlases": ["dolapdere_row_01"], "w": 6.6, "h": 13.2, "storeys": 3, "depth": 9.0, "roof": 0.0, "textured": true, "wall_tex": "grey_plaster_03", "roof_tex": "bitumen", "wall": Color(0.58, 0.56, 0.52), "wall_sat": 0.5, "wall_gain": 1.6, "wall_uv": 2.2, "shop": 0.0, "setback": 0.3, "height_vary": 0.1}]},
	"city_01": {"layout": "res://assets/world/city_01/city_01_layout.json", "groups": [
		{"match": ["bld_downtown"], "atlases": ["tower_row_01"], "glass_reflect": 0.85, "w": 25.0, "h": 66.7, "depth": 20.0, "roof": 0.0, "textured": true, "wall_tex": "concrete_wall_006", "roof_tex": "bitumen", "wall": Color(0.6, 0.6, 0.6), "wall_sat": 0.5, "wall_gain": 1.9, "wall_uv": 3.0, "shop": 0.12, "stone": Color(0.36, 0.36, 0.37), "stone_tex": "marble_01"},
		{"match": ["bld_waterfront", "bld_parking"], "atlases": [], "w": 1.0, "h": 1.0, "depth": 1.0, "roof": 0.0},
		{"match": [], "atlases": ["neon_row_01", "market_row_01"], "w": 6.6, "h": 17.6, "depth": 8.0, "roof": 0.0, "textured": true, "wall_tex": "brick_wall_006", "roof_tex": "bitumen", "wall": Color(0.62, 0.6, 0.58), "wall_sat": 0.55, "wall_gain": 1.5, "wall_uv": 1.6, "wall_fx": true, "wall_style": 1.0, "shop": 0.22, "stone": Color(0.5, 0.46, 0.42), "facade_depth": true}]},
}
const EAVE_M: float = 0.8  ## a pitched roof comes this far out over the street face
const FASCIA_M: float = 0.22  ## the board under the roof front edge; the soffit runs back from it under the eave
const FACADE_SHADER: Shader = preload("res://world/street_fronts/photo_facade.gdshader")
const WALL_TEX: String = "res://assets/textures/cc0/clay_plaster/basecolor.jpg"
const WALL_NRM: String = "res://assets/textures/cc0/clay_plaster/normal.jpg"
const ROOF_TEX: String = "res://assets/world/kits/istanbul/textures/roof_tile_basecolor.png"
const ROOF_COLOUR: Color = Color(0.2, 0.07, 0.045)  ## linear terracotta (pitched roofs)
const FLAT_ROOF_COLOUR: Color = Color(0.12, 0.12, 0.13)  ## linear bitumen grey (flat roofs)
const ROOF_ALPHA: float = 0.5  ## vertex alpha of a roof plane: the shader roof band (0 wall, 1 street face)
const SOFFIT_COLOUR: Color = Color(0.12, 0.09, 0.07)  ## linear shadowed underside of the eave
const WALL_COLOUR: Color = Color(0.52, 0.48, 0.43)  ## linear warm stone-grey plaster: side and back walls of textured groups (0.45/0.40/0.34 read as mustard with the ochre texture)
const PLAIN_WALL_COLOUR: Color = Color(0.3, 0.27, 0.23)  ## the same walls in the groups without a texture
const ID_BUCKETS: int = 16  ## per-house id values (UV2.x): wall_fx groups build one body per picture house and id, so no two neighbours share a paint, window module or lit level
const WALL_STOREYS: int = 4  ## storeys above the shop band in the facade pictures (wall_fx window grid)
const WALL_UV_M: float = 2.5  ## metres per texture repeat on walls
const ROOF_UV_M: float = 1.0  ## metres per texture repeat on roofs
const NIGHT_GLOW: float = 1.6
const SUNSET_GLOW: float = 0.7
const SHOP_LOD_END_M: float = 55.0  ## the 3D storefront (most of a house's triangles) is near-field: beyond it the picture's shop band shows
const SHOP_FADE_M: float = 7.0
const SETBACK_MAX_M: float = 0.42  ## per-house step back from the front line: a row reads as separate houses, not one flat plane
const HEIGHT_VARY: float = 0.08  ## per-house height scale either way: the roofline breaks without a new mesh
const DEPTH_LEDGE_M: float = 0.16  ## how far the stone string courses stand proud of the wall
const DEPTH_CORNICE_M: float = 0.28
const GLASS_SHADER_3D: Shader = preload("res://world/street_fronts/storefront_glass.gdshader")
const INTERIOR_SHADER: Shader = preload("res://shaders/interior_mapping.gdshader")  ## group "room": a room atlas behind the glass
const INTERIOR_DIR: String = "res://assets/world/interiors/"
const TRIM_SHADER: Shader = preload("res://world/street_fronts/storefront_trim.gdshader")
const STONE_DIR: String = "res://assets/textures/cc0/"
const SHOP_NIGHT: float = 1.0
const SHOP_SUNSET: float = 0.55
const SIGN_TEX: String = "res://assets/world/kits/photo_fronts/shop_signs.png"  ## 12 original Turkish shop signs, tools/gen_shop_signs.py
const SIGN_ROWS: int = 12
const BLADE_TEX: String = "res://assets/world/kits/photo_fronts/shop_blades.png"  ## the same 12 shops as square hanging signs
const RELIEF_JSON: String = "res://assets/world/kits/photo_fronts/facade_relief.json"  ## where the bays, balconies and awnings sit in each picture
const BOGAZ_WASH: Color = Color(0.34, 0.19, 0.085)  ## linear: warm street light on the lower storeys (photo_facade street_wash)
const BOGAZ_SHOP_LIGHT: float = 2.3  ## shop interior emission at night (storefront_glass night_light, 1.6 elsewhere)
const NIGHT_TINT: Vector3 = Vector3(0.55, 0.5, 0.5)  ## unlit walls keep a little of the street warm light

var _night_look: bool = false  ## a group has night_look: warmer street light, brighter lit windows and walls after dark (Bogaz)
var _house_id: float = 0.0  ## UV2.x written into the house mesh being built (0 = no id)
## Lane ends (2026-12-14): through a hole in the first row the red and yellow boxes of the second and third row (39 to 100 m off the road) were the
## nearest buildings at speed. They get the row houses too. A hole is wider than LANE_GAP_M between two first-row houses, and
## from a moving car the view through it reaches LANE_PAST_M further on.
const LANE_GAP_M: float = 28.0
const LANE_PAST_M: float = 25.0
const LANE_BACK_M: float = 110.0
var _back_rows: int = 0  ## second-row impostors replaced by row houses (near_back_m), for the tests
var _hidden_instances: int = 0  ## MultiMesh instances taken out of the draw (wall units and back-row impostors), for the tests
var _back_hidden: Dictionary = {}  ## second-row batch (MultiMeshInstance3D) -> its instance indices to take out once every row is placed
var _facades: Array[ShaderMaterial] = []
var _sun_to: Vector3 = Vector3.UP  ## toward the sun of this hour, as CityBuilder aims it
var _relief: Dictionary = {}  ## facade index -> its facade_relief.json entry (pictures with a PBR set only)
var _relief_rows: Array = []  ## [world-to-row Transform3D, half width m, stepped back] of every row that has relief houses or stepped back
var _shop_glass: Array[ShaderMaterial] = []  ## storefront glass per picture (index as _facades): the picture's shop is the room
var _trims: Dictionary = {}  ## stone texture name -> storefront trim material
var _shop_info: Array = []  ## {"xf", "w"} of every placed house, for StreetProps
var _last_shop: Dictionary = {}  ## last elevation along each kerb, separately for the back row
var _blade_sites: Array[Vector2] = []
var _sign_sites: Dictionary = {}  ## atlas row -> shop positions
var props: StreetProps = null
var _groups: Array[Dictionary] = []  ## the track groups with "mats": indices into _facades of the shipped pictures


## True when this track has a picture set with at least one shipped picture.
static func has_set(track_scene_path: String) -> bool:
	for group: Dictionary in _set_for(track_scene_path).get("groups", []):
		if not _shipped(group).is_empty():
			return true
	return false


static func _set_for(track_scene_path: String) -> Dictionary:
	for key: String in SETS:
		if track_scene_path.contains(key):
			return SETS[key]
	return {}


## The pictures of a group that exist in this build.
static func _shipped(group: Dictionary) -> Array:
	return (group["atlases"] as Array).filter(func(n: Variant) -> bool: return ResourceLoader.exists(ATLAS_DIR + String(n) + ".jpg"))


## Spread load (the track is a CityBuilder with spread_build): setup() gives the frame back to the loading card after
## every SLICE_US of work (`if await _pause(): return`), so a 2 s setup is many short frames. A plain build never suspends.
const SLICE_US: int = 120000  ## a yield costs about 25 ms of frame on the desktop GPU run (40 ms slices added 10 to 15 % to the load); the longest frame stays under 0.3 s
var _spread: bool = false
var _slice_t0: int = 0
var phase_ms: Dictionary = {}  ## devtools: wall ms of the phases of setup (frames given back included): groups, rows, lights, props, detail
var _phase_t0: int = 0
var _yields: int = 0
var _yield_us: int = 0  ## time spent in the frames given back (devtools: phase_ms "yields" and "yield_ms")


func _mark(phase: String) -> void:
	var now: int = Time.get_ticks_usec()
	phase_ms[phase] = snappedf(float(now - _phase_t0) / 1000.0, 0.1)
	_phase_t0 = now


## Coroutine: true when the node left the tree meanwhile (the caller stops). Suspends only in a spread load, once the slice is used up.
func _pause(force: bool = false) -> bool:
	if not _spread:
		return false
	if not is_inside_tree():
		return true
	if not force and Time.get_ticks_usec() - _slice_t0 < SLICE_US:
		return false
	var y0: int = Time.get_ticks_usec()
	await get_tree().process_frame
	_slice_t0 = Time.get_ticks_usec()
	_yields += 1
	_yield_us += _slice_t0 - y0
	return not is_inside_tree()


func setup(track: Track, time_of_day_id: String) -> void:
	_tod = time_of_day_id
	var city: CityBuilder = track as CityBuilder
	_spread = city != null and city.spread_build
	_slice_t0 = Time.get_ticks_usec()
	_phase_t0 = _slice_t0
	var heading: Vector3 = track.get_tangent_at(0.0)
	_sun_to = TimeOfDay.preset(_tod).for_track(track.scene_file_path).sun_vector(rad_to_deg(atan2(heading.x, heading.z)))
	var found: Dictionary = _set_for(track.scene_file_path)
	if found.is_empty():
		return
	if await _load_groups(found["groups"]):
		return
	_mark("groups")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(found["layout"])))
	var kit: Array[Node3D] = _kit_roots(track)
	var fronts := Node3D.new()
	fronts.name = "Fronts"
	add_child(fronts)
	var back_nth: Dictionary = {}  # asset -> how many back-row buildings of it came before (their LOD2 instance index)
	var holes: Dictionary = _lane_holes(layout["instances"])
	for v: Variant in layout["instances"]:
		if await _pause():
			return
		var d: Dictionary = v
		if String(d["kind"]) == "building_lod2_only":
			var nth: int = int(back_nth.get(d["asset"], 0))
			back_nth[d["asset"]] = nth + 1
			if float(found.get("near_back_m", 0.0)) > 0.0:
				# open_back_s: the second rows of the waterfront between these track metres have no first row in front of them
				# from across the bay: four painted boxes beside the mosque in the first race. They get houses at any distance.
				var open_s: Vector2 = found.get("open_back_s", Vector2.ZERO)
				var s_m: float = float(d.get("s_offset_m", 0.0))
				var open: bool = String(d.get("side", "")) == "left" and s_m >= open_s.x and s_m <= open_s.y
				var lane: bool = (holes.get(d.get("side", ""), []) as Array).any(func(h: Vector2) -> bool: return s_m >= h.x and s_m <= h.y)
				_replace_back_row(track, d, nth, INF if open else (LANE_BACK_M if lane else float(found["near_back_m"])), fronts)
			continue
		if String(d["kind"]) != "building":
			continue
		var group: Dictionary = _group_for(String(d["asset"]), float(d.get("s_offset_m", INF)))
		if group.is_empty() or (group["mats"] as Array).is_empty():  # no picture for this kind of building: the kit stays
			continue
		var root: Node3D = _nearest_root(kit, String(d["asset"]), _vec(d["position"]))
		if root != null and not _replaced.has(root):  # second-row buildings have no first-row root: they stay
			_replace_with(group, track, root, d, fronts)
	_mark("rows")
	for batch: MultiMeshInstance3D in _back_hidden:  # after the loop: `nth` indices are layout order, a swap would shift them
		_hide_instances(batch, _back_hidden[batch])
	if _tod == "night" and not _shop_fronts.is_empty():
		_add_pools()
		_add_lights(layout)
	if await _pause(true):
		return
	_apply_time()
	_hide_wall_units(track)
	SIGN_SPACING.thin(track, _off_wall)
	if await _pause(true):
		return
	_mark("lights")
	props = StreetProps.new()
	props.name = "StreetProps"
	add_child(props)
	props.pause = _pause  # a yield point per house and per cell: the setup was one 0.2-0.5 s frame
	await props.setup(track, _shop_info, Settings.get_preset_id() == "low")
	if await _pause(true):
		return
	_mark("props")
	# Roofscape and street-level architecture of the rows: near-field only, merged per cell (one draw each).
	var detail := StreetDetail.new()
	detail.name = "StreetDetail"
	add_child(detail)
	if await _setup_detail(detail, Settings.get_preset_id() == "low"):
		return
	_mark("detail")
	phase_ms["detail_build_us"] = detail.build_us
	phase_ms["yields"] = _yields
	phase_ms["yield_ms"] = snappedf(float(_yield_us) / 1000.0, 1.0)


## StreetDetail.setup, in slices of a spread load: 0.2 to 1.7 s in one frame (Bogaz at night). It does its own two steps here: the
## roof pieces of every house (_dress), then one merged mesh per 120 m cell (_build, called once per cell on a one-cell view of _cells,
## so the nodes come out in the same order with the same names). A plain build calls setup() as before.
## shortcut: reaches into StreetDetail's privates; the clean fix is a yield point inside StreetDetail.setup (street_detail.gd),
## then this goes. test_dressing_spread_build pins that both ways build the same cells.
func _setup_detail(detail: StreetDetail, low: bool) -> bool:
	if not _spread:
		detail.setup(_shop_info, _tod, low)
		return false
	detail._low = low
	detail._mat = ShaderMaterial.new()
	detail._mat.shader = StreetDetail.SHADER
	detail._mat.set_shader_parameter("night", float(StreetDetail.NIGHT_GLOW.get(_tod, 0.0)))
	_mark("detail_start")
	for shop: Dictionary in _shop_info:
		detail._dress(shop)
		if await _pause():
			return true
	_mark("detail_dress")
	var cells: Dictionary = detail._cells
	for key: Vector2i in cells.keys():
		detail._cells = {key: cells[key]}
		detail._build()
		if await _pause():
			return true
	detail._cells = cells
	return false


func _load_groups(groups: Array) -> bool:  ## true: the node left the tree meanwhile
	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = POOL_SHADER
	_pool_mat.set_shader_parameter("tint", WARM)
	_pool_mat.set_shader_parameter("strength", POOL_STRENGTH)
	_pool_mat.set_shader_parameter("radius_m", POOL_RADIUS_M)
	var by_name: Dictionary = {}  # picture name -> index into _facades (a picture may serve two groups)
	for g: int in groups.size():
		var group: Dictionary = (groups[g] as Dictionary).duplicate()
		if "--diag-no-night-look" in OS.get_cmdline_user_args():  # A/B: the wave-5 look (no signs, wash or brighter shops)
			group.erase("signs")
			group.erase("night_look")
		var textured: bool = bool(group.get("textured", false))
		var mats: Array[int] = []
		for atlas_name: Variant in _shipped(group):
			if not by_name.has(atlas_name):
				var facade := ShaderMaterial.new()
				facade.shader = FACADE_SHADER
				facade.set_shader_parameter("albedo_tex", load(ATLAS_DIR + String(atlas_name) + ".jpg"))
				facade.set_shader_parameter("textured_walls", textured)
				facade.set_shader_parameter("glass_reflect", float(group.get("glass_reflect", 0.0)))
				facade.set_shader_parameter("day_cool", float(group.get("day_cool", 0.0)))
				if textured:
					var wt: String = String(group.get("wall_tex", ""))
					facade.set_shader_parameter("wall_tex", load(WALL_TEX if wt == "" else STONE_DIR + wt + "/basecolor.jpg"))
					facade.set_shader_parameter("wall_nrm", load(WALL_NRM if wt == "" else STONE_DIR + wt + "/normal.jpg"))
					var rt: String = String(group.get("roof_tex", ""))
					facade.set_shader_parameter("roof_tex", load(ROOF_TEX if rt == "" else STONE_DIR + rt + "/basecolor.jpg"))
					facade.set_shader_parameter("wall_saturation", float(group.get("wall_sat", 0.3)))
					facade.set_shader_parameter("wall_gain", float(group.get("wall_gain", 2.6)))
					facade.set_shader_parameter("wall_uv_m", float(group.get("wall_uv", WALL_UV_M)))
					if bool(group.get("wall_fx", false)):  # dressed party walls (photo_facade.gdshader dress_wall): windows, courses, drips, repeat-free brick
						var gh: float = float(group["h"])
						var shop_m: float = float(group.get("shop", 0.0)) * gh
						facade.set_shader_parameter("wall_fx", 1.0)
						facade.set_shader_parameter("wall_style", float(group.get("wall_style", 0.0)))  # 1: modern brick rows (no timber, shutters or cumba)
						facade.set_shader_parameter("half_w", float(group["w"]) / 2.0)
						facade.set_shader_parameter("wall_top_m", gh)
						facade.set_shader_parameter("storey_y0", shop_m)
						facade.set_shader_parameter("storey_h", (gh - shop_m) / float(group.get("storeys", WALL_STOREYS)))
				var night_path: String = ATLAS_DIR + String(atlas_name) + "_night.jpg"
				if ResourceLoader.exists(night_path):
					facade.set_shader_parameter("night_tex", load(night_path))
				var relief_path: String = ATLAS_DIR + String(atlas_name) + "_normal.png"
				if ResourceLoader.exists(relief_path):  # relief derived from the picture: recesses and trim catch the light
					facade.set_shader_parameter("normal_tex", load(relief_path))
					facade.set_shader_parameter("relief", float(group.get("relief", 1.0)))  # glass reads flat: Maslak sets 0.2
				var pbr_path: String = ATLAS_DIR + String(atlas_name) + "_pbr.jpg"
				if bool(group.get("pbr", false)) and ResourceLoader.exists(pbr_path) and "--diag-no-pbr" not in OS.get_cmdline_user_args():
					_use_pbr_set(facade, String(atlas_name), pbr_path)
				if bool(group.get("signs", false)):
					facade.set_shader_parameter("sign_tex", load(SIGN_TEX))
				facade.set_shader_parameter("uv_per_m", Vector2(1.0 / (float(HOUSES_PER_ATLAS) * float(group["w"])), 1.0 / float(group["h"])))
				by_name[atlas_name] = _facades.size()
				_facades.append(facade)
				var gl := ShaderMaterial.new()
				gl.shader = GLASS_SHADER_3D
				gl.set_shader_parameter("albedo_tex", facade.get_shader_parameter("albedo_tex"))
				gl.set_shader_parameter("night_tex", facade.get_shader_parameter("night_tex") if ResourceLoader.exists(night_path) else facade.get_shader_parameter("albedo_tex"))
				var room: String = String(group.get("room", ""))
				if room != "":  # interior mapping (docs/art/INTERIOR_MAPPING.md): the room atlas replaces the picture's shop
					gl.shader = INTERIOR_SHADER
					gl.set_shader_parameter("room_atlas", load(INTERIOR_DIR + room + ".png"))
					_update_room_quality(Settings.SECTION_GRAPHICS, gl)
					Settings.changed.connect(_update_room_quality.bind(gl))
				_night_look = _night_look or bool(group.get("night_look", false))
				if bool(group.get("night_look", false)):  # Bogaz: a continuous run of lit shops, not a third of them shuttered
					facade.set_shader_parameter("street_wash", BOGAZ_WASH)
					facade.set_shader_parameter("lit_share", 0.45)  # lit rooms on the dressed party walls (shader 0.4; 0.62 until 2026-12-14 glowed in every gap)
					# The second set of shops keeps a quieter, cooler interior beside the warm cafés.
					var quiet: bool = String(atlas_name).ends_with("_02")
					gl.set_shader_parameter("closed_share", 0.03)
					gl.set_shader_parameter("cool_share", 0.26 if quiet else 0.16)
					gl.set_shader_parameter("warm_vary", 1.0)
					gl.set_shader_parameter("night_light", BOGAZ_SHOP_LIGHT * (0.84 if quiet else 1.0))
					gl.set_shader_parameter("room_gain", 1.85 if quiet else 2.2)
				_shop_glass.append(gl)
				if await _pause():
					return true
			mats.append(int(by_name[atlas_name]))
		group["mats"] = mats
		var stone_name: String = String(group.get("stone_tex", "sandstone_blocks_08"))
		if float(group.get("shop", 0.0)) > 0.0 and not _trims.has(stone_name):
			var tm := ShaderMaterial.new()
			tm.shader = TRIM_SHADER
			tm.set_shader_parameter("stone_tex", load(STONE_DIR + stone_name + "/basecolor.jpg"))
			tm.set_shader_parameter("stone_nrm", load(STONE_DIR + stone_name + "/normal.jpg"))
			_trims[stone_name] = tm
		group["id"] = g
		group["meshes"] = []
		for h: int in HOUSES_PER_ATLAS:
			(group["meshes"] as Array).append(_house_mesh(h, group))
			if await _pause():
				return true
		if bool(group.get("wall_fx", false)):  # Bogaz: one body per house and id, the id seeds the shader's per-house look
			group["id_meshes"] = []
			for h: int in HOUSES_PER_ATLAS:
				var by_id: Array = []
				for b: int in ID_BUCKETS:
					by_id.append(_house_mesh(h, group, (float(b) + 0.5) / float(ID_BUCKETS)))
					if await _pause():
						return true
				(group["id_meshes"] as Array).append(by_id)
		_groups.append(group)
	return false


## The offline PBR set of a picture: de-lit base colour, sharper relief, roughness / opening / shade pack, varied night
## lights. Every map is optional; the relief geometry needs the pack and the picture's facade_relief.json entry.
func _use_pbr_set(facade: ShaderMaterial, atlas_name: String, pbr_path: String) -> void:
	facade.set_shader_parameter("pbr_tex", load(pbr_path))
	facade.set_shader_parameter("pbr", 1.0)
	facade.set_shader_parameter("sign_gain", 1.25)  # 1.7 burnt the boards to pale pink on the GPU frames
	facade.set_shader_parameter("wash_fall_m", 12.0)  # the shop and lamp light climbs the first floor: the upper walls read cold blue-grey at 9 m
	facade.set_shader_parameter("wash_floor", 0.1)
	for pair: Array in [["_delit.jpg", "albedo_tex"], ["_lights.jpg", "night_tex"], ["_nrm.jpg", "normal_tex"]]:
		if ResourceLoader.exists(ATLAS_DIR + atlas_name + String(pair[0])):
			facade.set_shader_parameter(String(pair[1]), load(ATLAS_DIR + atlas_name + String(pair[0])))
	if ResourceLoader.exists(ATLAS_DIR + atlas_name + "_nrm.jpg"):
		facade.set_shader_parameter("relief", 1.0)
	if ResourceLoader.exists(BLADE_TEX):
		facade.set_shader_parameter("blade_tex", load(BLADE_TEX))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RELIEF_JSON))
	if parsed is Dictionary and (parsed as Dictionary).has(atlas_name):
		_relief[_facades.size()] = parsed[atlas_name]  # the facade is appended right after this call


## The layout hangs AC units and box signs on the kit wall line: on a row with relief they float in front of the bays
## as black boxes, and an 8 m box sign ran across the Ortakoy awnings and canopies (the rows carry their own fascia and
## blade signs). Their MultiMesh instances on such a frontage are collapsed (the layout and the other tracks keep them).
## A near back-row building has no kit root: a bare Node3D at its layout transform stands in for it, and its LOD2 instance
## in the SecondRow batch (`nth` of its asset in layout order, as city_builder fills it) is taken out of the draw once the row
## is placed (_hide_instances); its collider stays. With the ends in the corridor the impostor stays.
## shortcut: the instance is found by layout order, not read back (a MultiMesh reads back as identity on the headless
## renderer); upgrade if second_row_cell_m is ever set on Bogaz, which renames the batches.
## Side -> track metres where the first row leaves a lane end open, and the second row stands in plain sight behind it.
static func _lane_holes(instances: Array) -> Dictionary:
	var rows: Dictionary = {}
	for d: Dictionary in instances:
		if String(d["kind"]) == "building":
			(rows.get_or_add(d.get("side", ""), []) as Array).append(float(d.get("s_offset_m", 0.0)))
	var out: Dictionary = {}
	for side: String in rows:
		var ss: Array = rows[side]
		ss.sort()
		for i: int in range(1, ss.size()):
			if ss[i] - ss[i - 1] > LANE_GAP_M:
				(out.get_or_add(side, []) as Array).append(Vector2(ss[i - 1], ss[i] + LANE_PAST_M))
	return out


func _replace_back_row(track: Track, d: Dictionary, nth: int, near_m: float, parent: Node3D) -> void:
	var at: Vector3 = _vec(d["position"])
	var asset: String = String(d["asset"])
	var group: Dictionary = _group_for(asset, float(d.get("s_offset_m", INF)))
	if absf(track.get_lateral_offset(at)) > near_m or group.is_empty() or (group["mats"] as Array).is_empty():
		return
	var batch: MultiMeshInstance3D = null
	for second: Node in track.find_children("SecondRow", "Node3D", true, false):
		batch = batch if batch != null else second.get_node_or_null(asset + "_LOD2") as MultiMeshInstance3D
	if batch == null or nth >= batch.multimesh.instance_count:
		return
	var root := Node3D.new()
	root.name = "BackRow_%03d" % _buildings.size()
	parent.add_child(root)
	root.global_transform = Transform3D(Basis(Vector3.UP, float(d["yaw"])), at)
	_replace_with(group, track, root, d, parent)
	if not _replaced.has(root):
		root.free()  # the corridor check refused: no empty node stays behind
		return
	(_back_hidden.get_or_add(batch, []) as Array).append(nth)
	# The impostor drew at every distance; the row must too, or the lane-end spots go empty past LOD1_END_M. Back rows
	# have no far LOD2 batch of their own to fall back on (first rows do, in city_builder).
	(_buildings.back() as MeshInstance3D).visibility_range_end = 0.0
	_back_rows += 1


## True for a sign whose wall stepped back (push in _replace_with): it would hang in the air.
func _off_wall(at: Vector3) -> bool:
	return _relief_rows.any(func(row: Array) -> bool:
		var p: Vector3 = (row[0] as Transform3D) * at
		return bool(row[2]) and absf(p.x) < float(row[1]) and absf(p.z) < 1.6)


func _hide_wall_units(track: Track) -> void:
	if _relief_rows.is_empty():
		return
	var units: Array[Node] = track.find_children("prop_street_ac_*", "MultiMeshInstance3D", true, false)
	units.append_array(track.find_children("*sign_box_*", "MultiMeshInstance3D", true, false))
	for node: Node in units:
		var mmi := node as MultiMeshInstance3D
		var hidden: Array = []
		for i: int in mmi.multimesh.instance_count:
			var at: Vector3 = mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
			for row: Array in _relief_rows:
				var p: Vector3 = (row[0] as Transform3D) * at
				if absf(p.x) < float(row[1]) and absf(p.z) < 1.6:  # on the street face, not in the alley behind it
					hidden.append(i)
					break
		_hide_instances(mmi, hidden)


## Takes instances out of the draw without a singular (zero scale) transform: each one swaps with the last visible slot
## and visible_instance_count drops, so the MultiMesh AABB stays tight and nothing degenerate reaches the renderer.
## `indices` are slots of the currently visible prefix (0 .. visible count - 1); the helper starts from the current
## visible count, so a second pass on the same batch hides more without miscounting. Out-of-range slots are reported
## and skipped.
func _hide_instances(mmi: MultiMeshInstance3D, indices: Array) -> void:
	var mm: MultiMesh = mmi.multimesh
	var visible: int = mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	var drop: Dictionary = {}
	for i: Variant in indices:
		if int(i) < 0 or int(i) >= visible:
			push_error("PhotoFronts._hide_instances: slot %d is outside the %d visible instances of %s" % [int(i), visible, mmi.name])
			continue
		drop[int(i)] = true
	for move: Vector2i in _compaction_moves(visible, drop.keys()):  # x = slot that receives, y = slot it is copied from
		mm.set_instance_transform(move.x, mm.get_instance_transform(move.y))
		if mm.use_colors:
			mm.set_instance_color(move.x, mm.get_instance_color(move.y))
		if mm.use_custom_data:
			mm.set_instance_custom_data(move.x, mm.get_instance_custom_data(move.y))
	mm.visible_instance_count = visible - drop.size()
	_hidden_instances += drop.size()


## Which visible slots must be overwritten so that every slot in `drop_slots` ends up past the new visible count: each
## dropped slot below the new count takes the last surviving slot. Pure, so it can be tested without a renderer (a
## headless MultiMesh does not read back what was written).
static func _compaction_moves(visible: int, drop_slots: Array) -> Array[Vector2i]:
	var drop: Dictionary = {}
	for i: Variant in drop_slots:
		drop[int(i)] = true
	var sorted: Array = drop.keys()
	sorted.sort()
	var moves: Array[Vector2i] = []
	var tail: int = visible - 1
	for h: int in sorted:
		while tail > h and drop.has(tail):
			tail -= 1
		if tail <= h:
			break
		moves.append(Vector2i(h, tail))
		tail -= 1
	return moves


func _group_for(asset: String, s: float = INF) -> Dictionary:
	for group: Dictionary in _groups:
		var prefixes: Array = group["match"]
		if s < float(group.get("s_before", -INF)) or prefixes.is_empty() or prefixes.any(func(p: Variant) -> bool: return asset.begins_with(String(p))):
			return group
	return {}


func _update_room_quality(section: String, glass: ShaderMaterial) -> void:
	if section == Settings.SECTION_GRAPHICS:
		glass.set_shader_parameter("parallax", 0.0 if Settings.get_preset_id() == "low" else 1.0)


func _apply_time() -> void:
	super._apply_time()
	var glow: float = NIGHT_GLOW if _tod == "night" else (SUNSET_GLOW if _tod == "sunset" else 0.0)
	var tint_night: Vector3 = NIGHT_TINT
	if _night_look and _tod == "night":
		tint_night = NIGHT_TINT * 1.25
	for facade: ShaderMaterial in _facades:
		facade.set_shader_parameter("night", glow)
		facade.set_shader_parameter("sun_to", _sun_to)
		facade.set_shader_parameter("sun_wall_cut", 0.6 if _tod == "sunset" else 0.0)
		facade.set_shader_parameter("wall_max", 0.5 if _tod == "sunset" else 99.0)
		facade.set_shader_parameter("wall_fill", 0.7 if _tod == "sunset" else (0.32 if _tod == "day" else 0.0))
		facade.set_shader_parameter("tint", tint_night if _tod == "night" else Vector3.ONE)
	for gl: ShaderMaterial in _shop_glass:
		gl.set_shader_parameter("night", SHOP_NIGHT if _tod == "night" else (SHOP_SUNSET if _tod == "sunset" else 0.0))


## A row of buildings sized to the frontage, picked from every picture of the group; seeded, so a frontage always gets
## the same row.
func _slots(group: Dictionary, width: float, seed_value: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array[Dictionary] = []
	var house_w: float = float(group["w"])
	var kinds: int = (group["mats"] as Array).size() * HOUSES_PER_ATLAS
	var n: int = maxi(1, roundi(width / house_w))
	var seg: float = width / float(n)
	var first: int = rng.randi() % kinds
	var first_id: int = rng.randi() % ID_BUCKETS  ## the step 7 is coprime with 16: sixteen houses in a row all get another id
	# Interleave the two atlases. A step of three repeats after four shops on a twelve-house row.
	var step: int = kinds / 2 + 1 if kinds > HOUSES_PER_ATLAS else 1
	if rng.randi() % 2 == 0:
		step = kinds - step
	var light_step := 5 if first % 2 == 0 else 7
	for i: int in n:
		var k: int = (first + i * step) % kinds
		out.append({"id": "g%d" % int(group["id"]), "mat": int(group["mats"][k / HOUSES_PER_ATLAS]), "house": k % HOUSES_PER_ATLAS,
				"x": -width / 2.0 + seg * (float(i) + 0.5), "sx": seg / house_w, "bucket": (first_id + i * light_step) % ID_BUCKETS})
	return out


## Hides the kit LOD0 and LOD1 and puts the row there as ONE mesh (one surface per picture used). A frontage whose
## buildings would reach into the race corridor keeps its kit building.
func _replace_with(group: Dictionary, track: Track, root: Node3D, d: Dictionary, parent: Node3D) -> void:
	_info["g%d" % int(group["id"])] = {"width_m": float(group["w"]), "depth_m": float(group["depth"]),
			"eave_m": EAVE_M if float(group["roof"]) > 0.0 else 0.0}
	var slots: Array[Dictionary] = _slots(group, float(d["width_m"]),
			int(round(float(d["s_offset_m"]) * 10.0)) * 31 + int(root.global_position.x * 7.0))
	# On the inside of a bend a corner of the row reached the lanes and the kit building stayed there: rusty sheet metal and
	# blank windows at the first corner of Yildirim (2026-12-15). The row steps back instead, until its corners are clear.
	var push: float = 0.0
	while not slots.all(func(slot: Dictionary) -> bool: return _clear_of_road(track, root.global_transform.translated_local(Vector3(0.0, 0.0, -push)), slot)):
		push += 1.0
		if push > PUSH_MAX_M:
			_kept += 1
			return
	for lod_name: String in ["LOD0", "LOD1"]:
		for mi: Node in root.find_children(lod_name, "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visible = false
	_replaced.append(root)
	if _relief.has(int(slots[0].mat)):
		# Layout rows run along the kerb. On the right their local X runs backwards.
		var side: String = d["side"]
		var key: String = side + String(d["kind"])
		var first := 0 if side == "left" else -1
		var last: int = _last_shop.get(key, -1)
		var next: int = slots[first].house
		# Both signed atlases have pale cloth in columns 0 and 2. Rotate the whole row to retain its full cycle.
		if next == last or (bool(group.get("signs", false)) and last % 2 == 0 and next % 2 == 0):
			for slot in slots:
				slot.house = (int(slot.house) + 1) % HOUSES_PER_ATLAS
		_last_shop[key] = slots[-1 - first].house
	var tools: Dictionary = {}  # facade index -> SurfaceTool (body and signs)
	var glass_tools: Dictionary = {}  # facade index -> SurfaceTool of the storefront glass (near only)
	var trim: SurfaceTool = null  # the 3D storefront stone and metal (near only)
	var depth: SurfaceTool = null  # string courses, balconies, bay windows (always)
	var depth_used: bool = false  # a row of relief houses without a balcony leaves it empty
	var frac: float = float(group.get("shop", 0.0))
	var stone_name: String = String(group.get("stone_tex", "sandstone_blocks_08"))
	var stone: Color = group.get("stone", Color(0.6, 0.56, 0.5))
	var no_shop_3d: bool = "--diag-no-shop-3d" in OS.get_cmdline_user_args()  ## A/B cost runs
	var no_depth: bool = "--diag-no-depth" in OS.get_cmdline_user_args()
	if frac > 0.0 and not no_shop_3d:
		trim = SurfaceTool.new()
		trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	if bool(group.get("facade_depth", false)) and not no_depth:
		depth = SurfaceTool.new()
		depth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shop_rng := RandomNumberGenerator.new()
	shop_rng.seed = int(round(float(d["s_offset_m"]) * 10.0)) * 17 + 5 + int(round(root.global_position.z * 13.0))
	var sign_first: int = absi(int(round(float(d["s_offset_m"]) * 10.0)) * 7 + int(root.global_position.x * 3.0))  ## which houses of a frontage carry a blade sign
	var height_vary: float = float(group.get("height_vary", HEIGHT_VARY))  ## per-group: an old market row breaks more than a tower plaza
	var setback_max: float = float(group.get("setback", SETBACK_MAX_M))
	for slot: Dictionary in slots:
		var mat: int = int(slot["mat"])
		if not tools.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[mat] = st
		var sx: float = float(slot["sx"])
		var sy: float = 1.0 + (float(slot["bucket"]) / float(ID_BUCKETS) - 0.5) * 2.0 * height_vary  ## the roofline breaks house by house
		var keep: bool = bool(group.get("keep_aspect", false))
		if keep:
			# half the slot's squash goes into the height: a narrow slot gets a lower house, not a squashed one, but the
			# eave steps stay under about a metre (sy *= sx stepped 2.7 m between frontages and bared tall party walls)
			sy *= sqrt(sx)
		var setback: float = push + float(slot["bucket"]) / float(ID_BUCKETS) * setback_max  ## and the row stops being one flat plane
		# the model street face is -Z as in StreetFronts; width and height scale together, the picture keeps its shape
		var basis := Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(sx, sy, 1.0))
		var local := Transform3D(basis, Vector3(float(slot["x"]), 0.0, -setback))
		var shop_xf := Transform3D(Basis(Vector3.UP, PI), Vector3(float(slot["x"]), 0.0, -setback))
		var body: ArrayMesh = group["meshes"][int(slot["house"])]
		if group.has("id_meshes"):
			body = group["id_meshes"][int(slot["house"])][int(slot["bucket"])]
		(tools[mat] as SurfaceTool).append_from(body, 0, local)
		var house: int = int(slot["house"])
		var house_w: float = float(group["w"]) * sx
		var house_h: float = float(group["h"]) * (sy if keep else sx * sy)
		var shop_world := root.global_transform * shop_xf
		var sign_row := _sign_row(shop_world.origin) if trim != null and bool(group.get("signs", false)) else -1
		if trim != null:
			if not glass_tools.has(mat):
				var gst := SurfaceTool.new()
				gst.begin(Mesh.PRIMITIVE_TRIANGLES)
				glass_tools[mat] = gst
			Storefront.build(trim, glass_tools[mat], tools[mat], shop_xf, house_w, house_h,
					float(house) / float(HOUSES_PER_ATLAS), float(house + 1) / float(HOUSES_PER_ATLAS),
					frac, shop_rng, stone, sign_row)
		var relief: Dictionary = _relief.get(mat, {})
		var blade_edge: float = 0.0  ## the end of the front that carries the blade sign, 1 or -1 (StreetProps: no tree there)
		if depth != null and relief.is_empty():  # a relief house has the bays, balconies and eave of its own picture
			var drng := RandomNumberGenerator.new()
			drng.seed = int(slot["bucket"]) * 977 + house * 31 + int(round(float(d["s_offset_m"]) * 10.0))
			# the wall is group h * sy tall (the body scales x and y apart): with house_h the eave cornice floated over a wide house's roof
			Storefront.build_depth(depth, shop_xf, house_w, float(group["h"]) * sy, frac * house_h, int(group.get("storeys", WALL_STOREYS)), drng, stone,
					DEPTH_LEDGE_M, DEPTH_CORNICE_M)
			depth_used = true
		if not relief.is_empty() and not no_depth:
			# the picture is house_w by group h * sy on the body (the body scales x and y apart), so the relief uses that size
			var nth: int = slots.find(slot)
			var blade: bool = (sign_first + nth) % 2 == 0 and trim != null  # its iron arm is in the depth mesh, balcony or not
			if blade:
				blade_edge = 1.0 if (sign_first + nth) % 4 < 2 else -1.0
				var mount := shop_world * Vector3(blade_edge * house_w * 0.5, 0.0, -Storefront.BLADE_OFF - Storefront.BLADE_M * 0.5)
				blade = _reserve_blade(Vector2(mount.x, mount.z))
				if not blade:
					blade_edge = 0.0
				elif sign_row < 0:
					sign_row = _sign_row(shop_world.origin)
			depth_used = depth_used or blade or ((relief["houses"] as Array)[house] as Array).any(func(f: Variant) -> bool: return String(f[0]) == "balc")
			Storefront.build_relief(tools[mat], depth, shop_xf, house_w, float(group["h"]) * sy,
					float(house) / float(HOUSES_PER_ATLAS), float(house + 1) / float(HOUSES_PER_ATLAS),
					(relief["houses"] as Array)[house], relief.get("awning", []) if trim != null else [],
					(float(slot["bucket"]) + 0.5) / float(ID_BUCKETS) if group.has("id_meshes") else 0.0, frac * house_h, stone,
					sign_row if blade else -1, blade_edge > 0.0)
		_shop_fronts.append(root.global_transform * local)
		_shop_info.append({"xf": shop_world, "w": house_w,
				"top_m": float(group["h"]) * sy, "rise_m": float(group["roof"]) * sy,
				"depth_m": float(group["depth"]), "flat": float(group["roof"]) <= 0.0,
				"shop_m": frac * house_h, "no_podium": bool(group.get("no_podium", false)), "blade": blade_edge})
	var mesh := ArrayMesh.new()
	for mat: int in tools:
		var st: SurfaceTool = tools[mat]
		st.generate_tangents()  # the wall and roof normal maps need tangents
		st.set_material(_facades[mat])
		st.commit(mesh)
	if depth != null and depth_used:
		depth.generate_tangents()
		depth.set_material(_trims[stone_name])
		depth.commit(mesh)
	var row := MeshInstance3D.new()
	row.name = "Row_%03d" % _buildings.size()
	row.mesh = mesh
	row.set_meta("houses", slots.size())
	row.visibility_range_end = maxf(LOD1_END_M, float(group["h"]) * 6.0)  # towers stay in view from further away
	row.visibility_range_end_margin = FADE_M
	row.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(row)
	row.global_transform = root.global_transform
	_buildings.append(row)
	if push > 0.0 or slots.any(func(s: Dictionary) -> bool: return _relief.has(int(s["mat"]))):
		_relief_rows.append([root.global_transform.affine_inverse(), float(d["width_m"]) / 2.0 + 0.5, push > 0.0])
	# The 3D storefront (about four fifths of a house's triangles) is a near-field prop: past SHOP_LOD_END_M the facade
	# picture's own shop band, now drawn down to the pavement, reads at that distance. One extra node per row, fewer
	# draws and triangles at range.
	if trim != null:
		var shop_mesh := ArrayMesh.new()
		for mat: int in glass_tools:
			(glass_tools[mat] as SurfaceTool).set_material(_shop_glass[mat])
			(glass_tools[mat] as SurfaceTool).commit(shop_mesh)
		trim.generate_tangents()
		trim.set_material(_trims[stone_name])
		trim.commit(shop_mesh)
		var shops := MeshInstance3D.new()
		shops.name = "Shops_%03d" % _buildings.size()
		shops.mesh = shop_mesh
		shops.visibility_range_end = _shop_end_m()
		shops.visibility_range_end_margin = SHOP_FADE_M
		shops.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		shops.layers = row.layers
		row.add_child(shops)


const SIGN_SPACING: Script = preload("res://world/street_fronts/sign_spacing.gd")
const BLADE_GAP_M := 8.5


func _reserve_blade(at: Vector2) -> bool:
	for other in _blade_sites:
		if at.distance_squared_to(other) < BLADE_GAP_M * BLADE_GAP_M:
			return false
	_blade_sites.append(at)
	return true


## A bend or a second row can put distant track offsets side by side. Pick the name with the most
## clearance on the actual street, and share it between the fascia and blade of this shop.
func _sign_row(at: Vector3) -> int:
	var here := Vector2(at.x, at.z)
	var first := posmod(hash(Vector2i(here)), SIGN_ROWS)
	var best := first
	var best_gap := -1.0
	for i in SIGN_ROWS:
		var row := (first + i) % SIGN_ROWS
		var gap := INF
		for other: Vector2 in _sign_sites.get(row, []):
			gap = minf(gap, here.distance_squared_to(other))
		if gap > best_gap:
			best = row
			best_gap = gap
			if gap >= SIGN_SPACING.GAP_M * SIGN_SPACING.GAP_M:
				break
	(_sign_sites.get_or_add(best, []) as Array).append(here)
	return best


## The shop LOD distance; a run may override it (--diag-shop-end=<m>) to tune the split without a rebuild.
static func _shop_end_m() -> float:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--diag-shop-end="):
			return float(a.trim_prefix("--diag-shop-end="))
	return SHOP_LOD_END_M


## The eave overhangs the street face by EAVE_M, so its ends must clear the corridor as well as the wall corners.
func _clear_of_road(track: Track, root_xf: Transform3D, slot: Dictionary) -> bool:
	if not super(track, root_xf, slot):
		return false
	var half: float = float(_info[slot["id"]]["width_m"]) / 2.0 * float(slot["sx"])
	var x: float = float(slot["x"])
	var eave: float = float(_info[slot["id"]]["eave_m"])
	for p: Vector3 in [Vector3(x - half, 0.15, -eave), Vector3(x + half, 0.15, -eave)]:
		if absf(track.get_lateral_offset(root_xf * p)) < CORRIDOR_CLEAR_M:
			return false
	return true


## One building, one surface: the street face with the picture of building `index` (vertex alpha 1: textured), then side
## walls, back wall, gables, roof planes (alpha ROOF_ALPHA), the eave fascia and soffit (alpha 0). Walls and roofs have
## metre UVs and the surface gets tangents, so textured rows can put plaster and tile on them.
func _house_mesh(index: int, group: Dictionary, id: float = 0.0) -> ArrayMesh:
	_house_id = id
	var w: float = float(group["w"]) / 2.0
	var h: float = float(group["h"])
	var d: float = float(group["depth"])
	var rise: float = float(group["roof"])
	var eave: float = EAVE_M if rise > 0.0 else 0.0
	var fascia: float = FASCIA_M if rise > 0.0 else 0.0
	var ridge: float = h + rise
	var low: float = h - fascia  # the roof front edge; the fascia board hangs from here to the wall top
	var u0: float = float(index) / float(HOUSES_PER_ATLAS)
	var u1: float = float(index + 1) / float(HOUSES_PER_ATLAS)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# seen from the street (looking along +Z) the model +X is on the left: u0 goes there. The face runs down to the
	# pavement: the 3D storefront covers it up close, and past its LOD range the picture's own shop band shows.
	_quad(st, [Vector3(w, h, 0.0), Vector3(-w, h, 0.0), Vector3(-w, 0.0, 0.0), Vector3(w, 0.0, 0.0)],
			[Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0)], Vector3(0.0, 0.0, -1.0), Color.WHITE)
	# the plaster and tile band (roof alpha, lifted wall colour) is for the textured groups only; other tracks keep the plain look
	var textured: bool = bool(group.get("textured", false))
	var wall := Color(group.get("wall", WALL_COLOUR) if textured else PLAIN_WALL_COLOUR, 0.0)
	var wall_uv_m: float = float(group.get("wall_uv", WALL_UV_M))
	var roof := Color(ROOF_COLOUR if rise > 0.0 else FLAT_ROOF_COLOUR, ROOF_ALPHA if textured else 0.0)
	var wall_uv := func(p: Vector3) -> Vector2: return Vector2(p.x + p.z, -p.y) / wall_uv_m
	var roof_uv := func(p: Vector3) -> Vector2: return Vector2(p.x, Vector2(p.y - ridge, p.z - d / 2.0).length()) / ROOF_UV_M
	var side_r: Array = [Vector3(w, h, 0.0), Vector3(w, h, d), Vector3(w, 0.0, d), Vector3(w, 0.0, 0.0)]
	_quad(st, side_r, _uvs(side_r, wall_uv), Vector3(1.0, 0.0, 0.0), wall)
	var side_l: Array = [Vector3(-w, h, d), Vector3(-w, h, 0.0), Vector3(-w, 0.0, 0.0), Vector3(-w, 0.0, d)]
	_quad(st, side_l, _uvs(side_l, wall_uv), Vector3(-1.0, 0.0, 0.0), wall)
	var back: Array = [Vector3(-w, h, d), Vector3(w, h, d), Vector3(w, 0.0, d), Vector3(-w, 0.0, d)]
	_quad(st, back, _uvs(back, wall_uv), Vector3(0.0, 0.0, 1.0), wall)
	var front_n: Vector3 = Vector3(0.0, d / 2.0 + eave, -(rise + fascia)).normalized()
	var back_n: Vector3 = Vector3(0.0, d / 2.0, rise).normalized()
	var front_roof: Array = [Vector3(w, ridge, d / 2.0), Vector3(-w, ridge, d / 2.0), Vector3(-w, low, -eave), Vector3(w, low, -eave)]
	_quad(st, front_roof, _uvs(front_roof, roof_uv), front_n, roof)
	var back_roof: Array = [Vector3(-w, ridge, d / 2.0), Vector3(w, ridge, d / 2.0), Vector3(w, h, d), Vector3(-w, h, d)]
	_quad(st, back_roof, _uvs(back_roof, roof_uv), back_n, roof)
	if rise > 0.0:
		var fascia_pts: Array = [Vector3(w, h, -eave), Vector3(-w, h, -eave), Vector3(-w, low, -eave), Vector3(w, low, -eave)]
		_quad(st, fascia_pts, _uvs(fascia_pts, wall_uv), Vector3(0.0, 0.0, -1.0), Color(ROOF_COLOUR * 0.6, 0.0))
		var soffit: Array = [Vector3(w, low, 0.0), Vector3(-w, low, 0.0), Vector3(-w, low, -eave), Vector3(w, low, -eave)]
		_quad(st, soffit, _uvs(soffit, wall_uv), Vector3(0.0, -1.0, 0.0), Color(SOFFIT_COLOUR, 0.0))
		for side: float in [1.0, -1.0]:  # gable ends
			for p: Vector3 in [Vector3(side * w, h, 0.0), Vector3(side * w, ridge, d / 2.0), Vector3(side * w, h, d)]:
				st.set_normal(Vector3(side, 0.0, 0.0))
				st.set_color(wall)
				st.set_uv(wall_uv.call(p))
				st.set_uv2(Vector2(_house_id, 0.0))
				st.add_vertex(p)
	st.generate_tangents()
	return st.commit()


func _uvs(pts: Array, uv_of: Callable) -> Array:
	return pts.map(uv_of)


func _quad(st: SurfaceTool, p: Array, uv: Array, normal: Vector3, colour: Color) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(normal)
		st.set_color(colour)
		st.set_uv(uv[i])
		st.set_uv2(Vector2(_house_id, 0.0))
		st.add_vertex(p[i])
