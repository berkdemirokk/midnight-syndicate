class_name FarScenery
extends Node3D
## Far scenery across the Bosphorus on the bogaz track, built from code (no asset files):
## a 1 km suspension bridge over the strait (it replaces the flat skyline_bridge card, see HIDES_ASSET), a far shore
## that is a photo of a hillside city (day picture by day, night picture with its lit windows at night), a two-deck ferry on a line parallel to the
## shore, and light reflections on the water under the bridge. Positions are world metres of the bogaz frame.
## Add this node under the Track (the Track sits at the origin) and call setup() after the Track has built its city.

const BRIDGE_HILL: Script = preload("res://world/landmarks/bridge_hill.gd")
const HIDES_ASSET: String = "skyline"  ## the flat skyline cards (bridge, far city with lit windows) that setup() hides: the 3D far shore replaces them
## Bridge midspan over the strait. z 900: the whole bridge stands far ahead of the coast road (its loop ends at z 330), so no
## deck or tower is ever over the road, and the near side span passes behind the Ortakoy mosque (MOSQUE_AT), not over it.
const CENTRE: Vector3 = Vector3(650.0, 0.0, 900.0)
## The deck runs 30 degrees off the strait's normal, its far end further up the strait. Square to the strait (z 800, no
## turn) the coast road saw both towers edge-on, one grey slab each; turned, the two legs and the portals of the H show.
const BRIDGE_YAW: float = -PI / 6.0
const MOSQUE_KIT: String = "res://assets/world/kits/landmarks/landmark_mosque_v2_lod1.glb"  ## v2 (2026-12-07, 8.6k tris)  ## the mosque kit's mid LOD (about 5 000 triangles): drum windows, minaret balconies and the arcaded front read at 560 m, the 600 triangle LOD2 was a pale block
const MOSQUE_AT: Vector3 = Vector3(255.0, 0.0, 570.0)  ## batch 6: 90 m toward the bridge's near end (was x 345) so the day dome clears the yali roof in the chase view  ## the Ortakoy shoreline: the mosque stands in front of the near tower's foot
const MOSQUE_SCALE: float = 2.8  ## v2 kit: at 2.0 the hall and dome hid behind the waterfront yali in the chase view (pass 3 Bogaz day); 2.8 lifts the dome over its roof  ## the hall is 20 m wide: a 48 m hall with minarets near 100 m, a silhouette that reads at 560 m, even by day
const MOSQUE_AO: float = 0.9  ## share of the kit's baked AO x stone tint in the unshaded far mosque (0 was the flat cream block)
const MOSQUE_YAW: float = -2.36  ## hall front (kit +Z) turned toward the road, south-west
## Mosque colours per kit surface: [day, night lit, night shadow] (unshaded, linear). After dark the ground floods wash
## the stone gold: lit and shadow are the two ends of a ramp, so reveals and side faces fall to brown instead of a paler
## cream (stone 0.78, 0.6, 0.38 on every face read as a pale cut-out, GPU baseline 2026-12-10). The dome stays cooler
## and dimmer than the walls, the windows are the brightest thing on the hall.
const MOSQUE_COLOURS: Dictionary = {
	"M_Stone": [Color(0.74, 0.66, 0.52), Color(0.92, 0.66, 0.36), Color(0.1, 0.05, 0.03)],  # night lit was 0.95, 0.5, 0.14: saturated orange gold; warm white with a slight amber now (final production 2026-12-14)
	"M_Dome": [Color(0.24, 0.40, 0.40), Color(0.25, 0.25, 0.28), Color(0.04, 0.04, 0.06)],
	"M_Glass": [Color(0.12, 0.15, 0.19), Color(1.0, 0.84, 0.46), Color(1.0, 0.84, 0.46)]}
## Day light baked into the unshaded far mosque: cool sky fill everywhere plus the warm sun times N.L of the scene's sun,
## so its shade side matches the street's (round 2: a fixed key from behind the hall lit the roofs and left the road-side
## front at 0.46 under the fog, a grey ghost).
const MOSQUE_DAY_FILL: Color = Color(0.34, 0.34, 0.38)  ## shade side: 0.40, 0.45, 0.56 left it a pale grey under the fog, 0.26, 0.3, 0.4 a blue-grey ghost from the bridge view
const MOSQUE_DAY_SUN: Color = Color(1.05, 0.92, 0.7)  ## 0.86, 0.77, 0.6: lit and shaded faces a few levels apart under the fog, flat khaki
const MOSQUE_DAY_HAZE: Color = Color(0.42, 0.52, 0.68)  ## day: own aerial perspective (about the horizon sky), linear; the scene fog greyed both faces to a flat khaki at 420 m
const MOSQUE_DAY_HAZE_K: float = 0.1
const MOSQUE_NIGHT_GAIN: float = 1.12  ## unshaded albedo scale after dark: vertex colour is 8 bit, this lifts the windows over 1 so they bloom
const DECK_Y: float = 75.0  ## deck top above the sea, m
const TOWER_X: float = 300.0  ## tower distance from the centre, m (main span 600 m)
const END_X: float = 500.0  ## deck end distance from the centre, m (1 km deck)
const TOWER_H: float = 130.0  ## tower top above the deck, m
const TOWER_KIT: String = "res://assets/world/kits/landmarks/bridge_tower_far.glb"  ## Blender H-frame: one leaning leg per cable plane, three portals, saddles (2026-12-10; the 12-08 kit had four posts split along the deck)
const TOWER_AO: float = 0.8  ## share of the tower kit's baked AO in its vertex colour
const LAMP_POST_M: float = 9.0  ## deck lamp post height above the deck
const STEEL_DAY: Color = Color(0.2, 0.2, 0.21)  ## tower steel by day (unshaded: the face shade and the kit's baked AO carry the form); 0.46-0.56 read near white against the bright day sky, 0.27-0.35 still a pale ghost in the race frame, blue 0.25-0.30 pale blue on blue sky
const DAY_HAZE: Color = Color(0.3, 0.44, 0.7)  ## the bridge's own aerial perspective by day (linear, about the horizon sky behind it): its fog is off, the scene fog bleached the whole bridge white at 700 m; 0.6, 0.72, 0.88 was paler than that sky and bleached it anyway
const FACE_MUL: Array[float] = [1.0, 0.45, 0.55, 0.5]  ## shade of a tower's -X, +X, -Z, +Z faces (bridge frame; -X and -Z look at the coast road): the lit side reads against the dark ones
## By day the Bogaz sun stands over the sea side (TimeOfDay azimuth 30): the -Z faces take it, the -X faces the road sees most
## are in shade, so the towers read as dark steel with a lit edge against the pale horizon (1.0 on -X was a pale ghost).
const DAY_FACE_MUL: Array[float] = [0.4, 0.36, 1.1, 0.4]
const INNER_MUL: float = 0.7  ## extra shade of the faces that look into the gap between the two legs
const CABLE_Z: float = 10.0  ## cable offset from the centre line, m
## Night look of the bridge (2026-12-03, owner's target frame: red-lit towers and a violet cable necklace over the strait;
## the warm-white towers and the pale blue necklace read as an unlit grey bridge from the coast road).
const SUNSET_LIGHT: float = 0.2  ## light level at sunset (night 1): at 0.6 the golden-hour bridge was floodlit pink and the far mosque gold under a bright sky
const SUNSET_PHOTO: Color = Color(0.6, 0.62, 0.72)  ## far-shore day picture at sunset: dimmed and cooled, it stands in haze against the light
const NIGHT_FLOOD: Color = Color(1.0, 0.1, 0.1)  ## tower floodlight hue: the vertex level times this (1.0, 0.13, 0.12 at gain 1.5 clipped to salmon pink; 1.0, 0.07, 0.09 until 2026-12-14)
const NIGHT_GAIN: float = 0.95  ## unshaded albedo scale of the bridge after dark. Final production (2026-12-14): was 1.15, over 1 the whole lit steel bloomed like a neon sign; the red stays, under the clip point
const NIGHT_HALO: float = 0.16  ## floodlight halo strength up the legs (0.75 on top of the emissive legs flattened them to one red block)
## Red since 2026-12-07 (owner reference: small red lights along the cables, white lamps on the deck); was violet 1.15, 0.5, 2.0
const NECKLACE_COLOUR: Color = Color(2.0, 0.4, 0.34)  ## 2.6 until 2026-12-14 (less neon); 1.9, 0.22, 0.16 at 3 m spacing was a faint dull line on the Low frame
const NECKLACE_SIZE: float = 4.5  ## m (was 1.5, 2.2, 3.0): one lamp every 8 m, each a dot at 700 m
const HANGER_LIGHT: Color = Color(1.5, 1.7, 2.3)  ## cool white light strings down the hangers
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
const STREAK_CAMERA_GAP_M: float = 25.0  ## a streak ends this far before the camera; below the quay and road (STREAK_Y) the ground hides the rest. At 0.3 m up it summed into a gold sheet on the road
const STREAK_Y: float = -0.7  ## above the Bogaz water plane (water_00 at -1.2) and its swell, below the quay and the road (0), which hide the near end
const FERRY_KIT: String = "res://assets/world/kits/bosphorus/ferry_lod0.glb"

## Light level: 1 at night, 0.6 at sunset, 0 by day. Lights, emission and reflections follow it.
var with_bridge: bool = true  ## false on a track whose water side has no bridge in view (set before setup)
var _k: float = 0.0
var _lit: bool = false
var _ferry: Node3D = null
var _streaks: MultiMeshInstance3D = null
var _dashes: Array = []  ## [light position, t0, t1, width m, colour, near end m from the eye] per ripple dash
var _aim_from: Vector3 = Vector3(INF, INF, INF)
var _key: Vector3 = Vector3(0.76, 0.64, -0.1)  ## day: world vector toward the sun (about the Bogaz day sun), read from the track in setup
var _phase: float = 0.5  ## starts mid-run, so the ferry is on screen early in a capture
static var _glow: ImageTexture = null


## Builds the scene for one time of day ("day", "sunset" or "night"). Safe to call again: it rebuilds.
func setup(track: Track, time_of_day_id: String) -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_ferry = null
	_streaks = null
	_k = 1.0 if time_of_day_id == "night" else (SUNSET_LIGHT if time_of_day_id == "sunset" else 0.0)
	_lit = _k > 0.0
	if time_of_day_id != "night":  # night colours ignore the key
		_key = _scene_sun(track, time_of_day_id)
	if track != null:
		for n: Node in track.find_children("*" + HIDES_ASSET + "*", "", true, false):
			if n is Node3D:
				(n as Node3D).visible = false
	if with_bridge:
		_build_bridge()
		_build_mosque()
		_build_landing(track, time_of_day_id)
	_build_shore()
	_build_ferry()
	if _lit and with_bridge:  # the streaks lie under the bridge lamps
		_build_reflections(track)


## The hill the near deck end and its cable run into (bridge_hill.gd). It stands beside this node under the track, with its
## own budget and test (test_bridge_hill.gd); without a track (the budget tests of this slice) there is no landing.
func _build_landing(track: Track, time_of_day_id: String) -> void:
	if track == null:
		return
	var old: Node = track.get_node_or_null("BridgeHill")
	if old != null:
		old.free()
	var hill: MeshInstance3D = BRIDGE_HILL.new()
	hill.build(time_of_day_id, _key, Settings.get_preset_id() == "low")
	hill.layers = 1 << 4  # the props layer: far past the road mirror's clip
	track.add_child(hill)


func _process(delta: float) -> void:
	_aim_streaks()
	if _ferry == null:
		return
	_phase = fposmod(_phase + delta * FERRY_SPEED / FERRY_RUN, 2.0)  # one out-and-back run is 2.0
	var going_out: bool = _phase < 1.0
	var p: float = _phase if going_out else 2.0 - _phase
	_ferry.position = Vector3(FERRY_X, -0.2, lerpf(-FERRY_RUN * 0.5, FERRY_RUN * 0.5, p))
	_ferry.basis = Basis.looking_at(Vector3(0.0, 0.0, 1.0 if going_out else -1.0))


## The track's sun for this hour (as CityBuilder aims it), so the baked shade of the far mosque agrees with the street.
func _scene_sun(track: Track, time_of_day_id: String) -> Vector3:
	if track == null:
		return _key
	var t: Vector3 = track.get_tangent_at(0.0)
	return TimeOfDay.preset(time_of_day_id).for_track(track.scene_file_path).sun_vector(rad_to_deg(atan2(t.x, t.z)))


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

## Tower vertex colour at height y (m above the sea): pale steel by day, a shade darker toward the water; after dark the
## red floodlight, strongest at the deck where the lamps stand, fading up the legs and down to the water.
func _bridge_tower_colour(y: float) -> Color:
	var day: Color = STEEL_DAY * lerpf(0.8, 1.0, clampf(y / (DECK_Y + TOWER_H), 0.0, 1.0))
	var level: float = lerpf(1.0, 0.5, clampf((y - DECK_Y) / TOWER_H, 0.0, 1.0)) if y >= DECK_Y else lerpf(0.3, 1.0, clampf(y / DECK_Y, 0.0, 1.0))
	return day.lerp(NIGHT_FLOOD * level, _k)


## Share of DAY_HAZE at bridge x: the near tower keeps its tones, the far end fades into the strait. Day only (fog off).
func _haze_at(lx: float) -> float:
	return 0.0 if _lit else lerpf(0.03, 0.2, clampf((lx + END_X) / (2.0 * END_X), 0.0, 1.0))


## A bridge tone: the day colour, turning into the night colour with the light level.
func _tone(day: Color, night: Color) -> Color:
	return day.lerp(night, _k)


## Built in the bridge's own frame (x along the deck, origin at midspan on the sea); every node gets the turned frame.
func _build_bridge() -> void:
	var xf := Transform3D(Basis(Vector3.UP, BRIDGE_YAW), CENTRE)
	var tower_st := SurfaceTool.new()
	tower_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kit: Array = _tower_kit()
	for sx: float in [-TOWER_X, TOWER_X]:
		_add_kit_tower(tower_st, kit, Vector3(sx, 0.0, 0.0))
	var st := SurfaceTool.new()  # deck, cables, hangers and piers: one unshaded mesh, its tones are vertex colours
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The deck from the coast road, 70 m below it: a pale parapet band, the girder web in shade under it, the dark soffit
	# (one grey slab with a sub-pixel truss read as a thin line). After dark the parapet is the red light line of the deck.
	st.set_color(_tone(Color(0.32, 0.34, 0.37), Color(0.05, 0.05, 0.07)))
	_box(st, Vector3(0.0, DECK_Y - 0.5, 0.0), Vector3(END_X, 0.5, 11.0))
	for sz: float in [-11.3, 11.3]:
		st.set_color(_tone(Color(0.4, 0.42, 0.46), Color(1.0, 0.08, 0.1)))
		_box(st, Vector3(0.0, DECK_Y + 0.1, sz), Vector3(END_X, 1.3, 0.3))
		st.set_color(_tone(Color(0.17, 0.19, 0.23), Color(0.1, 0.03, 0.04)))
		_box(st, Vector3(0.0, DECK_Y - 3.2, sz * 0.97), Vector3(END_X, 2.0, 0.3))
	st.set_color(_tone(Color(0.06, 0.07, 0.09), Color(0.02, 0.02, 0.03)))
	_box(st, Vector3(0.0, DECK_Y - 4.4, 0.0), Vector3(END_X, 0.8, 10.6))
	for gx: int in range(-495, 496, 15):  # web stiffeners on the road side (the far side is never seen) and a lamp post on both edges every 30 m: the deck's rhythm
		var x: float = float(gx)
		st.set_color(_tone(Color(0.09, 0.1, 0.13), Color(0.03, 0.01, 0.02)))
		_quad(st, [Vector3(x - 0.7, DECK_Y - 5.2, -11.3), Vector3(x + 0.7, DECK_Y - 5.2, -11.3), Vector3(x + 0.7, DECK_Y - 1.2, -11.3), Vector3(x - 0.7, DECK_Y - 1.2, -11.3)])
		if gx % 30 == 0:
			st.set_color(_tone(Color(0.2, 0.22, 0.25), Color(0.12, 0.1, 0.09)))
			for sz: float in [-11.3, 11.3]:
				_quad(st, [Vector3(x - 0.4, DECK_Y + 1.4, sz), Vector3(x + 0.4, DECK_Y + 1.4, sz), Vector3(x + 0.4, DECK_Y + LAMP_POST_M, sz), Vector3(x - 0.4, DECK_Y + LAMP_POST_M, sz)])
	# Side spans stand on slender twin piers (no hangers there); the main span hangs from the cables.
	# the pale 0.34 flat tone read as two bare white posts under the deck from the coast road (first_minute 12 s, 2026-12-15 review):
	# a darker concrete, and a steel cross-beam that ties each twin to the girder
	for sx: float in [-1.0, 1.0]:
		for k: int in [1, 2, 3]:
			var px: float = sx * (TOWER_X + 50.0 * float(k))
			st.set_color(_tone(Color(0.17, 0.165, 0.155), Color(0.04, 0.035, 0.04)))
			for sz: float in [-7.0, 7.0]:
				_box(st, Vector3(px, (DECK_Y - 5.0) * 0.5 - 2.0, sz), Vector3(1.4, (DECK_Y - 5.0) * 0.5 + 2.0, 1.4))
			st.set_color(_tone(Color(0.09, 0.09, 0.1), Color(0.03, 0.03, 0.04)))
			_box(st, Vector3(px, DECK_Y - 6.0, 0.0), Vector3(1.0, 1.0, 8.4))
	# Cables 1.2 m and hanger ribbons 1 m wide: at 0.9 m and 0.44 m they fell under a Low pixel at 700 m and broke into dashes.
	for sz: float in [-CABLE_Z, CABLE_Z]:
		st.set_color(_tone(Color(0.07, 0.08, 0.1), Color(0.3, 0.03, 0.04)))  # day: thin dark lines against the sky (0.12 merged into the haze)
		var prev := Vector3(-END_X, cable_height(-END_X), sz)
		for i: int in 32:  # 30 chords over the main span's parabola, one straight run per side span
			var lx: float = lerpf(-TOWER_X, TOWER_X, float(i) / 30.0) if i < 31 else END_X
			var p := Vector3(lx, cable_height(lx), sz)
			_bar(st, prev, p, 0.6)
			prev = p
		st.set_color(_tone(Color(0.11, 0.12, 0.15), Color(0.16, 0.02, 0.03)))  # day: 0.19 hangers summed into a pale curtain at 700 m
		for lx: int in range(-285, 286, 15):
			_ribbon(st, Vector3(float(lx), cable_height(float(lx)), sz), Vector3(float(lx), DECK_Y, sz), 0.5)
	var mat := StandardMaterial3D.new()  # unshaded: the tones above are the look on every preset; self-lit after dark
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gain: float = lerpf(1.0, NIGHT_GAIN, _k)
	mat.albedo_color = Color(gain, gain, gain)
	mat.disable_fog = _k <= 0.0 or _k >= 1.0  # a lit bridge shows through the night haze; by day it carries DAY_HAZE; the sunset fog stays
	var arrays: Array = st.commit_to_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in verts.size():
		tones[i] = tones[i].lerp(DAY_HAZE, _haze_at(verts[i].x))
	arrays[Mesh.ARRAY_COLOR] = tones
	var deck := ArrayMesh.new()
	deck.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var nodes: Array[Node3D] = [_mesh_node("BridgeDeck", deck, mat), _mesh_node("BridgeTowers", tower_st.commit(), mat)]
	if _lit:
		nodes.append_array(_bridge_lights())
	for n: Node3D in nodes:
		n.transform = xf
		add_child(n)


## Night lights of the bridge, in its own frame: the red necklace on both cables, white strings down the hangers, the
## deck lamps on their posts, a beacon on each tower mast and soft floodlight halos up the legs.
func _bridge_lights() -> Array[Node3D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var pos := PackedVector3Array()
	var cols := PackedColorArray()
	for sz: float in [-CABLE_Z, CABLE_Z]:
		for i: int in range(-62, 63):
			var lx: float = float(i) * 8.0
			pos.append(Vector3(lx, cable_height(lx) + 0.9, sz))
			cols.append(NECKLACE_COLOUR * (0.85 + 0.3 * rng.randf()) * _k)
	var out: Array[Node3D] = [_glow_node("BridgeNecklace", pos, cols, 2.2 if "--diag-no-night-look" in OS.get_cmdline_user_args() else NECKLACE_SIZE)]
	pos = PackedVector3Array()
	cols = PackedColorArray()
	for sz: float in [-CABLE_Z, CABLE_Z]:
		for lx: int in range(-285, 286, 15):
			var y: float = DECK_Y + 6.0
			while y < cable_height(float(lx)) - 4.0:
				pos.append(Vector3(float(lx), y, sz))
				cols.append(HANGER_LIGHT * (0.7 + 0.5 * rng.randf()) * _k)
				y += 9.0
	out.append(_glow_node("BridgeHangerLights", pos, cols, 2.8))
	pos = PackedVector3Array()
	cols = PackedColorArray()
	for sz: float in [-11.3, 11.3]:  # on the post tops: at parapet height the far row hid behind the deck
		for gx: int in range(-480, 481, 30):
			pos.append(Vector3(float(gx), DECK_Y + LAMP_POST_M + 0.4, sz))
			cols.append(Color(2.6, 2.4, 2.0) * _k)
	out.append(_glow_node("BridgeDeckLamps", pos, cols, 3.6))
	pos = PackedVector3Array()
	cols = PackedColorArray()
	var sizes: Array[float] = []
	for sx: float in [-TOWER_X, TOWER_X]:
		for sz: float in [-1.0, 1.0]:
			pos.append(Vector3(sx, DECK_Y + TOWER_H + 11.0, sz * 11.0))
			cols.append(Color(2.2, 0.08, 0.05) * _k)  # aviation red on the two masts
			sizes.append(4.5)
			for hy: float in [5.0, 45.0, 85.0, 120.0]:
				pos.append(Vector3(sx, DECK_Y + hy, sz * lerpf(13.8, 11.0, hy / TOWER_H)))
				cols.append(NIGHT_FLOOD * (NIGHT_HALO * (1.0 - hy / 180.0)) * _k)
				sizes.append(30.0)
	out.append(_glow_node("BridgeTowerLights", pos, cols, 1.0, sizes))
	return out


## The Blender tower kit (assets_src/world/kit_landmarks/build_bridge_tower_far.py): [[verts, normals, colours,
## indices, transform, is_concrete] per surface], or [] when the kit is missing (then the bridge has no towers).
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


## One kit tower into the tower mesh at c (bridge frame): vertex colour = the day steel / floodlight level at that
## height x a shade per face direction (FACE_MUL; undersides dark by day, lit by the floods after dark) x the kit's
## baked AO, so the two legs, the portals and the collars read as form on an unshaded material.
func _add_kit_tower(st: SurfaceTool, kit: Array, c: Vector3) -> void:
	var up: float = lerpf(1.0, 0.45, _k)
	var down: float = lerpf(0.4, 1.0, _k)
	var haze: float = _haze_at(c.x)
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
			var lp: Vector3 = xf * verts[j]
			var col: Color = _tone(Color(0.5, 0.49, 0.46), Color(0.22, 0.05, 0.05)) if concrete else _bridge_tower_colour(lp.y)
			var fm: Array[float] = [lerpf(DAY_FACE_MUL[0], FACE_MUL[0], _k), lerpf(DAY_FACE_MUL[1], FACE_MUL[1], _k), lerpf(DAY_FACE_MUL[2], FACE_MUL[2], _k), lerpf(DAY_FACE_MUL[3], FACE_MUL[3], _k)]
			var face: float = (fm[0] * maxf(-nw.x, 0.0) + fm[1] * maxf(nw.x, 0.0) + fm[2] * maxf(-nw.z, 0.0)
				+ fm[3] * maxf(nw.z, 0.0) + up * maxf(nw.y, 0.0) + down * maxf(-nw.y, 0.0)) / maxf(absf(nw.x) + absf(nw.y) + absf(nw.z), 0.001)
			if not concrete and absf(lp.z) > 0.5 and nw.z * lp.z < -0.5:
				face *= INNER_MUL  # a leg's face that looks across the gap at the other leg
			face = lerpf(face, face * face, _k)  # after dark the faces part further: the bright red clips, and one shade read as a flat block
			var occ: float = 1.0
			if ao != null:
				var a: Color = (ao as PackedColorArray)[j]
				occ = lerpf(1.0, (a.r + a.g + a.b) / 3.0, TOWER_AO)
			st.set_color(Color(col.r * face * occ, col.g * face * occ, col.b * face * occ).lerp(DAY_HAZE, haze))
			st.set_normal(nw)
			st.add_vertex(lp + c)


# --- mosque ----------------------------------------------------------------------------------------

## The mosque kit's far LOD merged into one unshaded mesh (one draw): colours per surface with a fake key-light shade
## baked in, floodlit gold at night. The kit has the dome and the two minarets, so the silhouette reads from the road.
func _build_mosque() -> void:
	if not ResourceLoader.exists(MOSQUE_KIT):
		return
	var inst: Node = (load(MOSQUE_KIT) as PackedScene).instantiate()
	var xf := Transform3D(Basis(Vector3.UP, MOSQUE_YAW).scaled(Vector3.ONE * MOSQUE_SCALE), MOSQUE_AT)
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
			var tones: Array = MOSQUE_COLOURS.get(src.resource_name if src != null else "", MOSQUE_COLOURS["M_Stone"])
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
				var day_light: Color = (MOSQUE_DAY_FILL + MOSQUE_DAY_SUN * maxf(nw.dot(_key), 0.0)) * lerpf(0.8, 1.0, clampf((wp.y - MOSQUE_AT.y) / 40.0, 0.0, 1.0))  # sun and sky fill plus a darker foot: a lit mass, not a flat white card
				var tint: Color = Color.WHITE
				if ao != null:
					tint = Color.WHITE.lerp((ao as PackedColorArray)[j], MOSQUE_AO)
				# Night: ground floods aimed at the road side. Faces toward the road are lit, side faces fall off, the
				# light fades with height and never reaches a surface that looks up (cornice tops, roofs), and the
				# baked AO squared digs the reveals: the shade picks a colour on the surface's lit-to-shadow ramp.
				var h: float = clampf((wp.y - MOSQUE_AT.y) / 90.0, 0.0, 1.0)
				var night_shade: float = lerpf(0.22, 1.0, clampf(nw.dot(front) * 0.5 + 0.5, 0.0, 1.0)) * lerpf(1.0, 0.5, h) * lerpf(1.0, 0.3, maxf(nw.y, 0.0))
				var occ: float = (tint.r + tint.g + tint.b) / 3.0
				var night: Color = (tones[2] as Color).lerp(tones[1], clampf(night_shade * occ * occ, 0.0, 1.0))
				var day: Color = tones[0]
				var lit_day := Color(day.r * day_light.r * tint.r, day.g * day_light.g * tint.g, day.b * day_light.b * tint.b)
				st.set_color((lit_day.lerp(MOSQUE_DAY_HAZE, MOSQUE_DAY_HAZE_K) if _k <= 0.0 else lit_day).lerp(night, _k))
				st.set_normal(nw)
				st.add_vertex(wp)
	inst.free()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	var gain: float = lerpf(1.0, MOSQUE_NIGHT_GAIN, _k)
	mat.albedo_color = Color(gain, gain, gain)
	mat.disable_fog = _k <= 0.0 or _k >= 1.0  # floodlit: the night haze only greyed the gold; by day it carries MOSQUE_DAY_HAZE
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
	var night_photo: bool = _k >= 1.0  # sunset keeps the day picture: the night one at 0.6 was a dark slab with lit windows under a bright sky
	mat.albedo_texture = load(PHOTO_NIGHT if night_photo else PHOTO_DAY) as Texture2D
	mat.albedo_color = Color(_k, _k, _k) if night_photo else (SUNSET_PHOTO if _lit else Color.WHITE)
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
	var red: Color = Color(1.0, 0.1, 0.07) * _k * 1.8
	var gold: Color = Color(1.0, 0.6, 0.2) * _k * 1.6
	var white: Color = Color(1.0, 0.92, 0.78) * _k * 1.1
	var xf := Transform3D(Basis(Vector3.UP, BRIDGE_YAW), CENTRE)
	# [light position on the water, colour, width of the light m]; no mosque streak: the mosque stands on the quay, its streak lay on land
	var sources: Array = [[xf * Vector3(-TOWER_X, 0.0, 0.0), red, 26.0], [xf * Vector3(TOWER_X, 0.0, 0.0), red, 26.0]]
	for x: float in [-420.0, -230.0, -150.0, -70.0, 0.0, 70.0, 150.0, 230.0]:  # the deck's red line and its white lamps, over the water side of the span
		sources.append([xf * Vector3(x, 0.0, 0.0), white if int(absf(x)) % 140 == 0 else red, 7.0])
	# The far-shore lights: the open water the start straight looks across lies in front of them (the water under the
	# bridge is behind the Ortakoy quay houses from the road), so their gold and white streaks carry the reflections.
	for i: int in SHORE_STREAKS:
		var z: float = CENTRE.z + lerpf(-PHOTO_SPAN * 0.45, PHOTO_SPAN * 0.45, (float(i) + rng.randf_range(0.2, 0.8)) / float(SHORE_STREAKS))
		sources.append([Vector3(SHORE_X + 10.0, 0.0, z), gold if rng.randf() < 0.65 else white, rng.randf_range(3.0, 7.0)])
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
		var near: float = STREAK_CAMERA_GAP_M * rng.randf_range(1.0, 3.5)  # streaks that all stopped at one distance ended on one screen row, like a barcode
		for i: int in STREAK_DASHES:
			var t0: float = float(i) / float(STREAK_DASHES)
			var t1: float = (float(i) + rng.randf_range(0.8, 1.15)) / float(STREAK_DASHES)  # ripples of uneven length: some touch, some leave a gap
			# strongest under the light, at the horizon, fading toward the viewer
			var env: float = lerpf(1.0, 0.45, t0)
			var w: float = float(src[2]) * rng.randf_range(0.6, 1.2)
			_dashes.append([(src[0] as Vector3) + Vector3(0.0, STREAK_Y, 0.0), t0, t1, w, Color(col.r * 2.5, col.g * 2.5, col.b * 2.5, env * rng.randf_range(0.45, 1.0)), near])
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
## STREAK_CAMERA_GAP_M or more short of it (under the quay and the road, which hide that end). Re-aimed after 4 m of travel.
## The dashes are spaced evenly in 1 / distance from the eye, which is evenly down the screen: spaced evenly in metres,
## eleven of twelve lay within a few pixels of the horizon from the road (2 m eye height) and the streak read as one flat
## blob at the far shore. Width follows the distance too, so the streak keeps the light's width on screen and fans out.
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
		var inv_far: float = 1.0 / maxf(dist, float(d[5]))
		var d0: float = 1.0 / lerpf(inv_far, 1.0 / float(d[5]), float(d[1]))  # eye distance of the dash's far end
		var d1: float = 1.0 / lerpf(inv_far, 1.0 / float(d[5]), float(d[2]))
		var mid: float = 0.5 * (d0 + d1)
		var side := Vector3(-dir.z, 0.0, dir.x)
		# quad: x across the streak (its width), z along it (the dash length), y up
		mm.set_instance_transform(i, Transform3D(Basis(side * (float(d[3]) * mid * inv_far * lerpf(1.0, 2.2, float(d[1]))), Vector3.UP, dir * maxf(d0 - d1, 0.01)), at + dir * (dist - mid)))

# --- helpers ---------------------------------------------------------------------------------------

func _mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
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
	mat.disable_fog = true  # lamps pierce the night haze: fogged, the necklace was a faint line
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


## Flat crossed ribbon from a to b (a hanger): two quads, half the triangles of _bar.
static func _ribbon(st: SurfaceTool, a: Vector3, b: Vector3, w: float) -> void:
	for side: Vector3 in [Vector3(w, 0.0, 0.0), Vector3(0.0, 0.0, w)]:
		_quad(st, [a - side, a + side, b + side, b - side])


## Square-section bar from a to b (a cable): four side quads, no caps.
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
