class_name FarScenery
extends Node3D
## Far scenery across the Bosphorus on the bogaz track, built from code (no asset files):
## a 1 km suspension bridge over the strait (it replaces the flat skyline_bridge card, see HIDES_ASSET), a far shore
## that is a photo of a hillside city (day picture by day, night picture with its lit windows at night), a two-deck ferry on a line parallel to the
## shore, and light reflections on the water under the bridge. Positions are world metres of the bogaz frame.
## Add this node under the Track (the Track sits at the origin) and call setup() after the Track has built its city.

const HIDES_ASSET: String = "skyline"  ## the flat skyline cards (bridge, far city with lit windows) that setup() hides: the 3D far shore replaces them
## Bridge centre over the strait. z 800: the whole bridge stands far ahead of the coast road (its loop ends at z 330), so no
## deck or tower is ever over the road; from the first straight it reads as a high bridge in the distance.
const CENTRE: Vector3 = Vector3(650.0, 0.0, 800.0)
const MOSQUE_KIT: String = "res://assets/world/kits/landmarks/landmark_mosque_v2_lod1.glb"  ## v2 (2026-12-07, 8.6k tris)  ## the mosque kit's mid LOD (about 5 000 triangles): drum windows, minaret balconies and the arcaded front read at 560 m, the 600 triangle LOD2 was a pale block
const MOSQUE_AT: Vector3 = Vector3(255.0, 0.0, 570.0)  ## batch 6: 90 m toward the bridge's near end (was x 345) so the day dome clears the yali roof in the chase view  ## the Ortakoy shoreline: the mosque stands in front of the near tower's foot
const MOSQUE_SCALE: float = 2.8  ## v2 kit: at 2.0 the hall and dome hid behind the waterfront yali in the chase view (pass 3 Bogaz day); 2.8 lifts the dome over its roof  ## the hall is 20 m wide: a 48 m hall with minarets near 100 m, a silhouette that reads at 560 m, even by day
const MOSQUE_AO: float = 0.9  ## share of the kit's baked AO x stone tint in the unshaded far mosque (0 was the flat cream block)
const MOSQUE_YAW: float = -2.36  ## hall front (kit +Z) turned toward the road, south-west
## Mosque colours per kit surface: [day, night] (unshaded). Night is floodlit gold, windows warm. The night stone was
## 0.42, 0.26, 0.12: a dim brown shape beside the dark bridge; the owner's target frame has a bright golden mosque.
## Stone 0.92 with dome 0.62 and glass 1.0 read as one flat cream cut-out (gpu_verify 20261203_191912): the dome stays
## darker than the walls and the windows brighter, so the hall keeps its form.
const MOSQUE_COLOURS: Dictionary = {
	## 2026-12-08 lead look note: the gold read as an orange toy; pale stone under warm-white floods, honey not orange,
	## windows the warmest accent (stone was 0.76, 0.63, 0.47 / 1.0, 0.5, 0.13; dome night 0.75, 0.38, 0.08; glass 1.0, 0.92, 0.5)
	"M_Stone": [Color(0.78, 0.73, 0.64), Color(0.78, 0.6, 0.38)],
	"M_Dome": [Color(0.24, 0.40, 0.40), Color(0.5, 0.38, 0.24)],
	"M_Glass": [Color(0.12, 0.15, 0.19), Color(1.0, 0.72, 0.3)],  # night windows paler than the gold stone: lit openings (vertex colour is 8 bit, so not above 1)
	"M_Lamp": [Color(1.0, 0.9, 0.7), Color(1.0, 0.72, 0.36)],
	"M_Iron": [Color(0.15, 0.15, 0.16), Color(0.2, 0.15, 0.1)],
	"M_Paving": [Color(0.7, 0.68, 0.64), Color(0.25, 0.19, 0.12)]}
const DECK_Y: float = 75.0  ## deck top above the sea, m
const TOWER_X: float = 300.0  ## tower distance from the centre, m (main span 600 m)
const END_X: float = 500.0  ## deck end distance from the centre, m (1 km deck)
const TOWER_H: float = 130.0  ## tower top above the deck, m
const TOWER_KIT: String = "res://assets/world/kits/landmarks/bridge_tower_far.glb"  ## 2026-12-08: Blender H-frame (channels, collars, saddles) replaces the box legs
const TOWER_AO: float = 1.0  ## share of the tower kit's baked AO in its vertex colour
const TOWER_PANEL_M: float = 12.0  ## height of one tower leg panel
const LEG_HALF_BASE: float = 3.4  ## tower leg half width at the water, m (the old straight leg was 3.0): tapers to LEG_HALF_TOP
const LEG_HALF_TOP: float = 2.5
const FACE_MUL: Array[float] = [1.0, 0.45, 0.7, 0.55]  ## shade of a leg's -X, +X, -Z, +Z faces: the lit side reads against the dark ones
const LEG_SPLIT_X: float = 5.0  ## each tower is an H-frame seen from the shore: two legs this far either side of the tower line, a dark gap between them
const DAY_KEY: Vector3 = Vector3(0.3, 0.8, 0.5)  ## by day, the same key light direction as the far mosque (normalised where used)
const DAY_KEY_DARK: float = 0.55  ## day tower shade on faces turned from DAY_KEY
const DAY_KEY_LIT: float = 1.2  ## and on faces turned to it
const FASCIA_RIB_M: float = 12.0  ## day deck fascia stiffener spacing, m (the cross girder step)
const INNER_MUL: float = 0.45  ## extra shade of the faces that look into the gap
const BEAM_YS: Array[float] = [25.0, 62.0, 99.0, 124.0]  ## cross beam heights above the deck, m
const GIRDER_STEP_M: float = 12.0  ## spacing of the deck's underside cross girders
const CABLE_Z: float = 10.0  ## cable offset from the centre line, m
## Night look of the bridge (2026-12-03, owner's target frame: red-lit towers and a violet cable necklace over the strait;
## the warm-white towers and the pale blue necklace read as an unlit grey bridge from the coast road).
const NIGHT_FLOOD: Color = Color(1.0, 0.13, 0.12)  ## tower floodlight hue: the vertex level times this
const NIGHT_TOWER_GLOW: float = 0.35  ## tower self-light (was 0.1 warm white)
const NIGHT_HALO: float = 0.75  ## floodlight halo strength up the legs (was 0.45 warm white)
## Red since 2026-12-07 (owner reference: small red lights along the cables, white lamps on the deck); was violet 1.15, 0.5, 2.0
const NECKLACE_COLOUR: Color = Color(1.9, 0.22, 0.16)
const NECKLACE_SIZE: float = 3.0  ## m (was 1.5, 2.2 until wave 6): one lamp still reads as a dot at 700 m
const SHORE_X: float = 640.0  ## far shore starts here, sea before it
const SHORE_RISE: float = 380.0  ## m over which the hills climb to full height (hill_height, the terrain contract)
const PHOTO_DAY: String = "res://assets/world/far_photo/far_city_day.jpg"  ## far shore by day (ChatGPT picture, 2:1)
const PHOTO_NIGHT: String = "res://assets/world/far_photo/far_city_night.jpg"  ## same shore at night: its lit windows are the glow
const PHOTO_X: float = 1200.0  ## far-shore picture band, m: behind the bridge's far end (1150 m), so the deck stays in front
const PHOTO_H: float = 225.0  ## band height above the sea, m (the picture is 2:1)
const PHOTO_SPAN: float = 1800.0  ## band width along the track, m
const PHOTO_TILES: int = 4  ## the picture repeats this many times across the span (its left and right edges join)
const FERRY_X: float = 470.0  ## ferry line, m, between the coast road and the far shore
const FERRY_RUN: float = 1040.0  ## m of the out-and-back route, parallel to the shore
const FERRY_SPEED: float = 5.5  ## m/s
const SEED: int = 4417
const STREAK_DASHES: int = 12  ## ripple dashes per water streak
const SHORE_STREAKS: int = 14  ## water streaks under the far-shore lights
const STREAK_CAMERA_GAP_M: float = 40.0  ## a streak ends this far before the camera; below the quay and road (STREAK_Y) the ground hides the rest. At 0.3 m up it summed into a gold sheet on the road
const STREAK_MAX_M: float = 1500.0  ## longest water streak
const STREAK_Y: float = -0.7  ## above the Bogaz water plane (water_00 at -1.2) and its swell, below the quay and the road (0), which hide the near end
const FERRY_KIT: String = "res://assets/world/kits/bosphorus/ferry_lod0.glb"

## Light level: 1 at night, 0.6 at sunset, 0 by day. Lights, emission and reflections follow it.
var with_bridge: bool = true  ## false on a track whose water side has no bridge in view (set before setup)
var _k: float = 0.0
var _lit: bool = false
var _ferry: Node3D = null
var _streaks: MultiMeshInstance3D = null
var _dashes: Array = []  ## [light position, t0, t1, width m, colour] per ripple dash
var _aim_from: Vector3 = Vector3(INF, INF, INF)
var _phase: float = 0.5  ## starts mid-run, so the ferry is on screen early in a capture
static var _glow: ImageTexture = null


## Builds the scene for one time of day ("day", "sunset" or "night"). Safe to call again: it rebuilds.
func setup(track: Track, time_of_day_id: String) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_ferry = null
	_streaks = null
	_k = 1.0 if time_of_day_id == "night" else (0.6 if time_of_day_id == "sunset" else 0.0)
	_lit = _k > 0.0
	if track != null:
		for n: Node in track.find_children("*" + HIDES_ASSET + "*", "", true, false):
			if n is Node3D:
				(n as Node3D).visible = false
	if with_bridge:
		_build_bridge()
		_build_mosque()
	_build_shore()
	_build_ferry()
	if _lit and with_bridge:  # the streaks lie under the bridge lamps
		_build_reflections(track)


func _process(delta: float) -> void:
	_aim_streaks()
	if _ferry == null:
		return
	_phase = fposmod(_phase + delta * FERRY_SPEED / FERRY_RUN, 2.0)  # one out-and-back run is 2.0
	var going_out: bool = _phase < 1.0
	var p: float = _phase if going_out else 2.0 - _phase
	_ferry.position = Vector3(FERRY_X, -0.2, lerpf(-FERRY_RUN * 0.5, FERRY_RUN * 0.5, p))
	_ferry.basis = Basis.looking_at(Vector3(0.0, 0.0, 1.0 if going_out else -1.0))


## Draw calls and primitives (triangles) of the visible meshes under this node, for the budget checks.
func cost() -> Dictionary:
	var draws: int = 0
	var prims: int = 0
	for n: Node in find_children("*", "", true, false):
		if n is MeshInstance3D and (n as Node3D).is_visible_in_tree() and (n as MeshInstance3D).mesh != null:
			draws += (n as MeshInstance3D).mesh.get_surface_count()  # one draw call per surface
			prims += _tris((n as MeshInstance3D).mesh)
		elif n is MultiMeshInstance3D and (n as Node3D).is_visible_in_tree():
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			draws += 1
			prims += _tris(mm.mesh) * mm.instance_count
	return {"draws": draws, "prims": prims}


static func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total: int = 0
	for i: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(i)
		var idx: Variant = arrays[Mesh.ARRAY_INDEX]  # null for unindexed surfaces
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		total += ((idx as PackedInt32Array).size() if idx != null else verts.size()) / 3
	return total


## Shore height above the sea at world (x, z). Sea (0) before SHORE_X, then a slope of hills.
static func hill_height(x: float, z: float) -> float:
	var ramp: float = clampf((x - SHORE_X) / SHORE_RISE, 0.0, 1.0)
	var ridge: float = 0.6 + 0.4 * sin(z * 0.0061 + 0.8) * cos(x * 0.0043)
	return maxf(120.0 * ramp * ridge + 14.0 * sin(z * 0.023 + x * 0.011) * ramp, 0.0)


## Deck-level cable height above the sea at bridge-local x (parabolic main span, straight side spans).
static func cable_height(lx: float) -> float:
	var a: float = absf(lx)
	if a <= TOWER_X:
		return DECK_Y + 10.0 + (TOWER_H - 10.0) * pow(a / TOWER_X, 2.0)
	var t: float = (a - TOWER_X) / (END_X - TOWER_X)
	return lerpf(DECK_Y + TOWER_H, DECK_Y + 4.0, t)


# --- bridge ----------------------------------------------------------------------------------------

## Tower vertex colour: the floodlight level after dark; by day a near-white level that darkens toward the water.
func _bridge_tower_colour(y: float, panel: int) -> Color:
	if _lit:
		var level: float = _tower_colour(y, panel).r
		return Color(NIGHT_FLOOD.r * level, NIGHT_FLOOD.g * level, NIGHT_FLOOD.b * level)
	return Color.WHITE * lerpf(0.65, 1.0, clampf(y / (DECK_Y + TOWER_H), 0.0, 1.0))


func _build_bridge() -> void:
	var steel_st := SurfaceTool.new()
	steel_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deck_st := SurfaceTool.new()
	deck_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tower_st := SurfaceTool.new()
	tower_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kit: Array = _tower_kit()
	for sx: float in [-TOWER_X, TOWER_X]:
		var tx: float = CENTRE.x + sx
		if not kit.is_empty():
			_add_kit_tower(tower_st, kit, Vector3(tx, 0.0, CENTRE.z))
			continue
		var mid: float = (DECK_Y + TOWER_H - 6.0) * 0.5
		var half_h: float = (DECK_Y + TOWER_H + 6.0) * 0.5
		# Legs in 8 m panels: each panel carries its floodlight level as vertex colour (brightest at the deck, where
		# the lamps stand, fading up the tower and down to the water), so the tower reads as lit steel, not a red beam.
		var top_y: float = mid + half_h
		for sz: float in [-CABLE_Z - 1.0, CABLE_Z + 1.0]:
			for lx: float in [-LEG_SPLIT_X, LEG_SPLIT_X]:
				var inner: int = 1 if lx < 0.0 else 0  # face index (-X, +X, -Z, +Z) that looks into the gap
				var y: float = mid - half_h
				while y < top_y:
					var h: float = minf(TOWER_PANEL_M, top_y - y)
					_leg_panel(tower_st, Vector3(tx + lx, 0.0, CENTRE.z + sz), y, y + h, top_y - (mid - half_h),
							_bridge_tower_colour(y, -1), _bridge_tower_colour(y + h, -1), _lit, inner)
					y += h
		for by: float in BEAM_YS:
			tower_st.set_color(_bridge_tower_colour(DECK_Y + by, 0) * (1.15 if _lit else 1.0))
			_box(tower_st, Vector3(tx, DECK_Y + by, CENTRE.z), Vector3(LEG_SPLIT_X, 1.5, CABLE_Z + 1.0 + LEG_HALF_BASE))
	deck_st.set_color(Color.WHITE)
	_box(deck_st, Vector3(CENTRE.x, DECK_Y - 1.5, CENTRE.z), Vector3(END_X, 1.5, 11.0))
	deck_st.set_color(Color(0.45, 0.45, 0.5))  # underside and cross girders: darker than the deck top
	_box(deck_st, Vector3(CENTRE.x, DECK_Y - 3.7, CENTRE.z), Vector3(END_X, 0.7, 9.0))
	_box(steel_st, Vector3(CENTRE.x, DECK_Y - 5.5, CENTRE.z), Vector3(END_X, 2.5, 2.0))
	# Stiffening truss under each deck edge: a bottom chord with alternating diagonals (the old underside cross girders are gone: the truss carries the look) in 12 m panels, so the deck is a 8 m deep
	# structure with open bays (the sky shows through), not a thin slab.
	for sz: float in [-9.5, 9.5]:
		var z: float = CENTRE.z + sz
		_bar(steel_st, Vector3(CENTRE.x - END_X, DECK_Y - 8.4, z), Vector3(CENTRE.x + END_X, DECK_Y - 8.4, z), 0.45)
		for gx: int in range(-int(END_X), int(END_X), int(GIRDER_STEP_M) * 2):  # 24 m truss panels: the diagonals are not resolved at 600 m, half the bars hold the frame budget
			var x0: float = CENTRE.x + float(gx)
			var x1: float = x0 + GIRDER_STEP_M * 2.0
			if (gx / (int(GIRDER_STEP_M) * 2)) % 2 == 0:
				_bar(steel_st, Vector3(x0, DECK_Y - 3.2, z), Vector3(x1, DECK_Y - 8.4, z), 0.17)
			else:
				_bar(steel_st, Vector3(x0, DECK_Y - 8.4, z), Vector3(x1, DECK_Y - 3.2, z), 0.17)
	for sx: float in [-TOWER_X, TOWER_X]:  # X bracing in the gap between the two tower frames, between the cross beams
		for k: int in BEAM_YS.size() - 1:
			var y0: float = DECK_Y + BEAM_YS[k]
			var y1: float = DECK_Y + BEAM_YS[k + 1]
			_bar(steel_st, Vector3(CENTRE.x + sx, y0, CENTRE.z - CABLE_Z - 1.0), Vector3(CENTRE.x + sx, y1, CENTRE.z + CABLE_Z + 1.0), 0.35)
			_bar(steel_st, Vector3(CENTRE.x + sx, y0, CENTRE.z + CABLE_Z + 1.0), Vector3(CENTRE.x + sx, y1, CENTRE.z - CABLE_Z - 1.0), 0.35)
	for sz: float in [-11.0, 11.0]:  # 4 m box-girder fascia at each deck edge: the deck reads as a structure, not a slab
		if _lit:
			_box(steel_st, Vector3(CENTRE.x, DECK_Y - 2.5, CENTRE.z + sz), Vector3(END_X, 2.0, 0.3))
		else:
			_day_fascia(deck_st, CENTRE.z + sz, signf(sz))
	for sz: float in [-11.2, 11.2]:
		_box(deck_st, Vector3(CENTRE.x, DECK_Y + 0.6, CENTRE.z + sz), Vector3(END_X, 0.6, 0.2))
	for sz: float in [-CABLE_Z, CABLE_Z]:
		var prev: Vector3 = Vector3.ZERO
		for i: int in 101:
			var lx: float = lerpf(-END_X, END_X, float(i) / 100.0)
			var p: Vector3 = Vector3(CENTRE.x + lx, cable_height(lx), CENTRE.z + sz)
			if i > 0:
				_bar(steel_st, prev, p, 0.45)
			prev = p
		for lx: int in range(-285, 286, 15):
			var top: Vector3 = Vector3(CENTRE.x + lx, cable_height(lx), CENTRE.z + sz)
			_bar(steel_st, top, Vector3(top.x, DECK_Y, top.z), 0.22)
	var steel_mat: StandardMaterial3D = _mat(Color(0.14, 0.15, 0.17), 0.5, 0.5)
	var deck_mat: StandardMaterial3D = _steel_mat(Color(0.58, 0.58, 0.6))
	deck_mat.vertex_color_use_as_albedo = true
	if _lit:  # a faint cool self-light so the deck and its girders read against the night sky
		deck_mat.emission_enabled = true
		deck_mat.emission = Color(0.16, 0.18, 0.24)
		deck_mat.emission_energy_multiplier = 1.0 * _k
	var tower_mat: StandardMaterial3D = _steel_mat(Color(0.55, 0.55, 0.57))
	if _lit:
		# shaded steel with a small self-light; the floodlight level is baked in the vertex colours
		tower_mat.vertex_color_use_as_albedo = true
		tower_mat.albedo_color = Color(_k, _k, _k)
		tower_mat.emission_enabled = true
		tower_mat.emission = NIGHT_FLOOD
		tower_mat.emission_energy_multiplier = NIGHT_TOWER_GLOW * _k  # low enough that the baked face shading shows
	else:
		tower_mat.vertex_color_use_as_albedo = true  # by day the legs darken toward the water
	add_child(_mesh_node("BridgeSteel", steel_st.commit(), steel_mat))
	add_child(_mesh_node("BridgeDeck", deck_st.commit(), deck_mat))
	add_child(_mesh_node("BridgeTowers", tower_st.commit(), tower_mat))
	if not _lit:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var pos := PackedVector3Array()
	var cols := PackedColorArray()
	for sz: float in [-CABLE_Z, CABLE_Z]:
		for i: int in range(-166, 167):
			var lx: float = float(i) * END_X / 166.0
			pos.append(Vector3(CENTRE.x + lx, cable_height(lx) + 0.9, CENTRE.z + sz))
			cols.append(NECKLACE_COLOUR * (0.85 + 0.3 * rng.randf()) * _k)
	add_child(_glow_node("BridgeNecklace", pos, cols, 2.2 if "--diag-no-night-look" in OS.get_cmdline_user_args() else NECKLACE_SIZE))
	pos = PackedVector3Array()
	cols = PackedColorArray()
	for sz: float in [-11.6, 11.6]:  # on the deck fascia: on top (10.3 m, +1.2 m) the parapet hid them from the coast road
		for i: int in range(-35, 36):
			pos.append(Vector3(CENTRE.x + float(i) * 14.0, DECK_Y - 1.5, CENTRE.z + sz))
			cols.append(Color(2.6, 2.4, 2.0) * _k)  # bright white deck lamps: the row of points that draws the thin deck
	add_child(_glow_node("BridgeDeckLamps", pos, cols, 3.2))  # 2.0 did not read at 700 m; the 3.0 necklace does
	# Tower lights: a small aviation-red beacon on every leg top and soft floodlight halos up the legs, strongest at the deck.
	pos = PackedVector3Array()
	cols = PackedColorArray()
	var sizes: Array[float] = []
	for sx: float in [-TOWER_X, TOWER_X]:
		for sz: float in [-CABLE_Z - 1.0, CABLE_Z + 1.0]:
			for lx: float in [-LEG_SPLIT_X, LEG_SPLIT_X]:
				var leg: Vector3 = Vector3(CENTRE.x + sx + lx, 0.0, CENTRE.z + sz)
				pos.append(leg + Vector3(0.0, DECK_Y + TOWER_H + 3.0, 0.0))
				cols.append(Color(2.2, 0.08, 0.05) * _k)  # aviation red: only these four per tower, on the leg tops
				sizes.append(4.5)
				for hy: float in [DECK_Y + 10.0, DECK_Y + 35.0, DECK_Y + 60.0, DECK_Y + 85.0, DECK_Y + 110.0]:
					var fade: float = 1.0 - (hy - DECK_Y - 10.0) / 120.0
					pos.append(leg + Vector3(0.0, hy, 0.0))
					cols.append(NIGHT_FLOOD * (NIGHT_HALO * fade) * _k)
					sizes.append(22.0)
	add_child(_glow_node("BridgeTowerLights", pos, cols, 1.0, sizes))


## One tapered tower leg panel from y0 to y1 (the leg is `span` m tall from the water): four shaded faces and a dark
## vertical groove in the middle of each, all one surface, so a leg costs no extra draw call. col0 and col1 are the
## floodlight colour at the panel's foot and head (a smooth gradient up the leg); face `inner` looks into the H-frame's gap and is darkest.
static func _leg_panel(st: SurfaceTool, c: Vector3, y0: float, y1: float, span: float, col0: Color, col1: Color, lit: bool, inner: int) -> void:
	var w0: float = lerpf(LEG_HALF_BASE, LEG_HALF_TOP, clampf((y0 + 6.0) / span, 0.0, 1.0))
	var w1: float = lerpf(LEG_HALF_BASE, LEG_HALF_TOP, clampf((y1 + 6.0) / span, 0.0, 1.0))
	var outs: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
	for f: int in 4:
		var o: Vector3 = outs[f]
		var t: Vector3 = Vector3.UP.cross(o)  # along the face
		var lo: Vector3 = Vector3(c.x, y0, c.z) + o * w0
		var hi: Vector3 = Vector3(c.x, y1, c.z) + o * w1
		var m: float = FACE_MUL[f] * (INNER_MUL if f == inner else 1.0)
		var f0: Color = Color(col0.r * m, col0.g * m, col0.b * m)
		var f1: Color = Color(col1.r * m, col1.g * m, col1.b * m)
		var corners: Array[Vector3] = [lo - t * w0, lo + t * w0, hi + t * w1, hi - t * w1]
		var cc: Array[Color] = [f0, f0, f1, f1]
		if f >= 2:  # the faces the shore sees: lit on the outer edge, shaded toward the gap, so the two legs read as solid steel
			var gap_sign: float = 1.0 if inner == 1 else -1.0
			for k: int in 4:
				var dx: float = clampf((corners[k].x - c.x) * gap_sign / (w0 * 2.0) + 0.5, 0.0, 1.0)
				cc[k] = cc[k] * lerpf(1.0, 0.5, dx)
		_quad_out_c(st, corners, o, cc)
		var g0: float = 0.4
		var gk: float = 0.12 if lit else 0.45
		_quad_out_c(st, [lo - t * g0 + o * 0.3, lo + t * g0 + o * 0.3, hi + t * g0 + o * 0.3, hi - t * g0 + o * 0.3], o,
				[f0 * gk, f0 * gk, f1 * gk, f1 * gk])


## The Blender tower kit (assets_src/world/kit_landmarks/build_bridge_tower_far.py): [[verts, normals, colours,
## indices, is_concrete] per surface], or [] when the kit is missing (the box legs above are the fallback).
static func _tower_kit() -> Array:
	if not ResourceLoader.exists(TOWER_KIT):
		return []
	var inst: Node = (load(TOWER_KIT) as PackedScene).instantiate()
	var out: Array = []
	for mi: Node in inst.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		var xf: Transform3D = (mi as MeshInstance3D).transform
		for i: int in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(i)
			var src: Material = mesh.surface_get_material(i)
			out.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX], xf,
					src != null and src.resource_name == "M_Concrete"])
	inst.free()
	return out


## One kit tower into the tower mesh at c: vertex colour = the floodlight / day level at that height x the face shade
## of the old box legs (FACE_MUL by normal) x the kit's baked AO, so the channels and collars read as shadow lines.
func _add_kit_tower(st: SurfaceTool, kit: Array, c: Vector3) -> void:
	for surf: Array in kit:
		var verts: PackedVector3Array = surf[0]
		var norms: PackedVector3Array = surf[1]
		var ao: Variant = surf[2]
		var idx: Variant = surf[3]
		var xf: Transform3D = surf[4]
		var concrete: bool = surf[5]
		var n: int = (idx as PackedInt32Array).size() if idx != null else verts.size()
		for k: int in n:
			var j: int = (idx as PackedInt32Array)[k] if idx != null else k
			var nw: Vector3 = (xf.basis * norms[j]).normalized()
			var wp: Vector3 = xf * verts[j] + c
			var col: Color = Color(0.5, 0.49, 0.46) * (0.35 if _lit else 1.0) if concrete else _bridge_tower_colour(wp.y, -1)
			var face: float = (FACE_MUL[0] * maxf(-nw.x, 0.0) + FACE_MUL[1] * maxf(nw.x, 0.0) + FACE_MUL[2] * maxf(-nw.z, 0.0)
					+ FACE_MUL[3] * maxf(nw.z, 0.0) + 0.9 * absf(nw.y)) / maxf(absf(nw.x) + absf(nw.y) + absf(nw.z), 0.001)
			if not _lit:  # by day a key light on top of the face shade: the shore sees the channels and collars as relief, not a grey cut-out
				face *= lerpf(DAY_KEY_DARK, DAY_KEY_LIT, clampf(nw.dot(DAY_KEY.normalized()) * 0.5 + 0.5, 0.0, 1.0))
			if not concrete and absf(wp.x - c.x) > 0.5 and nw.x * (wp.x - c.x) < -0.5:
				face *= INNER_MUL  # faces looking into the gap between the two posts: the dark slot of the old legs
			var occ: float = 1.0
			if ao != null:
				var a: Color = (ao as PackedColorArray)[j]
				occ = lerpf(1.0, (a.r + a.g + a.b) / 3.0, TOWER_AO)
			st.set_color(Color(col.r * face * occ, col.g * face * occ, col.b * face * occ))
			st.set_normal(nw)
			st.add_vertex(wp)


## Day deck fascia at one deck edge (out = +1 or -1 along z): a pale box-girder face with a dark shadow line under the
## deck lip, a lower band in its own shade and a stiffener rib every FASCIA_RIB_M, so the deck reads as a girder by day.
func _day_fascia(st: SurfaceTool, z: float, out: float) -> void:
	var o: Vector3 = Vector3(0.0, 0.0, out)
	var x0: float = CENTRE.x - END_X
	var x1: float = CENTRE.x + END_X
	var bands: Array = [[DECK_Y - 0.9, DECK_Y - 0.5, 0.18], [DECK_Y - 2.6, DECK_Y - 0.9, 0.95], [DECK_Y - 4.5, DECK_Y - 2.6, 0.7]]
	for b: Array in bands:  # [bottom, top, shade]
		var y0: float = float(b[0])
		var y1: float = float(b[1])
		var c: Color = Color(0.86, 0.87, 0.9) * float(b[2])
		_quad_out_c(st, [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)], o, [c, c, c, c])
	# ribs: front face a little darker than the fascia, side faces in shadow; 3 quads each (back, top and bottom unseen)
	var rf: Color = Color(0.86, 0.87, 0.9) * 0.8
	var rs: Color = Color(0.86, 0.87, 0.9) * 0.4
	var yb: float = DECK_Y - 4.5
	var yt: float = DECK_Y - 0.9
	var zf: float = z + out * 0.4
	var x: float = x0 + FASCIA_RIB_M * 0.5
	while x < x1:
		var a: float = x - 0.25
		var b: float = x + 0.25
		_quad_out_c(st, [Vector3(a, yb, zf), Vector3(b, yb, zf), Vector3(b, yt, zf), Vector3(a, yt, zf)], o, [rf, rf, rf, rf])
		_quad_out_c(st, [Vector3(a, yb, z), Vector3(a, yb, zf), Vector3(a, yt, zf), Vector3(a, yt, z)], Vector3.LEFT, [rs, rs, rs, rs])
		_quad_out_c(st, [Vector3(b, yb, z), Vector3(b, yb, zf), Vector3(b, yt, zf), Vector3(b, yt, z)], Vector3.RIGHT, [rs, rs, rs, rs])
		x += FASCIA_RIB_M


## Floodlit warm white of a tower panel at height y (m above the sea): 1.25 at the deck, 0.4 at the top, 0.3 at the water.
static func _tower_colour(y: float, panel: int) -> Color:
	var level: float = lerpf(1.3, 0.35, clampf((y - DECK_Y) / TOWER_H, 0.0, 1.0)) if y >= DECK_Y else lerpf(0.25, 1.3, clampf(y / DECK_Y, 0.0, 1.0))
	if panel >= 0:
		level *= 0.78 if panel % 2 == 0 else 1.22  # floodlit bands (beams only)
	return Color(1.0 * level, 0.76 * level, 0.46 * level)


# --- mosque ----------------------------------------------------------------------------------------

## The mosque kit's far LOD merged into one unshaded mesh (one draw): colours per surface with a fake key-light shade
## baked in, floodlit gold at night. The kit has the dome and the two minarets, so the silhouette reads from the road.
func _build_mosque() -> void:
	if not ResourceLoader.exists(MOSQUE_KIT):
		return
	var inst: Node = (load(MOSQUE_KIT) as PackedScene).instantiate()
	var xf := Transform3D(Basis(Vector3.UP, MOSQUE_YAW).scaled(Vector3.ONE * MOSQUE_SCALE), MOSQUE_AT)
	var key: Vector3 = Vector3(0.3, 0.8, 0.5).normalized()
	var front: Vector3 = (Basis(Vector3.UP, MOSQUE_YAW) * Vector3(0.0, 0.25, 1.0)).normalized()  # hall front (kit +Z): toward the road
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mi: Node in inst.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		var local: Transform3D = xf * (mi as MeshInstance3D).transform
		for i: int in mesh.get_surface_count():
			var src: Material = mesh.surface_get_material(i)
			if src != null and (src.resource_name == "M_Iron" or src.resource_name == "M_Lamp"):
				continue  # railings and lamp heads are invisible at 560 m and cost 1 500 triangles
			var pair: Array = MOSQUE_COLOURS.get(src.resource_name if src != null else "", MOSQUE_COLOURS["M_Stone"])
			var col: Color = (pair[0] as Color).lerp(pair[1], _k)
			var arrays: Array = mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var ao: Variant = arrays[Mesh.ARRAY_COLOR]  # the kit's baked AO x stone tint: window reveals, cornice shadows, courses
			var idx: Variant = arrays[Mesh.ARRAY_INDEX]
			var n: int = (idx as PackedInt32Array).size() if idx != null else verts.size()
			for k: int in n:
				var j: int = (idx as PackedInt32Array)[k] if idx != null else k
				var nw: Vector3 = (local.basis * norms[j]).normalized()
				var wp: Vector3 = local * verts[j]
				var day_shade: float = lerpf(0.28, 1.08, clampf(nw.dot(key) * 0.5 + 0.5, 0.0, 1.0)) * lerpf(0.8, 1.0, clampf((wp.y - MOSQUE_AT.y) / 40.0, 0.0, 1.0))  # key light plus a darker foot: a lit mass, not a flat white card
				# Night: ground floods aimed at the road side. Faces toward the road are lit, side faces and roofs fall off,
				# and the light fades with height, so the hall, the dome and the minarets read as lit relief on Low too.
				var h: float = clampf((wp.y - MOSQUE_AT.y) / 90.0, 0.0, 1.0)
				var night_shade: float = lerpf(0.3, 1.15, clampf(nw.dot(front) * 0.5 + 0.5, 0.0, 1.0)) * lerpf(1.0, 0.45, h) * lerpf(1.0, 0.7, maxf(nw.y, 0.0))
				var shade: float = lerpf(day_shade, night_shade, _k)
				var tint: Color = Color.WHITE
				if ao != null:
					tint = Color.WHITE.lerp((ao as PackedColorArray)[j], MOSQUE_AO)
				st.set_color(Color(col.r * shade * tint.r, col.g * shade * tint.g, col.b * shade * tint.b))
				st.set_normal(nw)
				st.add_vertex(wp)
	inst.free()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	add_child(_mesh_node("FarMosque", st.commit(), mat))


# --- far shore -------------------------------------------------------------------------------------

## The far shore is a photo: a band of quads at PHOTO_X, facing the track, each tile showing the whole picture. By day
## the day picture; from sunset on the night picture, unshaded, so its own lit windows are the glow (sunset dims it).
## Fog still applies, so the far shore fades with distance like the rest of the track.
func _build_shore() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tile: float = PHOTO_SPAN / float(PHOTO_TILES)
	for i: int in PHOTO_TILES:
		var z0: float = -PHOTO_SPAN * 0.5 + tile * float(i)
		var z1: float = z0 + tile
		var y0: float = -4.0  # the foot of the picture sinks under the water
		var verts: Array[Vector3] = [Vector3(PHOTO_X, y0, z0), Vector3(PHOTO_X, y0, z1), Vector3(PHOTO_X, PHOTO_H, z1), Vector3(PHOTO_X, PHOTO_H, z0)]
		var uvs: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.LEFT)  # faces the track
			st.set_uv(uvs[k])
			# the top 40% of the picture fades out, so its sky melts into the real sky instead of a hard slab edge
			# ...and the two end tiles fade out sideways, so the band has no vertical edge either
			var side: float = clampf((PHOTO_SPAN * 0.5 - absf(verts[k].z)) / tile, 0.0, 1.0)
			st.set_color(Color(1.0, 1.0, 1.0, side * clampf((PHOTO_H - verts[k].y) / (PHOTO_H * 0.4), 0.0, 1.0)))
			st.add_vertex(verts[k])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = load(PHOTO_NIGHT if _lit else PHOTO_DAY) as Texture2D
	mat.albedo_color = Color(_k, _k, _k) if _lit else Color.WHITE
	add_child(_mesh_node("FarShorePhoto", st.commit(), mat))


# --- ferry -----------------------------------------------------------------------------------------

func _build_ferry() -> void:
	_ferry = Node3D.new()
	_ferry.name = "Ferry"
	add_child(_ferry)
	# The licensed Bosphorus ferry (assets_src/pipeline/prepare_ferry.py): surface 0 hull and superstructure with baked
	# colour, surface 1 the windows, which glow warm at night and are dark glass by day.
	var inst: Node = (load(FERRY_KIT) as PackedScene).instantiate()
	var src: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mi := MeshInstance3D.new()
	mi.name = "FerryHull"
	mi.mesh = src.mesh
	inst.free()
	var hull_mat: StandardMaterial3D = _mat(Color.WHITE, 0.0, 0.6)
	hull_mat.vertex_color_use_as_albedo = true
	var win: StandardMaterial3D
	if _lit:
		win = _mat(Color(1.0, 0.75, 0.4), 0.0, 0.4)
		win.emission_enabled = true
		win.emission = Color(1.0, 0.72, 0.35)
		win.emission_energy_multiplier = 2.6 * _k
	else:
		win = _mat(Color(0.05, 0.08, 0.11), 0.4, 0.15)
	mi.set_surface_override_material(0, hull_mat)
	mi.set_surface_override_material(1, win)
	_ferry.add_child(mi)
	_process(0.0)

# --- reflections -----------------------------------------------------------------------------------

## Light streaks on the water (owner reference 2026-12-07: long coloured streaks, red from the towers and the cables,
## gold from the mosque, white from the deck lamps). A reflection on rippled water runs from the light toward the viewer,
## so _aim_streaks turns every streak toward the camera, broken into dashes like ripples. Aimed at one fixed
## road point (s 150) they pointed away from the golden camera at s 542 and never showed there.
func _build_reflections(_track: Track) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 7
	var red: Color = Color(1.0, 0.12, 0.08) * _k * 1.6
	var blue: Color = Color(0.35, 0.5, 1.3) * _k * 1.4
	var gold: Color = Color(1.0, 0.6, 0.2) * _k * 1.6
	var white: Color = Color(1.0, 0.92, 0.78) * _k * 1.1
	var sources: Array = [[CENTRE + Vector3(-TOWER_X, 0.0, 0.0), red, 14.0], [CENTRE + Vector3(TOWER_X, 0.0, 0.0), red, 14.0],
		[CENTRE, blue, 10.0]]  # no mosque streak: the mosque stands on the quay, its streak lay on land
	for x: float in [-420.0, -200.0, -100.0, 100.0, 200.0, 420.0]:
		sources.append([CENTRE + Vector3(x, 0.0, 0.0), white if absf(x) > 150.0 else red, 5.0])
	# The far-shore lights: the open water the start straight looks across lies in front of them (the water under the
	# bridge is behind the Ortakoy quay houses from the road), so their gold and white streaks carry the reflections.
	for i: int in SHORE_STREAKS:
		var z: float = CENTRE.z + lerpf(-PHOTO_SPAN * 0.45, PHOTO_SPAN * 0.45, (float(i) + rng.randf_range(0.2, 0.8)) / float(SHORE_STREAKS))
		sources.append([Vector3(SHORE_X + 10.0, 0.0, z), gold if rng.randf() < 0.65 else white, rng.randf_range(5.0, 9.0)])
	# One soft quad per ripple dash, lying flat on the water; _aim_streaks turns every streak toward the camera.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	_dashes.clear()
	for src: Array in sources:
		var col: Color = src[1]
		for i: int in STREAK_DASHES:
			var t0: float = float(i) / float(STREAK_DASHES)
			var t1: float = (float(i) + 0.75) / float(STREAK_DASHES)  # a quarter gap between dashes
			# full strength from just off the light to the near water, where the streak is largest on screen; the
			# old fade to zero toward the viewer left only specks at the far shore (mmtest 2026-12-07)
			var env: float = smoothstep(0.0, 0.15, t0 + 0.04) * lerpf(1.0, 0.6, t0)
			var w: float = float(src[2]) * 0.3 * rng.randf_range(0.6, 1.2) * lerpf(1.0, 2.5, t0)  # wider toward the viewer; at full width the far dashes merged into horizontal sheets (mmtest2)
			_dashes.append([(src[0] as Vector3) + Vector3(0.0, STREAK_Y, 0.0), t0, t1, w, Color(col.r * 2.5, col.g * 2.5, col.b * 2.5, env * rng.randf_range(0.45, 1.0))])
	mm.instance_count = _dashes.size()
	for i: int in _dashes.size():
		mm.set_instance_color(i, _dashes[i][4])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _glow_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true  # fog turned the far streaks into its own dark blue
	mat.render_priority = 1  # after the transparent water, which otherwise draws over the streaks
	_streaks = MultiMeshInstance3D.new()
	_streaks.name = "WaterReflections"
	_streaks.multimesh = mm
	_streaks.material_override = mat
	_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streaks.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF  # re-aimed in _process
	_streaks.custom_aabb = AABB(Vector3(-4000.0, -10.0, -4000.0), Vector3(8000.0, 20.0, 8000.0))
	add_child(_streaks)
	_aim_from = Vector3(INF, INF, INF)


## A reflection on rippled water runs from the light toward the viewer: every streak points at the camera and stops
## STREAK_CAMERA_GAP_M short of it (under the quay and the road, which hide that end). Re-aimed after 4 m of travel.
func _aim_streaks() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or _streaks == null:
		return
	var eye: Vector3 = cam.global_position
	if eye.distance_squared_to(_aim_from) < 16.0:
		return
	_aim_from = eye
	var mm: MultiMesh = _streaks.multimesh
	for i: int in _dashes.size():
		var d: Array = _dashes[i]
		var at: Vector3 = d[0]
		var to: Vector2 = Vector2(eye.x - at.x, eye.z - at.z)
		var dist: float = maxf(to.length(), 0.001)
		var dir := Vector3(to.x / dist, 0.0, to.y / dist)
		var length: float = clampf(dist - STREAK_CAMERA_GAP_M, 0.0, STREAK_MAX_M)
		var t0: float = d[1]
		var t1: float = d[2]
		var centre: Vector3 = at + dir * (0.5 * (t0 + t1) * length)
		var side := Vector3(-dir.z, 0.0, dir.x)
		# quad: x across the streak (its width), z along it (the dash length), y up
		mm.set_instance_transform(i, Transform3D(Basis(side * (float(d[3]) * 2.0), Vector3.UP, dir * maxf((t1 - t0) * length, 0.01)), centre))


# --- helpers ---------------------------------------------------------------------------------------

func _mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Steel for the bridge: the CC0 blue metal plate, tinted grey, projected triplanar (the boxes have no UVs).
func _steel_mat(tint: Color) -> StandardMaterial3D:
	var m := _mat(tint, 0.0, 0.6)
	m.albedo_texture = load("res://assets/textures/cc0/blue_metal_plate/basecolor.jpg") as Texture2D
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/cc0/blue_metal_plate/normal.jpg") as Texture2D
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.25, 0.25, 0.25)  # about one plate per 4 m
	return m


func _mesh_node(node_name: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	return mi


## Round soft-edged glow quads that face the camera, additive. Optional per-instance scale.
func _glow_node(node_name: String, pos: PackedVector3Array, cols: PackedColorArray, size: float,
		scales: Array[float] = []) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = pos.size()
	for i: int in pos.size():
		var s: float = scales[i] if i < scales.size() else 1.0
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), pos[i]))
		mm.set_instance_color(i, cols[i])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _glow_texture()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


static func _glow_texture() -> ImageTexture:
	if _glow == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y: int in 32:
			for x: int in 32:
				var d: float = Vector2(float(x) - 15.5, float(y) - 15.5).length() / 15.5
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(clampf(1.0 - d, 0.0, 1.0), 2.0)))
		_glow = ImageTexture.create_from_image(img)
	return _glow


## Axis-aligned box as 12 triangles (6 quads).
static func _box(st: SurfaceTool, c: Vector3, h: Vector3) -> void:
	for ax: int in 3:
		var u_ax: int = (ax + 1) % 3
		var v_ax: int = (ax + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var m: Vector3 = c
			m[ax] += sg * h[ax]
			var u: Vector3 = Vector3.ZERO
			var v: Vector3 = Vector3.ZERO
			u[u_ax] = h[u_ax]
			v[v_ax] = h[v_ax]
			_quad(st, [m - u - v, m + u - v, m + u + v, m - u + v])


## Square-section bar from a to b (a cable or a hanger): four side quads, no caps.
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, w: float) -> void:
	var d: Vector3 = b - a
	if d.length_squared() < 1e-6:
		return
	d = d.normalized()
	var ref: Vector3 = Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	var u: Vector3 = d.cross(ref).normalized() * w
	var v: Vector3 = d.cross(u).normalized() * w
	var dirs: Array[Vector3] = [u, v, -u, -v]
	for k: int in 4:
		var p0: Vector3 = a + dirs[k]
		var p1: Vector3 = a + dirs[(k + 1) % 4]
		var p2: Vector3 = b + dirs[(k + 1) % 4]
		var p3: Vector3 = b + dirs[k]
		_quad(st, [p0, p1, p2, p3])


static func _quad(st: SurfaceTool, p: Array[Vector3]) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.add_vertex(p[k])


## Quad whose normal faces `out`, whatever the winding of p.
static func _quad_out(st: SurfaceTool, p: Array[Vector3], out: Vector3) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if n.dot(out) < 0.0:
		p = [p[3], p[2], p[1], p[0]]
	_quad(st, p)


## Quad whose normal faces `out`, with a colour per corner (reordered with the winding).
static func _quad_out_c(st: SurfaceTool, p: Array[Vector3], out: Vector3, c: Array[Color]) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if n.dot(out) < 0.0:
		p = [p[3], p[2], p[1], p[0]]
		c = [c[3], c[2], c[1], c[0]]
	_quad_c(st, p, c)


static func _quad_c(st: SurfaceTool, p: Array[Vector3], c: Array[Color]) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(c[k])
		st.add_vertex(p[k])
