extends Node3D
## Taksim festive dressing, all from the layout's first-row facades:
##  - lit ornament garlands (taksim_garland.png on one card) hung facade to facade across the street, every 25 m on High
##    and Medium, every 50 m on Low, where both frontages are close; kept clear of the bulb festoons, the start line
##    and the traffic lights
##  - flags of Turkey on short wall poles, every 40 m, alternating sides, above the shop signs
##  - the vista landmarks (vista_sites.json), floodlit after dark: the watch tower beyond the return run, the
##    Galata-type tower on the axis of the Cumhuriyet / Istiklal straight and the gateway arch spanning the road near
##    its end (a site with "s" stands on the track at that offset; garlands and flags keep clear of it)
## Cards are MultiMeshes in 200 m chunks with a visibility range; nothing here casts shadows or collides.

const GARLAND_TEX: Texture2D = preload("res://assets/world/istanbul_taksim/dressing/taksim_garland.png")
const FLAG_TEX: Texture2D = preload("res://assets/world/istanbul_taksim/dressing/taksim_flag.png")
const CARD_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_card.gdshader")
const VISTA_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_vista.gdshader")
const BEAM_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_beam.gdshader")
const SHOP_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_shop.gdshader")
const ARCH_OPENING_HALF_M: float = 5.6  ## build_landmarks.py build_arch ow
const ARCH_KERB_M: float = 0.15
const LAYOUT: String = "res://assets/world/istanbul_taksim/istanbul_taksim_layout.json"
const SITES: String = "res://assets/world/istanbul_taksim/vista_sites.json"
const GARLAND_W: float = 18.0  ## card size the texture was drawn for (hooks at the top corners)
const GARLAND_H: float = 4.533  ## the drawing fills the top 3.4 m (384 of 512 rows)
const GARLAND_HOOK_M: float = 7.3  ## hook height above the road
const GARLAND_STEP: Dictionary = {"high": 25.0, "medium": 25.0, "low": 50.0}
const GARLAND_RANGE: Dictionary = {"high": 220.0, "medium": 180.0, "low": 140.0}
const FLAG_W: float = 1.6
const FLAG_H: float = 3.2
const FLAG_STEP_M: float = 40.0
const FLAG_MOUNT_M: float = 10.6  ## pole height on the facade: the cloth ends about 7.5 m up, above the blade signs
const FLAG_RANGE: Dictionary = {"high": 150.0, "medium": 120.0, "low": 80.0}
const FRONT_MIN_M: float = 7.0  ## a first-row front this far to this far from the centre line carries a hook
const FRONT_MAX_M: float = 13.0
const CHUNK_M: float = 200.0
## Flags of Turkey hung flat from first-floor balcony rails near the tram (concept 03: big flags on the fronts at the
## street's head): [track offset, side 0 left / 1 right]. Bigger than the pole flags, the cloth top on the rail.
const BALCONY_FLAGS: Array = [[92.0, 1], [180.0, 0], [560.0, 0], [602.0, 1], [668.0, 0], [712.0, 1], [744.0, 0], [820.0, 1]]
const BALCONY_FLAG_SCALE: float = 1.3
const BALCONY_RAIL_M: float = 7.9  ## balcony rail height above the road (kit storey 3.4 m, second floor rail)
const BALCONY_OUT_M: float = 0.95  ## the cloth hangs just outside the balcony slab
## Stone tones per building (the Beyoglu kit's trim stone): honey limestone, the kit's cream and a cool grey, so the
## street no longer reads one cream from end to end. albedo_mul factors on the kit's own value; picked per block.
## One dominant light colour at night (lead, NFS/Asphalt study): the few cyan neon fills of the layout turn to the
## street's warm tungsten, so the tram front and the shop light read as one mood.
const WARM_NEON: Color = Color(1.0, 0.72, 0.32)
## Searchlight shafts behind the gateway arch toward the tower, High night only: [lean across the road deg, lean back deg]
const BEAMS: Array = [[-16.0, 10.0], [0.0, 14.0], [15.0, 9.0]]
const BEAM_H_M: float = 90.0
const UPLIGHT_WASH: float = 1.6  ## kit wash_strength was 0.5: a warm uplight on the first two floors at night (concept 03)
const WINDOW_LEVELS: Array = [0.65, 0.95, 1.3, 1.7]  ## round 3: 0.45 left whole upper fronts black; concept 03 is lit to the eaves  ## per-block window emission: some flats dark, some fully lit
const FLOWER_SHARE: int = 35  ## % of balcony runs with a flower box
const FLOWER_RANGE: Dictionary = {"high": 55.0, "medium": 45.0, "low": 30.0}
const FLOWER_CHUNK_M: float = 40.0
const RAIL_CARD_DROP_M: float = 0.36  ## box centre under the rail card's top edge
## Shop bay glass (lead 2026-12-08, gap 2): the kit's ground-floor shop cards sit 0.72 m back in the opening, so down
## the street the stone reveals hide them and the frontage reads as dark bays. A flush pane of the interior-mapped shop
## shader (taksim_shop.gdshader, instanced) in each first-row bay opening draws a deep lit room instead.
const BAY_GLASS_FWD_M: float = 0.64  ## from the card's plane forward to the glass line, just inside the facade face
const BAY_ROOM_M: float = 3.6  ## room depth behind the glass
const BAY_RANGE: Dictionary = {"high": 70.0, "medium": 60.0, "low": 40.0}
const BAY_CHUNK_M: float = 40.0
const BAY_NIGHT: Dictionary = {"day": 0.0, "sunset": 0.12}  ## sunset 0.4 (until 2026-12-14): the night uplight and sheets of orange shop light beside a low sun
const BAY_STREAK_RADIUS_M: float = 0.35  ## RoadLightFeed source per bay: a shop window (0.45 drew round white puddles)
const BAY_STREAK_COLOUR: Color = Color(1.0, 0.5, 0.18)  ## linear warm tungsten, a touch deeper than the room so the wet setts read amber, not white
const BAY_STREAK_BRIGHTNESS: float = 9.0  ## 14 clipped to white next to the car
## Infill fronts (round 3, concept 03 is one unbroken frontage): slots wider than INFILL_MIN_M and narrower than
## INFILL_MAX_M (wider ones are real side streets) between neighbouring first-row blocks get a slice of the kit's baked front.
const NS_KIT: GDScript = preload("res://world/istanbul_nisantasi/ns_kit.gd")
const INFILL_SHADER: Shader = preload("res://world/istanbul_taksim/taksim_infill.gdshader")
const INFILL_TEX: String = "res://assets/world/kits/photo_fronts/taksim_row_01"  ## two generated neo-classical elevations (build_taksim_rows.py)
const INFILL_U_PER_M: float = 0.0333  ## one house is half the picture and about 15 m wide (five bays)
const INFILL_MIN_M: float = 0.4
const INFILL_MAX_M: float = 9.5
const INFILL_OVERLAP_M: float = 0.3  ## the slice runs this far behind each neighbour's corner pilaster: no sliver of sky
const INFILL_BACK_M: float = 0.15  ## set back from the front line, behind the neighbours' pilasters
const INFILL_RANGE: Dictionary = {"high": 400.0, "medium": 320.0, "low": 260.0}
## Relief of the infill (round 2: at a slant by day the slice read as a flat print beside the kit's 3D pilasters). Rows of
## the picture shared by both houses: the string course over the shop awning, the awning foot, the cornice's underside.
const INFILL_SHOP_V: float = 0.735
const INFILL_GLASS_V: float = 0.81
const INFILL_CORNICE_V: float = 0.045
const INFILL_RECESS_M: float = 0.15  ## shop glass set back behind the wall plane (0.3 bared a 0.45 m pale jamb column at a slant, fix round)
const INFILL_AWNING_M: float = 0.9  ## awning reach from the wall
const INFILL_COURSE_M: float = 0.15
const INFILL_CORNICE_M: float = 0.35
## Night light pool on the pavement in front of each infill shop (fix round: the lit glass cast no light, so it read
## pasted on): an additive quad from the front line to the kerb, the beam shader's soft core and falloff. One draw a chunk.
const POOL_COLOUR: Color = Color(1.0, 0.6, 0.3)
const POOL_INTENSITY: float = 0.3
const POOL_SPILL_M: float = 1.6  ## the pool runs this far past each side of the slot
const POOL_RANGE: Dictionary = {"high": 120.0, "medium": 100.0, "low": 80.0}
const BLOOMS: Array = [Color(0.72, 0.06, 0.08), Color(0.85, 0.32, 0.5), Color(0.86, 0.84, 0.78), Color(0.9, 0.45, 0.1)]
const STONE_TONES: Array = [Vector3(1.04, 0.9, 0.7), Vector3(1.0, 1.0, 1.0), Vector3(0.8, 0.83, 0.88)]
## Shopfront fascias and window frames of the kit (ns_kit M_Frame, near black): round 2, the black fascia over every bay
## read as a row of holes by day. Lacquer per block, by the stone tone: bottle green, oxblood, black.
const KIT_FRAME: Color = Color(0.02, 0.02, 0.022)
const FRAME_TONES: Array = [Color(0.06, 0.14, 0.09), Color(0.2, 0.045, 0.04), Color(0.03, 0.026, 0.024)]
const FRAME_NIGHT_GLOW: float = 1.4  ## lacquer self light at night (fix round: unlit, the painted fascias read as black holes again)
const TOD: Dictionary = {  # tone, garland glow, flag fill, tower wash, tower lamps
	"day": [Vector3(1.0, 1.0, 1.0), 0.0, 0.0, 0.0, 0.0],
	"sunset": [Vector3(0.92, 0.88, 0.84), 0.6, 0.06, 0.1, 0.8],
	"night": [Vector3(0.85, 0.82, 0.8), 2.6, 0.16, 0.85, 2.4],
}
const VISTA_COLOURS: Dictionary = {
	"M_Stone_Travertine": Color(0.8, 0.74, 0.62), "M_Stone_Ashlar": Color(0.74, 0.69, 0.58), "M_Stone_Dark": Color(0.27, 0.29, 0.32),
	"M_Iron_Black": Color(0.1, 0.1, 0.11), "M_Lamp_Warm": Color(1.0, 0.78, 0.5), "M_Brass": Color(0.72, 0.56, 0.25),
}

var garlands: Array = []  ## [Transform3D] for tests
var flags: Array = []
var vistas: int = 0
var toned: int = 0  ## kit blocks given a stone tone (for tests and the capture log)
var balcony_flags: int = 0
var warmed_lights: int = 0
var beams: int = 0
var flower_boxes: int = 0
var _balcony_cache: Dictionary = {}  ## mesh RID -> [[x0, x1, rail top, front z]] in the block's frame
var _flower_boxes: Array = []  ## [Transform3D, length]
var shop_bays: int = 0  ## bay glass panes placed (tests, capture log)
var infills: int = 0  ## slots between first-row blocks closed by an infill front (tests, capture log)
var road_sources: int = 0  ## bay panes given to the Low road light feed (capture log)
var _bay_cache: Dictionary = {}  ## mesh RID -> [[x0, x1, y0, y1, card z]] in the block's frame
var _bays: Array = []  ## [Transform3D of the pane's lower-left corner, width, height]
var _glazed: Array = []  ## the _bays that got a pane (first row)
var _infill_shops: Array = []  ## world point of each infill slot's shop glass (Low road light feed)
var _fronts: Array = [[], []]  ## per side (0 left, 1 right): [s, |lateral|, front point Vector3, outward Vector3, width, height]
var _avoid_s: Array = []  ## track offsets to keep garlands away from (start line, traffic lights)
var _festoon_s: Array = []  ## the bulb festoons' track offsets
var _span_s: Array = []  ## track offsets of the landmarks that span the road (the arch)


func _ready() -> void:
	CityBuilder.after_built(self, _build)


func _build() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	PhotoFronts.SIGN_SPACING.thin(track)
	var preset: String = Settings.get_preset_id()
	var tod: String = String(track.get("time_of_day")) if track.get("time_of_day") != null else "night"
	var look: Array = TOD.get(tod, TOD["night"])
	_read_layout(track)
	_span_s = span_offsets()
	_avoid_s.append_array(_span_s)
	_place_garlands(track, float(GARLAND_STEP.get(preset, 25.0)))
	_place_flags(track)
	_place_balcony_flags(track)
	_tone_facades(float(BAY_NIGHT.get(tod, 1.0)))
	_place_flower_boxes(track, preset)
	_place_bay_glass(track, preset, float(BAY_NIGHT.get(tod, 1.0)))
	_place_infills(track, preset, float(BAY_NIGHT.get(tod, 1.0)))
	_emit("Garland", garlands, _card_mesh(GARLAND_W, GARLAND_H, Vector3(0.0, -GARLAND_H * 0.5, 0.0)),
			_card_mat(GARLAND_TEX, look[0], float(look[1]), 0.0, 0.0), float(GARLAND_RANGE.get(preset, 180.0)), track)
	_emit("Flag", flags, _card_mesh(FLAG_W, FLAG_H, Vector3(FLAG_W * 0.5, -FLAG_H * 0.5, 0.0)),
			_card_mat(FLAG_TEX, look[0], 0.0, float(look[2]), 0.12), float(FLAG_RANGE.get(preset, 120.0)), track)
	_build_vistas(track, float(look[3]), float(look[4]))
	if tod == "night":
		_warm_lights(track)
		_feed_road_lights(track)
		if preset == "high":
			_add_beams(track)
	print("[TAKSIM_DRESSING] garlands=%d flags=%d balcony_flags=%d vistas=%d toned=%d warmed=%d beams=%d flower_boxes=%d shop_bays=%d infills=%d road_sources=%d preset=%s" % [garlands.size(), flags.size(), balcony_flags, vistas, toned, warmed_lights, beams, flower_boxes, shop_bays, infills, road_sources, preset])


func _read_layout(track: Track) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	if not data is Dictionary:
		return
	for inst: Dictionary in data.get("instances", []):
		var asset: String = String(inst.get("asset", ""))
		var p: Array = inst.get("position", [0, 0, 0])
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		if inst.get("kind", "") == "building":
			var s: float = track.get_progress(pos, float(inst.get("s_offset_m", 0.0)))
			var lat: float = track.get_lateral_offset(pos, s)
			var yaw: float = float(inst.get("yaw", 0.0))
			var out := Vector3(sin(yaw), 0.0, cos(yaw))
			var to_road: Vector3 = track.get_point_at(s) - pos
			if out.dot(Vector3(to_road.x, 0.0, to_road.z)) < 0.0:
				out = -out
			_fronts[0 if lat < 0.0 else 1].append([s, absf(lat), pos, out, float(inst.get("width_m", 10.0)), float(inst.get("height_m", 24.0))])
		elif inst.get("festoon", false):
			_festoon_s.append(track.get_progress(pos, float(inst.get("s_offset_m", 0.0))))
		elif asset.contains("traffic") or asset.contains("signal") or asset.contains("start"):
			_avoid_s.append(track.get_progress(pos, float(inst.get("s_offset_m", 0.0))))
	var start: Variant = data.get("racing", {}).get("start_line", {}).get("offset_m", null)
	_avoid_s.append(float(start) if start != null else 0.0)


## The first-row front on one side nearest s (within reach_m along the track), or [] if none is close to the road.
func _front_near(side: int, s: float, reach_m: float) -> Array:
	var best: Array = []
	var bd: float = reach_m
	for f: Array in _fronts[side]:
		var d: float = absf(float(f[0]) - s)
		if d < bd and float(f[1]) >= FRONT_MIN_M and float(f[1]) <= FRONT_MAX_M:
			bd = d
			best = f
	return best


func _clear_of(s: float, gap: float) -> bool:
	for a: float in _avoid_s:
		if absf(a - s) < gap:
			return false
	return true


func _place_garlands(track: Track, step: float) -> void:
	# On the festoon avenue a garland hangs half way between two festoons; elsewhere every step metres. Low keeps every
	# second one (step 50).
	var fest: Array = _festoon_s.duplicate()
	fest.sort()
	var spots: Array = []
	for i: int in range(fest.size() - 1):
		if float(fest[i + 1]) - float(fest[i]) < 40.0:
			spots.append((float(fest[i]) + float(fest[i + 1])) * 0.5)
	var lo: float = float(fest[0]) - 13.0 if not fest.is_empty() else -1.0
	var hi: float = float(fest[-1]) + 13.0 if not fest.is_empty() else -1.0
	var s: float = step * 0.5
	while s < track.length:
		if s < lo or s > hi:
			spots.append(s)
		s += 25.0
	var keep_every: int = maxi(1, roundi(step / 25.0))
	var n: int = 0
	for sv: float in spots:
		n += 1
		if (n - 1) % keep_every != 0:
			continue
		var l: Array = _front_near(0, sv, 8.0)
		var r: Array = _front_near(1, sv, 8.0)
		if l.is_empty() or r.is_empty() or not _clear_of(sv, 6.0):
			continue
		var c: Vector3 = track.get_point_at(sv)
		var t: Vector3 = track.get_tangent_at(sv)
		t = Vector3(t.x, 0.0, t.z).normalized()
		var right: Vector3 = Vector3(-t.z, 0.0, t.x)  # Track's lateral sign: positive = right
		var wl: float = float(l[1]) - 0.1
		var wr: float = float(r[1]) - 0.1
		var origin: Vector3 = c + right * (wr - wl) * 0.5 + Vector3.UP * GARLAND_HOOK_M
		garlands.append(Transform3D(Basis(right * ((wl + wr) / GARLAND_W), Vector3.UP, t), origin))


func _place_flags(track: Track) -> void:
	var s: float = 20.0
	var side: int = 0
	while s < track.length:
		var f: Array = _front_near(side, s, 8.0)
		var near_span: bool = false
		for a: float in _span_s:
			near_span = near_span or absf(a - s) < 8.0
		if not near_span and not f.is_empty() and float(f[1]) >= track.width * 0.5 + FLAG_W + 0.7:  # the pole tip stays over the sidewalk
			var out: Vector3 = f[3]
			var base: Vector3 = f[2] + out * 0.05
			base.y = track.get_point_at(float(f[0])).y + FLAG_MOUNT_M
			flags.append(Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), base))
		side = 1 - side
		s += FLAG_STEP_M


## The flag card hangs from its top-left corner along +X: here X runs along the front, so the cloth lies flat 0.95 m
## off the wall with its top on the balcony rail.
func _place_balcony_flags(track: Track) -> void:
	for bf: Array in BALCONY_FLAGS:
		var f: Array = _front_near(int(bf[1]), float(bf[0]), 10.0)
		if f.is_empty():
			continue
		var out: Vector3 = f[3]
		var along: Vector3 = Vector3.UP.cross(out).normalized()
		var sv: float = float(f[0])
		var base: Vector3 = f[2] + out * BALCONY_OUT_M - along * FLAG_W * BALCONY_FLAG_SCALE * 0.5
		base.y = track.get_point_at(sv).y + BALCONY_RAIL_M
		flags.append(Transform3D(Basis(along, Vector3.UP, out).scaled(Vector3.ONE * BALCONY_FLAG_SCALE), base))
		balcony_flags += 1


## Stone tone per kit block: each first-row LOD0 / LOD1 / shadow instance of the BeyogluKit swaps its trim-stone
## surface (ns_facade photo_mode 1) for one of three tinted copies, picked by the block's position. Same shader, so no
## new pipeline; the instance was already its own draw. The far impostors keep the kit's own per-building colour.
func _tone_facades(night: float) -> void:
	var kit: Node = get_parent().get_node_or_null("BeyogluKit")
	if kit == null:
		return
	var copies: Dictionary = {}  # [material id, tone, window level] -> ShaderMaterial
	for c: Node in kit.get_children():
		if not c is MeshInstance3D:
			continue
		var mi: MeshInstance3D = c
		if mi.mesh == null:
			continue
		var o: Vector3 = mi.global_position
		var h: int = int(floor(o.x / 7.0)) * 73856093 ^ int(floor(o.z / 7.0)) * 19349663
		var tone: int = posmod(h, STONE_TONES.size())
		var win: int = posmod(h / 7, WINDOW_LEVELS.size())
		for i: int in mi.mesh.get_surface_count():
			var fr: StandardMaterial3D = mi.mesh.surface_get_material(i) as StandardMaterial3D
			if fr != null and fr.albedo_color.is_equal_approx(KIT_FRAME):
				var fk: String = "frame_%d_%d" % [fr.get_instance_id(), tone]
				if not copies.has(fk):
					var lacquer: StandardMaterial3D = fr.duplicate()
					lacquer.albedo_color = FRAME_TONES[tone]
					lacquer.metallic = 0.15  # painted wood: at 0.5 the near-black boards mirrored nothing and read as holes
					lacquer.emission_enabled = night > 0.0
					lacquer.emission = FRAME_TONES[tone]
					lacquer.emission_energy_multiplier = FRAME_NIGHT_GLOW * night
					copies[fk] = lacquer
				mi.set_surface_override_material(i, copies[fk])
				continue
			var m: ShaderMaterial = mi.mesh.surface_get_material(i) as ShaderMaterial
			if m == null:
				continue
			var pm: Variant = m.get_shader_parameter("photo_mode")
			var stone: bool = pm is int and (int(pm) == 1 or int(pm) == 2)
			var et: Variant = m.get_shader_parameter("emission_tex")
			var window: bool = et is Texture2D and (et as Texture2D).resource_path.contains("window_atlas")
			if not stone and not window:
				continue
			var key: String = "%d_%d_%d" % [m.get_instance_id(), tone, win]
			if not copies.has(key):
				var cp := ShaderMaterial.new()
				cp.shader = m.shader
				for u: Dictionary in m.shader.get_shader_uniform_list():
					var v: Variant = m.get_shader_parameter(u["name"])
					if v != null:
						cp.set_shader_parameter(u["name"], v)
				if stone:
					cp.set_shader_parameter("wash_strength", UPLIGHT_WASH)  # the kit's pier-foot mask: floors 1-2
					if int(pm) == 1:
						var mul: Variant = m.get_shader_parameter("albedo_mul")
						var base_mul: Vector3 = mul if mul is Vector3 else Vector3.ONE
						cp.set_shader_parameter("albedo_mul", base_mul * (STONE_TONES[tone] as Vector3))
				else:
					var ee: Variant = m.get_shader_parameter("emission_energy")
					cp.set_shader_parameter("emission_energy", (float(ee) if ee != null else 1.0) * float(WINDOW_LEVELS[win]))
				copies[key] = cp
			mi.set_surface_override_material(i, copies[key])
		toned += 1
		if String(mi.name).ends_with("LOD0"):
			_collect_balconies(mi)
			_collect_bays(mi)


## Balcony fronts of one kit block (LOD0 only, LOD1 and the shadow copy repeat it): the kit draws each balcony rail as
## one flat ironwork card (a quad about 1 m tall, all its vertices at one depth in front of the facade). Every such
## quad above the shop floor is one balcony: [x0, x1, rail top, front z] in the block's frame. Cached per mesh.
func _collect_balconies(mi: MeshInstance3D) -> void:
	var rid: RID = mi.mesh.get_rid()
	if not _balcony_cache.has(rid):
		var runs: Array = []
		for i: int in mi.mesh.get_surface_count():
			var sm: StandardMaterial3D = mi.mesh.surface_get_material(i) as StandardMaterial3D
			if sm == null or sm.albedo_color.get_luminance() < 0.9:
				continue
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			if v.size() % 4 != 0:
				continue
			for q: int in v.size() / 4:
				var lo := Vector3.INF
				var hi := -Vector3.INF
				for j: int in 4:
					lo = lo.min(v[q * 4 + j])
					hi = hi.max(v[q * 4 + j])
				var flat: bool = hi.z - lo.z < 0.01 and lo.z > 0.6
				if flat and lo.y > 4.0 and hi.y - lo.y > 0.6 and hi.y - lo.y < 1.4 and hi.x - lo.x > 0.6:
					runs.append([lo.x, hi.x, hi.y, hi.z])
		_balcony_cache[rid] = runs
	var xf: Transform3D = mi.global_transform
	for r: Array in _balcony_cache[rid]:
		var xc: float = (float(r[0]) + float(r[1])) * 0.5
		var w: Vector3 = xf * Vector3(xc, float(r[2]), float(r[3]))
		if posmod(int(floor(w.x * 3.0)) * 92821 ^ int(floor(w.y)) * 68917 ^ int(floor(w.z * 3.0)) * 31337, 100) >= FLOWER_SHARE:
			continue
		var length: float = clampf((float(r[1]) - float(r[0])) * 0.7, 0.6, 2.2)
		# the card's drawn top rail sits ~0.3 m under the quad's top edge: hang the box on it, outside the rail
		var box := Transform3D(Basis(), Vector3(xc, float(r[2]) - RAIL_CARD_DROP_M, float(r[3]) + 0.13))
		_flower_boxes.append([xf * box, length])


## Shop-card openings of one kit block (LOD0): every flat ground-floor rectangle of the boutique-card surface is one bay
## [x0, x1, y0, y1, z] in the block's frame (each is two triangles: deduplicated by its rounded corners). Cached per mesh.
func _collect_bays(mi: MeshInstance3D) -> void:
	var rid: RID = mi.mesh.get_rid()
	if not _bay_cache.has(rid):
		var found: Dictionary = {}
		for i: int in mi.mesh.get_surface_count():
			var m: ShaderMaterial = mi.mesh.surface_get_material(i) as ShaderMaterial
			var et: Variant = m.get_shader_parameter("emission_tex") if m != null else null
			if not (et is Texture2D and (et as Texture2D).resource_path.contains("boutique")):
				continue
			var arr: Array = mi.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			if idx.is_empty():
				idx = PackedInt32Array(range(v.size()))
			for t: int in idx.size() / 3:
				var a: Vector3 = v[idx[t * 3]]
				var lo: Vector3 = a.min(v[idx[t * 3 + 1]]).min(v[idx[t * 3 + 2]])
				var hi: Vector3 = a.max(v[idx[t * 3 + 1]]).max(v[idx[t * 3 + 2]])
				if hi.z - lo.z < 0.01 and lo.y < 0.8 and hi.y - lo.y > 1.6 and hi.x - lo.x > 0.8:
					found["%.2f_%.2f_%.2f_%.2f" % [lo.x, hi.x, lo.y, hi.y]] = [lo.x, hi.x, lo.y, hi.y, lo.z]
		_bay_cache[rid] = found.values()
	var xf: Transform3D = mi.global_transform
	for r: Array in _bay_cache[rid]:
		var corner := Vector3(float(r[0]), float(r[2]), float(r[4]) + BAY_GLASS_FWD_M)
		_bays.append([Transform3D(xf.basis.orthonormalized(), xf * corner), float(r[1]) - float(r[0]), float(r[3]) - float(r[2])])


## The bay glass of the first-row blocks: one MultiMesh of a unit quad per 40 m of track, sized and given a room kind
## (cafe or bookshop, hashed) per instance through INSTANCE_CUSTOM. Near range only; the kit's cards take over beyond.
func _place_bay_glass(track: Track, preset: String, night: float) -> void:
	var range_m: float = float(BAY_RANGE.get(preset, 60.0))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0.5, 0.5, 0.0)  # local 0..1, scaled to the bay in the shader
	var mat := ShaderMaterial.new()
	mat.shader = SHOP_SHADER
	mat.set_shader_parameter("instanced", true)
	mat.set_shader_parameter("depth_m", BAY_ROOM_M)
	mat.set_shader_parameter("night", night)
	mat.set_shader_parameter("light_col", Color(1.0, 0.72, 0.46))
	mat.set_shader_parameter("energy_night", 1.0)  # 1.7 (hero shops) blew the narrow bays out to a flat orange
	mat.set_shader_parameter("energy_day", 0.45)  # by day a shop room reads lit behind the glass (0.3: dark bays on a sunny avenue)
	var by_chunk: Dictionary = {}
	for b: Array in _bays:
		var xf: Transform3D = b[0]
		var s: float = track.get_progress(xf.origin)
		var lat: float = absf(track.get_lateral_offset(xf.origin, s))
		if lat < FRONT_MIN_M - 2.0 or lat > FRONT_MAX_M + 1.0:
			continue
		_glazed.append(b)
		var k: int = int(s / BAY_CHUNK_M)
		if not by_chunk.has(k):
			by_chunk[k] = []
		by_chunk[k].append(b)
	for k: int in by_chunk:
		var list: Array = by_chunk[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = list.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i: int in list.size():
			var xf: Transform3D = list[i][0]
			mm.set_instance_transform(i, xf)
			var h: int = posmod(int(floor(xf.origin.x * 2.0)) * 73856093 ^ int(floor(xf.origin.z * 2.0)) * 19349663, 100)
			mm.set_instance_custom_data(i, Color(float(list[i][1]), float(list[i][2]), 0.0 if h < 40 else 1.0, 0.0))
			lo = lo.min(xf.origin)
			hi = hi.max(xf.origin)
		mm.custom_aabb = AABB(lo - Vector3(3.0, 1.0, 3.0), hi - lo + Vector3(6.0, 4.0, 6.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BayGlass%d" % k
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.layers = TrafficCar.MIRROR_SKIP_BIT  # the kit's cards already reflect in the wet road
		mmi.visibility_range_end = range_m
		mmi.visibility_range_end_margin = 8.0
		add_child(mmi)
		shop_bays += list.size()


## Infill fronts: for each pair of neighbouring first-row blocks on a side, the slot between their nearest front corners
## gets one quad (a MultiMesh instance, one draw per CHUNK_M) with a slice of the kit's baked front elevation.
func _place_infills(track: Track, preset: String, night: float) -> void:
	var xfs: Array = []
	var custom: Array = []
	var pools: Array = []  ## per slot: pavement pool transform (unit quad scaled to the slot, Y toward the front)
	var half: float = track.width * 0.5
	for side: int in 2:
		var row: Array = (_fronts[side] as Array).filter(func(f: Array) -> bool: return float(f[1]) >= FRONT_MIN_M and float(f[1]) <= FRONT_MAX_M)
		row.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for i: int in range(row.size() - 1):
			var a: Array = row[i]
			var b: Array = row[i + 1]
			var best: Array = []
			var bd: float = INF
			for ka: float in [-0.5, 0.5]:
				for kb: float in [-0.5, 0.5]:
					var ca: Vector3 = (a[2] as Vector3) + Vector3.UP.cross(a[3] as Vector3).normalized() * float(a[4]) * ka
					var cb: Vector3 = (b[2] as Vector3) + Vector3.UP.cross(b[3] as Vector3).normalized() * float(b[4]) * kb
					var dd: float = Vector2(ca.x - cb.x, ca.z - cb.z).length()
					if dd < bd:
						bd = dd
						best = [ca, cb]
			if bd < INFILL_MIN_M or bd > INFILL_MAX_M:
				continue
			var out: Vector3 = ((a[3] as Vector3) + (b[3] as Vector3)).normalized()
			var along: Vector3 = Vector3.UP.cross(out).normalized()
			var p0: Vector3 = best[0]
			var p1: Vector3 = best[1]
			if (p1 - p0).dot(along) < 0.0:
				var tmp: Vector3 = p0
				p0 = p1
				p1 = tmp
			var x: Vector3 = Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
			var w: float = x.length() + 2.0 * INFILL_OVERLAP_M
			x = x.normalized()
			var z: Vector3 = x.cross(Vector3.UP).normalized()  # = outward, toward the road
			var origin: Vector3 = p0 - x * INFILL_OVERLAP_M - z * INFILL_BACK_M
			origin.y = minf(p0.y, p1.y) - 0.2
			xfs.append(Transform3D(Basis(x, Vector3.UP, z), origin))
			var h: int = posmod(int(floor(origin.x)) * 73856093 ^ int(floor(origin.z)) * 19349663, 999)
			# a slice inside one house of the picture: house by hash, centre shifted up to 0.12 but never across its edge
			var room: float = maxf(0.25 - w * INFILL_U_PER_M * 0.5, 0.0)
			var u: float = float(h % 2) * 0.5 + 0.25 + clampf((float(h % 7) / 6.0 - 0.5) * 0.24, -room, room)
			custom.append(Color(w, minf(float(a[5]), float(b[5])) - 0.4, u, float(h % 3)))
			_infill_shops.append(origin + x * (w * 0.5) + z * INFILL_BACK_M + Vector3.UP * 2.2)
			var ps: float = track.get_progress(origin)
			var depth: float = clampf(minf(float(a[1]), float(b[1])) - half - 0.3, 0.8, 4.0)  # front line to the kerb
			var pw: float = w + 2.0 * POOL_SPILL_M
			var foot: Vector3 = origin - x * POOL_SPILL_M + z * (INFILL_BACK_M + depth)
			foot.y = track.get_point_at(ps).y + 0.24  # CityBuilder pavement lift 0.2 m, plus a hair against z-fighting
			pools.append(Transform3D(Basis(x * pw, -z * depth, Vector3.UP), foot))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0.5, 0.5, 0.0)  # local 0..1, scaled to the slot in the shader
	var relief: ArrayMesh = _infill_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = INFILL_SHADER
	mat.set_shader_parameter("albedo_tex", load(INFILL_TEX + ".jpg"))
	mat.set_shader_parameter("emission_tex", load(INFILL_TEX + "_night.jpg"))
	mat.set_shader_parameter("u_per_m", INFILL_U_PER_M)
	mat.set_shader_parameter("emission_energy", 1.2)  # the shader's soft knee and the stone-only wash hold the glass below clipping
	mat.set_shader_parameter("night", night)
	mat.set_shader_parameter("wash_strength", UPLIGHT_WASH)  # the kit's warm uplight on the first floors, as the neighbours
	if night > 0.0 and night < 1.0 and preset != "low":  # sunset: the same paler stone as the kit's blocks
		for i: int in STONE_TONES.size():
			mat.set_shader_parameter(["tone_a", "tone_b", "tone_c"][i], (STONE_TONES[i] as Vector3) * NS_KIT.SUNSET_STONE)
	var pool_mat: ShaderMaterial = null
	if night > 0.0:
		pool_mat = ShaderMaterial.new()
		pool_mat.shader = BEAM_SHADER
		pool_mat.set_shader_parameter("colour", Vector3(POOL_COLOUR.r, POOL_COLOUR.g, POOL_COLOUR.b))
		pool_mat.set_shader_parameter("intensity", POOL_INTENSITY * night)
	var by_chunk: Dictionary = {}
	for i: int in xfs.size():
		var k: int = int(track.get_progress((xfs[i] as Transform3D).origin) / CHUNK_M)
		if not by_chunk.has(k):
			by_chunk[k] = []
		by_chunk[k].append(i)
	for k: int in by_chunk:
		var list: Array = by_chunk[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = relief
		mm.instance_count = list.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for j: int in list.size():
			var xf: Transform3D = xfs[list[j]]
			mm.set_instance_transform(j, xf)
			mm.set_instance_custom_data(j, custom[list[j]])
			lo = lo.min(xf.origin)
			hi = hi.max(xf.origin)
		mm.custom_aabb = AABB(lo - Vector3(10.0, 1.0, 10.0), hi - lo + Vector3(20.0, 32.0, 20.0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Infill%d" % k
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = float(INFILL_RANGE.get(preset, 300.0))
		mmi.visibility_range_end_margin = 20.0
		add_child(mmi)
		if pool_mat != null:
			var pm := MultiMesh.new()
			pm.transform_format = MultiMesh.TRANSFORM_3D
			pm.mesh = quad
			pm.instance_count = list.size()
			for j: int in list.size():
				pm.set_instance_transform(j, pools[list[j]])
			pm.custom_aabb = mm.custom_aabb
			var pmi := MultiMeshInstance3D.new()
			pmi.name = "InfillPool%d" % k
			pmi.multimesh = pm
			pmi.material_override = pool_mat
			pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pmi.visibility_range_end = float(POOL_RANGE.get(preset, 100.0))
			pmi.visibility_range_end_margin = 10.0
			add_child(pmi)
	infills = xfs.size()


## The infill's relief mesh, one per track (36 triangles, same single draw per chunk): upper wall, shop recess with its
## soffit and side jambs, sloped awning (top and underside) with a valance and side cheeks, string course and cornice with end caps. A corner is
## [x anchor (slot fraction), x metres, y anchor, y metres, z metres, picture v]; the shader places it (UV2 = anchors).
## Projecting parts stop short of the slot ends, which run behind the neighbours' corner pilasters.
func _infill_mesh() -> ArrayMesh:
	var ys: float = 1.0 - INFILL_SHOP_V
	var yg: float = 1.0 - INFILL_GLASS_V
	var yc: float = 1.0 - INFILL_CORNICE_V
	var e: float = INFILL_OVERLAP_M + 0.05
	var r: float = -INFILL_RECESS_M
	var a: float = INFILL_AWNING_M
	var k: float = INFILL_CORNICE_M
	var c: float = INFILL_COURSE_M
	var sv: float = INFILL_SHOP_V
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_relief(st, [[0, 0, ys, 0, 0, sv], [1, 0, ys, 0, 0, sv], [1, 0, 1, 0, 0, 0], [0, 0, 1, 0, 0, 0]], 1.0)  # upper wall
	_relief(st, [[0, 0, 0, 0, r, 1], [1, 0, 0, 0, r, 1], [1, 0, ys, 0, r, sv], [0, 0, ys, 0, r, sv]], 0.8)  # shop recess
	_relief(st, [[0, 0, ys, 0, r, sv], [1, 0, ys, 0, r, sv], [1, 0, ys, 0, 0, sv], [0, 0, ys, 0, 0, sv]], 0.45)  # recess soffit
	# recess jambs just inside the neighbours' corners: without them the set-back glass bared the next block's plain side
	# wall as a flat pale (day) or black (night) column beside the shop (fix round); they run out to the front line
	var j: float = INFILL_OVERLAP_M + 0.02
	var f: float = INFILL_BACK_M
	_relief(st, [[0, j, 0, 0, f, 1], [0, j, 0, 0, r, 1], [0, j, ys, 0, r, sv], [0, j, ys, 0, f, sv]], 0.4, 1.0)  # left jamb
	_relief(st, [[1, -j, 0, 0, r, 1], [1, -j, 0, 0, f, 1], [1, -j, ys, 0, f, sv], [1, -j, ys, 0, r, sv]], 0.4, 1.0)  # right jamb
	var gv: float = INFILL_GLASS_V
	var ea: float = e + 0.1  # the awning stops a hand short of the pilasters and is closed by side cheeks, not cut off
	_relief(st, [[0, ea, yg, 0, a, gv], [1, -ea, yg, 0, a, gv], [1, -ea, ys, 0, 0, sv], [0, ea, ys, 0, 0, sv]], 1.0)  # awning
	_relief(st, [[0, ea, ys, 0, 0, sv], [1, -ea, ys, 0, 0, sv], [1, -ea, yg, 0, a, gv], [0, ea, yg, 0, a, gv]], 0.5)  # its underside
	_relief(st, [[0, ea, yg, -0.28, a, gv], [1, -ea, yg, -0.28, a, gv], [1, -ea, yg, 0, a, gv - 0.012], [0, ea, yg, 0, a, gv - 0.012]], 0.9)  # valance
	# side cheeks: triangles (fourth corner repeats the third) from the wall foot to the awning tip and valance hem
	_relief(st, [[0, ea, ys, 0, 0, sv], [0, ea, yg, -0.28, a, gv], [0, ea, yg, 0, a, gv - 0.012], [0, ea, yg, 0, a, gv - 0.012]], 0.8, 2.0)
	_relief(st, [[1, -ea, ys, 0, 0, sv], [1, -ea, yg, 0, a, gv - 0.012], [1, -ea, yg, -0.28, a, gv], [1, -ea, yg, -0.28, a, gv]], 0.8, 2.0)
	# string course over the awning (0.3 m tall) and the cornice (to the top): [foot anchor, top anchor, top metres, depth, foot v, top v]
	for band: Array in [[ys, ys, 0.3, c, sv, sv - 0.015], [yc, 1.0, 0.0, k, INFILL_CORNICE_V, 0.0]]:
		var y0: float = band[0]
		var ya: float = band[1]
		var ym: float = band[2]
		var dz: float = band[3]
		var v0: float = band[4]
		var v1: float = band[5]
		_relief(st, [[0, e, y0, 0, dz, v0], [1, -e, y0, 0, dz, v0], [1, -e, ya, ym, dz, v1], [0, e, ya, ym, dz, v1]], 1.0)  # front
		_relief(st, [[0, e, y0, 0, 0, v0], [1, -e, y0, 0, 0, v0], [1, -e, y0, 0, dz, v0], [0, e, y0, 0, dz, v0]], 0.5)  # underside
		_relief(st, [[0, e, y0, 0, 0, v0], [0, e, y0, 0, dz, v0], [0, e, ya, ym, dz, v1], [0, e, ya, ym, 0, v1]], 0.75)  # left end
		_relief(st, [[1, -e, y0, 0, dz, v0], [1, -e, y0, 0, 0, v0], [1, -e, ya, ym, 0, v1], [1, -e, ya, ym, dz, v1]], 0.75)  # right end
	return st.commit()


## One quad of the infill relief, corners counter-clockwise seen from its front. The normal is taken on a 6 x 20 m slot
## (only the awning's slope depends on the size). side 1 / 2: a recess jamb / awning cheek, its picture u runs with depth.
func _relief(st: SurfaceTool, q: Array, ao: float, side: float = 0.0) -> void:
	var p: Array[Vector3] = []
	for v: Array in q:
		p.append(Vector3(float(v[0]) * 6.0 + float(v[1]), float(v[2]) * 20.0 + float(v[3]), float(v[4])))
	st.set_normal((p[1] - p[0]).cross(p[3] - p[0]).normalized())
	st.set_color(Color(ao, ao, ao))
	for i: int in [0, 2, 1, 0, 3, 2]:  # Godot front faces wind clockwise
		var v: Array = q[i]
		st.set_uv(Vector2(side, float(v[5])))
		st.set_uv2(Vector2(float(v[0]), float(v[2])))
		st.add_vertex(Vector3(float(v[1]), float(v[3]), float(v[4])))


## Flower boxes on about a third of the balconies: a painted box hung on the rail, a green mound in it and a flower
## head on top, one MultiMesh each per 40 m of track, near range only.
func _place_flower_boxes(track: Track, preset: String) -> void:
	var range_m: float = float(FLOWER_RANGE.get(preset, 50.0))
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(1.0, 0.22, 0.24)
	var mound := SphereMesh.new()
	mound.radius = 0.5
	mound.height = 1.0
	mound.radial_segments = 6
	mound.rings = 3
	var box_mat := StandardMaterial3D.new()
	box_mat.albedo_color = Color(0.05, 0.11, 0.07)  # painted iron-green: terracotta read as red blocks under the warm night light
	box_mat.roughness = 0.85
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.roughness = 0.9
	var by_chunk: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5101
	for fb: Array in _flower_boxes:
		var xf: Transform3D = fb[0]
		var k: int = int(track.get_progress(xf.origin) / FLOWER_CHUNK_M)
		if not by_chunk.has(k):
			by_chunk[k] = []
		by_chunk[k].append(fb)
	for k: int in by_chunk:
		var list: Array = by_chunk[k]
		var parts: Array = [[box_mesh, box_mat, "Box"], [mound, leaf_mat, "Leaf"], [mound, leaf_mat, "Bloom"]]
		for part: Array in parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = part[2] != "Box"
			mm.mesh = part[0]
			mm.instance_count = list.size()
			var lo := Vector3.INF
			var hi := -Vector3.INF
			for i: int in list.size():
				var xf: Transform3D = list[i][0]
				var length: float = list[i][1]
				var local: Transform3D
				match part[2]:
					"Box":
						local = Transform3D(Basis().scaled(Vector3(length, 1.0, 1.0)), Vector3.ZERO)
					"Leaf":
						local = Transform3D(Basis().scaled(Vector3(length * 1.0, 0.18, 0.3)), Vector3(0.0, 0.11, 0.0))
						mm.set_instance_color(i, Color(0.09, 0.2, 0.06).lerp(Color(0.16, 0.3, 0.08), rng.randf()))
					_:
						local = Transform3D(Basis().scaled(Vector3(length * 0.85, 0.12, 0.24)), Vector3(0.0, 0.17, 0.02))
						mm.set_instance_color(i, BLOOMS[rng.randi_range(0, BLOOMS.size() - 1)])
				mm.set_instance_transform(i, xf * local)
				lo = lo.min(xf.origin)
				hi = hi.max(xf.origin)
			mm.custom_aabb = AABB(lo - Vector3(2.0, 1.0, 2.0), hi - lo + Vector3(4.0, 2.0, 4.0))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Flower%s%d" % [part[2], k]
			mmi.multimesh = mm
			mmi.material_override = part[1]
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = range_m
			mmi.visibility_range_end_margin = 8.0
			add_child(mmi)
	flower_boxes = _flower_boxes.size()


func _card_mesh(w: float, h: float, offset: Vector3) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	q.center_offset = offset
	return q


func _card_mat(tex: Texture2D, tone: Vector3, glow: float, fill: float, wave: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CARD_SHADER
	m.set_shader_parameter("tex", tex)
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("fill", fill)
	m.set_shader_parameter("wave", wave)
	return m


func _emit(prefix: String, xfs: Array, mesh: Mesh, mat: Material, range_m: float, track: Track) -> void:
	var by_chunk: Dictionary = {}
	for xf: Transform3D in xfs:
		var k: int = int(track.get_progress(xf.origin) / CHUNK_M)
		if not by_chunk.has(k):
			by_chunk[k] = []
		by_chunk[k].append(xf)
	for k: int in by_chunk:
		var list: Array = by_chunk[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i: int in list.size():
			mm.set_instance_transform(i, list[i])
			lo = lo.min(list[i].origin)
			hi = hi.max(list[i].origin)
		mm.custom_aabb = AABB(lo - Vector3(14.0, 6.0, 14.0), hi - lo + Vector3(28.0, 10.0, 28.0))
		var mi := MultiMeshInstance3D.new()
		mi.name = "%s%d" % [prefix, k]
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = range_m
		mi.visibility_range_end_margin = 15.0
		add_child(mi)


## The vista landmarks: their own mesh instances with a floodlight shader per surface, drawn at every distance.
## Track offsets of the vista sites that stand on the track (static: the crowd keeps clear of them too).
static func span_offsets() -> Array:
	var out: Array = []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SITES))
	if data is Array:
		for site: Dictionary in data:
			if site.has("s"):
				out.append(float(site["s"]))
	return out


func _build_vistas(track: Track, wash: float, lamp: float) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SITES))
	if not data is Array:
		return
	for site: Dictionary in data:
		var scene: PackedScene = load(String(site["file"])) as PackedScene
		if scene == null:
			continue
		var root: Node = scene.instantiate()
		var src: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0] if not root.find_children("*", "MeshInstance3D", true, false).is_empty() else null
		if src == null:
			root.free()
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Vista_" + String(site["name"])
		mi.mesh = src.mesh
		if site.has("s"):
			# spans the road: local X across it, origin on the centre line
			var sv: float = float(site["s"])
			var t: Vector3 = track.get_tangent_at(sv)
			t = Vector3(t.x, 0.0, t.z).normalized()
			var right := Vector3(-t.z, 0.0, t.x)
			# the arch was built for the 10.5 m road (opening half 5.6, piers to 8.7): stretch it across the road so the
			# opening clears the kerb by ARCH_KERB_M and the piers stay on the pavement (12.6 m road: piers end at 10.0)
			# measured from the real kerbs: track.width is the drivable 10.5 m, and the piers stood a metre inside the kerb
			var span: Vector2 = track.get_kerb_span(sv)
			var across: float = (maxf(-span.x, span.y) + ARCH_KERB_M) / ARCH_OPENING_HALF_M
			mi.transform = Transform3D(Basis(right * across, Vector3.UP, -t), track.get_point_at(sv))
		else:
			var p: Array = site["position"]
			mi.transform = Transform3D(Basis(Vector3.UP, float(site["yaw"])).scaled(Vector3.ONE * float(site.get("scale", 1.0))),
					Vector3(float(p[0]), float(p[1]), float(p[2])))
		var height: float = src.mesh.get_aabb().end.y
		for i: int in mi.mesh.get_surface_count():
			var mat_name: String = mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) != null else ""
			var m := ShaderMaterial.new()
			m.shader = VISTA_SHADER
			var col: Color = VISTA_COLOURS.get(mat_name, Color(0.78, 0.72, 0.6))
			m.set_shader_parameter("colour", col)
			m.set_shader_parameter("height_m", height)
			var glow: float = float(site.get("glow", 1.0))  # far sites burn brighter to read through the fog
			if mat_name == "M_Lamp_Warm":
				m.set_shader_parameter("lamp", lamp * glow)
			else:
				m.set_shader_parameter("wash", wash * glow)
			mi.set_surface_override_material(i, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		root.free()
		vistas += 1


## Low wet night: RaceScene's RoadLightFeed (set up before this deferred build) streaks the lamps on the setts but knows
## no Taksim shop; every bay pane becomes a warm source, so the lit shops mirror on the wet avenue (concept 03). No draw.
func _feed_road_lights(track: Track) -> void:
	var feed: Node = track.get_parent().get_node_or_null("RoadLightFeed") if track.get_parent() != null else null
	if feed == null or not feed.has_method("add_source"):
		return
	# the layout's cyan sign fills (now warm letters, istanbul_taksim.tscn material_looks) drew teal specks on the setts
	var warm: Color = WARM_NEON.srgb_to_linear()
	var cols: Array = feed.get("_col")
	for i: int in cols.size():
		var c: Vector4 = cols[i]
		if c.z > 0.7 and c.x < 0.4:
			cols[i] = Vector4(warm.r, warm.g, warm.b, c.w)
	for b: Array in _glazed:
		var xf: Transform3D = b[0]
		feed.call("add_source", xf * Vector3(float(b[1]) * 0.5, float(b[2]) * 0.55, 0.0), BAY_STREAK_RADIUS_M, BAY_STREAK_COLOUR, BAY_STREAK_BRIGHTNESS, 1.0)
		road_sources += 1
	for p: Vector3 in _infill_shops:  # the infill shops mirror on the setts like the kit bays
		feed.call("add_source", p, BAY_STREAK_RADIUS_M, BAY_STREAK_COLOUR, BAY_STREAK_BRIGHTNESS, 1.0)
		road_sources += 1


func _warm_lights(track: Track) -> void:
	for n: Node in track.find_children("*", "Light3D", true, false):
		var l: Light3D = n
		if l.light_color.b > 0.7 and l.light_color.r < 0.4:
			l.light_color = WARM_NEON
			warmed_lights += 1


## Light shafts: per beam two crossed quads, wide at the top, rising from behind the arch's attic. Additive, unshaded,
## no depth write, fading up the shaft and to its edges (taksim_beam.gdshader). One mesh, one draw.
func _add_beams(track: Track) -> void:
	var spans: Array = span_offsets()
	if spans.is_empty():
		return
	var sv: float = float(spans[0]) + 5.0
	var t: Vector3 = track.get_tangent_at(sv)
	t = Vector3(t.x, 0.0, t.z).normalized()
	var right := Vector3(-t.z, 0.0, t.x)
	var base: Vector3 = track.get_point_at(sv) + Vector3.UP * 16.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in BEAMS:
		var up: Vector3 = (Vector3.UP.rotated(t, deg_to_rad(float(b[0]))).rotated(right, -deg_to_rad(float(b[1])))).normalized()
		var top: Vector3 = base + right * (float(b[0]) * 0.15) + up * BEAM_H_M
		var b0: Vector3 = base + right * (float(b[0]) * 0.15)
		for side: Vector3 in [right, t]:
			var s0: Vector3 = side * 0.6
			var s1: Vector3 = side * 5.0
			var quad: Array = [[b0 - s0, Vector2(0, 0)], [b0 + s0, Vector2(1, 0)], [top + s1, Vector2(1, 1)], [top - s1, Vector2(0, 1)]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(quad[k][1])
				st.add_vertex(quad[k][0])
		beams += 1
	var mi := MeshInstance3D.new()
	mi.name = "Beams"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = BEAM_SHADER
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
