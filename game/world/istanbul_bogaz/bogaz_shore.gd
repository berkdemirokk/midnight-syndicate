class_name BogazShore
extends Node3D
## The Asian shore of the Bogaz track as real layered geometry instead of one picture: a terraced hillside (three ridges
## stepping back, haze-tinted by distance), a waterfront row of pastel wooden yali on stone plinths at the water line,
## a few thousand tile-roofed houses terraced up the slopes in clumps (villages between wooded gaps), cypress and pine
## masses, and mosques with domes and minarets on the crests. Everything is a MultiMesh or one mesh: about 8 draw calls in view (12 nodes:
## the five heavy layers are cut in two at SPLIT_Z so the half behind the camera is culled).
## The FarScenery photo band stays behind it as the far skyline. Seeded, so the view is always the same. Scenery only.
## Time of day is read from the RaceScene above (config.time_of_day); without one it is day.

const SHADER: Shader = preload("res://world/istanbul_bogaz/bogaz_shore.gdshader")
const X0: float = 652.0  ## water line of the far shore (FarScenery.SHORE_X is 640)
const X1: float = 1188.0  ## back edge, in front of the FarScenery photo band at 1200
const Z_HALF: float = 1000.0
const TOP_M: float = 238.0  ## above the photo band's 225 m, so no flat picture shows over the crest
const SEED: int = 20261130
## The heavy layers are cut in two at this z, each half with its own box, so the camera culls the half behind it: at the
## Bogaz start (grid z -245..-285, driving +z) the back half is out of view (Low launch 243k over the 230k budget, fx/bogaz-low).
const SPLIT_Z: float = -200.0
const SPLIT_PAD_M: float = 60.0  ## a house, roof or crown reaches at most ~25 m from its origin
## Albedo scale per hour: the day sun and sky lift an albedo about 2.7 times (terrain and roofs at their painted value blew out to white
## in the round 2 capture), dusk and night light it far less, so those keep the full value.
const ALBEDO_BY_TOD: Dictionary = {"day": 0.5, "sunset": 0.8, "night": 1.0}
const TREE_K_BY_TOD: Dictionary = {"day": 1.0, "sunset": 0.9, "night": 1.0}  ## sunset: at 1 the low sun lit the crowns into pale parasols above a darker hill; 0.5 with a third of the haze left black half-dome blobs on it (final production 2026-12-14)
const TREE_HAZE_SHARE: float = 0.55  ## trees take this share of the terrain's haze: at the full share the cypresses were pale spikes on a darker hill and the crowns vanished into it
const DAY_RELIEF_KEY: Vector3 = Vector3(-0.55, 0.7, 0.45)  ## day terrain: a baked light from the road side models the ridges and gullies the backlit slope lost
const DAY_RELIEF: Vector2 = Vector2(0.5, 1.3)  ## day terrain shade from the slope facing away from DAY_RELIEF_KEY to the slope facing it
const DAY_SHADE_GAIN: float = 1.7  ## day: the sun stands behind this shore (TimeOfDay azimuth 30), so the slopes and walls the road sees are in shade and fell to charcoal under a bright sky; ALBEDO_BY_TOD stays as tested
const DAY_SLOPE_TINT: Color = Color(0.95, 1.0, 1.04)  ## day terrain: the warm sun (1.0, 0.9, 0.76) turned the blue haze of the upper slopes to a bare grey; 1.1 blue then read cyan
const DAY_HAZE_K: float = 0.85  ## day terrain haze share: at the full share the upper slope was one smooth airbrushed band, the woods gone (0.7 before the canopy texture carried the woods)
const NIGHT_GLOW: Dictionary = {"day": 0.0, "sunset": 0.2, "night": 1.0}
const SUNSET_HAZE_FLOOR: float = 0.22  ## sunset: extra haze share at the water line, none at the back ridge: the shaded foot of the hill read 14, 32, 55 (near black)
const SUNSET_TREE_HAZE: float = 0.8  ## sunset: share of the haze colour the trees fade toward (0.3 left them black on the hill)
const SUNSET_CANOPY_GAIN: float = 2.0  ## sunset terrain colour lift under the crown and grove textures (about 0.43 together)
## Day canopy (score 2026-12-11: the hill read as a flat green fill): a runtime cellular-noise texture of tree crowns on the
## terrain, projected along the shore (z) and up the slope; the vertex colour still sets the patch hue and the haze.
const CANOPY_TILE_M: float = 110.0  ## one texture repeat: crowns 5-7 m, a few pixels each from the road at 700 m (10 m crowns read as a lumpy blanket)
const CANOPY_GAIN: float = 1.45  ## day terrain colour lift against the darker crown and grove textures (about 0.5 and 0.85 linear on average); the slope may read darker, as a wood (1.3 before the grove layer)
const GROVE_TILE_M: float = 420.0  ## second, larger canopy scale (UV2): darker groves and lighter clearings 60-150 m across, so the crown tile does not read as one even carpet
const GARDEN_TREE_SHARE: float = 0.85  ## chance of a garden crown in front of each hillside house: its ground floor sits in trees, not a box on grass
## Day haze was 0.5, 0.62, 0.78: it is an albedo the sun lights again (about x2.3 here), so the hill read as one pale
## blue-grey slope (round 2, 2026-12-11); 0.4, 0.52, 0.7 then turned cyan under the cool fill: a muted grey-blue now.
const HAZE_BY_TOD: Dictionary = {  ## aerial perspective colour (linear): the far ridges turn toward this
	"day": Color(0.44, 0.52, 0.6), "sunset": Color(0.6, 0.62, 0.7), "night": Color(0.025, 0.035, 0.07)}  # sunset was 0.55, 0.38, 0.34: a flat yellow-pink slab under the low sun; a pale blue-grey now, the cool fill does the rest
const MOSQUES: Array = [[-720.0, 0.13], [-430.0, 0.26], [-140.0, 0.18], [150.0, 0.31], [520.0, 0.15], [820.0, 0.24]]  ## z, depth fraction
## Wall plaster, linear colours, weighted by repetition: whitewash and cream dominate, ochre, grey and sage are accents, rose is rare.
const PLASTER: Array = [
	Color(0.5, 0.47, 0.4), Color(0.5, 0.47, 0.4), Color(0.45, 0.4, 0.3), Color(0.45, 0.4, 0.3), Color(0.42, 0.34, 0.22),
	Color(0.35, 0.35, 0.33), Color(0.3, 0.34, 0.27), Color(0.3, 0.34, 0.38), Color(0.4, 0.28, 0.22), Color(0.55, 0.53, 0.48)]
const YALI: Array = [Color(0.5, 0.38, 0.2), Color(0.42, 0.2, 0.17), Color(0.34, 0.38, 0.4), Color(0.5, 0.48, 0.4), Color(0.55, 0.52, 0.44)]
## Roof tiles: weathered terracotta (most), brown-red, slate grey; flat grey concrete roofs cap the taller blocks.
const TILES: Array = [Color(0.3, 0.13, 0.09), Color(0.26, 0.12, 0.08), Color(0.34, 0.17, 0.1), Color(0.2, 0.2, 0.21), Color(0.24, 0.1, 0.07)]
const FLAT_ROOF: Color = Color(0.26, 0.26, 0.25)
## Ground cover: dark pine, scrub, olive, dry grass, bare earth
const GREENS: Array = [Color(0.035, 0.085, 0.03), Color(0.07, 0.13, 0.04), Color(0.12, 0.16, 0.05), Color(0.2, 0.19, 0.08), Color(0.16, 0.11, 0.06)]

var placed: Array[Dictionary] = []  ## per house {at, body_y, body_top, roof_y}, for tests (a headless MultiMesh does not hand its transforms back)
var stats: Dictionary = {}  ## counts for tests and the report
var _noise := FastNoiseLite.new()
var _clump := FastNoiseLite.new()
var _tod: String = "day"
var _low: bool = false
@export var preset_override: String = ""  ## tests: "low" or "high" instead of the Settings preset
const MIRROR_SKIP_BIT: int = 1 << 4  ## props layer: PlanarReflection.excluded_layers (as BogazWaterfront)
var _haze: Color = HAZE_BY_TOD["day"]
var _albedo_k: float = 0.5
var _tree_k: float = 1.0
var _tree_haze: Color = Color.BLACK
var _fog_off: bool = true  ## by day and at sunset the scene fog bleached the shore into the sky (sunset: the hill took the sky colour and the houses seemed to float): it carries its own haze then; at night the dark fog helps


func _ready() -> void:
	_tod = _find_tod()
	_haze = HAZE_BY_TOD.get(_tod, HAZE_BY_TOD["day"])
	_albedo_k = float(ALBEDO_BY_TOD.get(_tod, 0.5))
	_fog_off = _tod != "night"
	_tree_k = float(TREE_K_BY_TOD.get(_tod, 1.0))
	_tree_haze = _haze * (SUNSET_TREE_HAZE if _tod == "sunset" else 0.6)
	_low = (preset_override if preset_override != "" else Settings.get_preset_id()) == "low"
	_noise.seed = SEED
	_noise.frequency = 0.01
	_clump.seed = SEED + 1
	_clump.frequency = 0.006
	_build_terrain()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var spots: Array[Transform3D] = _mosque_spots()
	_build_houses(rng, spots)
	_build_trees(rng, spots)
	_build_mosques(spots)
	# 650 m and more from the road: far past the wet-road mirror's 60 m clip, yet the mirror camera drew all of it
	# (93k primitives on High, draw_breakdown 2026-12-02). The props layer is the one the mirror leaves out.
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = ((n as GeometryInstance3D).layers & ~1) | MIRROR_SKIP_BIT


func _find_tod() -> String:
	var n: Node = get_parent()
	while n != null:
		var cfg: Variant = n.get("config")
		if cfg != null and cfg is Object and (cfg as Object).get("time_of_day") != null:
			return String((cfg as Object).get("time_of_day"))
		n = n.get_parent()
	return "day"


## Share of the aerial-perspective colour at depth fraction u (0 at the water line, 1 at the back ridge): the near houses
## keep their own colour, each ridge behind turns bluer and paler.
func _haze_k(u: float) -> float:
	return 0.08 + 0.64 * pow(u, 1.1) + (SUNSET_HAZE_FLOOR * (1.0 - u) if _tod == "sunset" else 0.0)


func _night() -> float:
	return float(NIGHT_GLOW.get(_tod, 0.0))


## Ground height above the sea at world (x, z): three ridges stepping back, gullies between them.
func height_at(x: float, z: float) -> float:
	var u: float = clampf((x - X0) / (X1 - X0), 0.0, 1.0)
	var prof: float = 40.0 * pow(u, 0.55) + (TOP_M - 40.0) * pow(u, 1.8)
	var ridges: float = 0.0
	for k: int in 3:
		var c: float = 0.28 + 0.3 * float(k)
		ridges += 26.0 * exp(-pow((u - c) / 0.07, 2.0)) * (0.55 + 0.45 * sin(z * 0.0047 + float(k) * 2.1))
	var gully: float = _noise.get_noise_2d(x * 0.9, z * 0.35) * 13.0 * smoothstep(0.0, 0.25, u)
	return maxf(prof + ridges + gully, 0.0) * smoothstep(0.0, 0.02, u)


func _build_terrain() -> void:
	var nx: int = 30
	var nz: int = 100
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rock := Color(0.22, 0.2, 0.15)
	var grid: Array = []
	for i: int in nx + 1:
		var row: Array = []
		for j: int in nz + 1:
			var x: float = lerpf(X0 - 8.0, X1, float(i) / float(nx))
			var z: float = lerpf(-Z_HALF, Z_HALF, float(j) / float(nz))
			row.append(Vector3(x, height_at(x, z) - (3.0 if i == 0 else 0.0), z))
		grid.append(row)
	for i: int in nx:
		for j: int in nz:
			var p00: Vector3 = grid[i][j]
			var p10: Vector3 = grid[i + 1][j]
			var p01: Vector3 = grid[i][j + 1]
			var p11: Vector3 = grid[i + 1][j + 1]
			for tri: Array in [[p00, p01, p10], [p10, p01, p11]]:
				for p: Vector3 in [tri[0], tri[2], tri[1]]:
					var u: float = clampf((p.x - X0) / (X1 - X0), 0.0, 1.0)
					var patch: float = (_noise.get_noise_2d(p.x * 0.55, p.z * 0.55) + 1.0) * 0.5  # scrub, pine and dry-grass patches
					var fine: float = (_clump.get_noise_2d(p.x * 2.3, p.z * 2.3) + 1.0) * 0.5
					var gi: float = clampf(patch * 3.2 + (fine - 0.5) * 1.1, 0.0, float(GREENS.size() - 1) - 0.001)
					var c: Color = (GREENS[int(gi)] as Color).lerp(GREENS[int(gi) + 1], gi - floorf(gi))
					var steep: float = clampf(absf(_noise.get_noise_2d(p.x * 0.3, p.z * 0.3)) * 2.2, 0.0, 1.0)
					c = c.lerp(rock, steep * 0.45)
					c = c.lerp(_haze * 0.7, _haze_k(u) * (DAY_HAZE_K if _tod == "day" else 1.0) * (1.0 + 0.35 * (1.0 - patch) * smoothstep(0.1, 0.5, u)))  # gullies hold a little more mist
					st.set_color(c * DAY_SLOPE_TINT * DAY_SHADE_GAIN * CANOPY_GAIN * _relief(p) if _tod == "day" else (c * SUNSET_CANOPY_GAIN if _tod == "sunset" else c))
					st.set_uv(Vector2(p.z, p.y + 0.35 * (p.x - X0)) / CANOPY_TILE_M)  # along the shore and up the slope as the road sees it
					st.set_uv2(Vector2(p.z + 37.0, p.y + 0.6 * (p.x - X0)) / GROVE_TILE_M)
					st.add_vertex(p)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0  # backlit by the day sun, the default 0.5 laid a grey sheen over the whole slope
	mat.disable_fog = _fog_off  # own aerial perspective in the vertex colours
	mat.albedo_color = Color(_albedo_k, _albedo_k, _albedo_k)
	if _tod != "night":  # sunset too: without the crowns the hill was one smooth slab
		mat.albedo_texture = _canopy_texture()
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC  # grazing view of the foot slope: plain mips smeared the crowns sideways
		mat.detail_enabled = true  # groves and clearings at a second scale: one texture sample, no extra draw
		mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		mat.detail_albedo = _grove_texture()
	var halves: Array[ArrayMesh] = _split_by_z(st.commit_to_arrays())
	for k: int in 2:
		var mi := MeshInstance3D.new()
		mi.name = "FarHills" if k == 1 else "FarHillsBack"
		mi.mesh = halves[k]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Tree crowns seen from above: cellular noise, bright crown tops, dark gaps between them (sRGB ramp, generated at load).
func _canopy_texture() -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = SEED + 5
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE  # 0 at a crown centre, 1 at the gap
	n.frequency = 0.036  # texels: a crown is about 28 of the 512 texels, 6 m of CANOPY_TILE_M
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 2
	n.fractal_gain = 0.35
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(0.95, 0.97, 0.9))  # near grey: the vertex colour keeps the hue (a green ramp made the wood saturated lawn green)
	g.set_offset(1, 1.0)
	g.set_color(1, Color(0.2, 0.24, 0.28))  # the gap: shade with a little sky blue in it
	g.add_point(0.5, Color(0.62, 0.66, 0.62))
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	t.color_ramp = g
	return t


## Groves and clearings: soft low-frequency noise, dark groves to light open slope (multiplied over the crowns).
func _grove_texture() -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = SEED + 6
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.012  # texels: a grove is about 60 of the 256 texels, 100 m of GROVE_TILE_M
	n.fractal_octaves = 3
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(0.6, 0.64, 0.6))  # a dense grove, its shade a touch cool
	g.set_offset(1, 1.0)
	g.set_color(1, Color(1.0, 1.0, 0.94))  # open slope, a little drier
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	t.color_ramp = g
	return t


## Day relief shade at a terrain point: the slope normal from the height field against DAY_RELIEF_KEY.
func _relief(p: Vector3) -> float:
	var n := Vector3(height_at(p.x - 4.0, p.z) - height_at(p.x + 4.0, p.z), 8.0, height_at(p.x, p.z - 4.0) - height_at(p.x, p.z + 4.0)).normalized()
	return lerpf(DAY_RELIEF.x, DAY_RELIEF.y, clampf(n.dot(DAY_RELIEF_KEY.normalized()) * 0.5 + 0.5, 0.0, 1.0))


## Terrain arrays (normals already smooth across the cut) as two meshes: [0] triangles behind SPLIT_Z, [1] the rest.
func _split_by_z(arrs: Array) -> Array[ArrayMesh]:
	var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = arrs[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV]
	var uv2s: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV2]
	var idx: PackedInt32Array = arrs[Mesh.ARRAY_INDEX] if arrs[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i: int in verts.size():
			idx.append(i)
	var out: Array[ArrayMesh] = []
	for k: int in 2:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for t: int in range(0, idx.size(), 3):
			var back: bool = (verts[idx[t]].z + verts[idx[t + 1]].z + verts[idx[t + 2]].z) / 3.0 < SPLIT_Z
			if back != (k == 0):
				continue
			for j: int in 3:
				v.append(verts[idx[t + j]])
				n.append(norms[idx[t + j]])
				c.append(cols[idx[t + j]])
				uv.append(uvs[idx[t + j]])
				uv2.append(uv2s[idx[t + j]])
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.append(m)
	return out


func _mosque_spots() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for m: Array in MOSQUES:
		var x: float = lerpf(X0, X1, float(m[1]))
		var z: float = float(m[0])
		var yaw: float = PI * 0.5 + 0.2 * sin(z) + 0.25 * sin(z * 0.37)  # hall axis faces the water (toward -X)
		# a different size and turn per crest: six identical silhouettes read as a repeated landmark
		var sc: float = 1.12 + 0.5 * (0.5 + 0.5 * sin(z * 0.11 + 1.7))
		out.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), Vector3(x, height_at(x, z) - 1.0, z)))
	return out


func _near_mosque(at: Vector3, spots: Array[Transform3D]) -> bool:
	for s: Transform3D in spots:
		if Vector2(at.x - s.origin.x, at.z - s.origin.z).length() < 48.0:
			return true
	return false


func _build_houses(rng: RandomNumberGenerator, spots: Array[Transform3D]) -> void:
	var walls: Array = []  # [xf, colour, custom]
	var roofs: Array = []
	var flats: Array = []
	# waterfront: a row of yali on stone plinths, gaps for jetties
	var z: float = -Z_HALF + 20.0
	while z < Z_HALF - 20.0:
		var w: float = rng.randf_range(11.0, 22.0)
		if rng.randf() < 0.14:
			z += rng.randf_range(20.0, 50.0)
			continue
		var x: float = X0 + rng.randf_range(4.0, 8.0)
		var h: float = rng.randf_range(6.0, 8.5)
		var d: float = rng.randf_range(7.0, 9.5)
		var yaw: float = PI * 0.5 + rng.randf_range(-0.05, 0.05)
		_add_house(walls, roofs, flats, rng, Vector3(x, 0.0, z + w * 0.5), yaw, w, h, d, YALI[rng.randi() % YALI.size()], 1.3, 0.35, true)
		z += w + rng.randf_range(0.5, 3.0)
	# terraced village: grid candidates, density falls with depth and breaks up in clumps
	var step_x: float = 16.8 if not _low else 26.4  # 15.0 and 22.0 before the far mosque and bridge truss took ~3 000 triangles of the frame budget
	var step_z: float = 14.0 if not _low else 20.0
	var x_cur: float = X0 + 22.0
	while x_cur < X0 + (X1 - X0) * 0.78:
		var zc: float = -Z_HALF + rng.randf_range(0.0, step_z)
		while zc < Z_HALF:
			var jitter := Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0))
			var at := Vector3(x_cur, 0.0, zc) + jitter
			var u: float = (at.x - X0) / (X1 - X0)
			var clump: float = (_clump.get_noise_2d(at.x * 0.8, at.z) + 1.0) * 0.5
			var dens: float = (0.95 - 1.05 * u) * smoothstep(0.32, 0.6, clump + 0.18 * (1.0 - u))
			if rng.randf() < dens and not _near_mosque(at, spots):
				var floors: float = rng.randf_range(2.0, 4.6) if u < 0.3 else rng.randf_range(1.8, 3.6)
				# two of three boxes are a terrace of houses along the contour (the shader gives every ~9 m its own plaster):
				# 7-12 m boxes on this grid stood apart like loose white cubes on the slope (GPU baseline 2026-12-10)
				var w: float = rng.randf_range(7.0, 12.5) if rng.randf() < 0.35 else rng.randf_range(14.0, 26.0)
				var d: float = rng.randf_range(6.5, 9.5)
				var yaw: float = PI * 0.5 + rng.randf_range(-0.35, 0.35) * (1.0 if w < 13.0 else 0.4)
				_add_house(walls, roofs, flats, rng, at, yaw, w, floors * 3.1 + 1.0, d, PLASTER[rng.randi() % PLASTER.size()], 0.7 + 0.2 * rng.randf(), 0.25 + 0.2 * rng.randf(), false)
			zc += step_z
		x_cur += step_x
	_commit_boxes("FarHouses", _box_mesh(true), walls, true, true)  # walls are sunk 2 m+ into the hill: no bottom face
	_commit_boxes("FarRoofs", _gable_mesh(), roofs, false, true)
	_commit_boxes("FarFlatRoofs", _box_mesh(), flats, false, true)
	stats["houses"] = walls.size()


func _add_house(walls: Array, roofs: Array, flats: Array, rng: RandomNumberGenerator, at: Vector3, yaw: float, w: float, h: float, d: float, plaster: Color, tone: float, lit: float, plinth: bool) -> void:
	var g: float = height_at(at.x, at.z)
	var gx: float = absf(height_at(at.x + d, at.z) - height_at(at.x - d, at.z)) * 0.5
	var sink: float = 2.0 + gx + absf(height_at(at.x, at.z + w * 0.5) - height_at(at.x, at.z - w * 0.5)) * 0.5  # a terrace also spans the slope along the shore
	var origin := Vector3(at.x, g - sink, at.z)
	var basis := Basis(Vector3.UP, yaw)
	var hz: float = _haze_k(clampf((at.x - X0) / (X1 - X0), 0.0, 1.0))
	var custom := Color(sink, lit, rng.randf() * 5.0, 0.0)
	walls.append([Transform3D(basis.scaled(Vector3(d, h + sink, w)), origin), (plaster * tone).lerp(_haze * 0.8, hz), custom])  # facing the water along -X
	var tile: Color = (TILES[rng.randi() % TILES.size()] as Color) * rng.randf_range(0.8, 1.15)
	tile = tile.lerp(_haze * 0.7, hz)
	var roof_y: float = 0.0
	if not plinth and h > 8.0 and rng.randf() < 0.2:  # some taller blocks get a flat grey roof (0.35: too few tile roofs showed from the water)
		flats.append([Transform3D(basis.scaled(Vector3(d + 0.5, 0.7, w + 0.5)), Vector3(at.x, g + h, at.z)), FLAT_ROOF.lerp(_haze * 0.7, hz), Color(0, 0, 0, 0)])
		roof_y = (flats[-1][0] as Transform3D).origin.y
	else:
		var rise: float = rng.randf_range(2.6, 4.2)  # 1.9-3.1 showed two pixels of tile from the road, 70 m below
		var rb: Basis = basis.scaled(Vector3(d + 1.2, rise, w + 1.2))
		if not plinth and w < 13.0 and rng.randf() < 0.35:  # ridge across: the gable end faces the water (single houses only)
			rb = Basis(Vector3.UP, yaw + PI * 0.5).scaled(Vector3(w + 0.5, rise, d + 0.5))
		roofs.append([Transform3D(rb, Vector3(at.x, g + h, at.z)), tile, Color(0, 0, 0, 0)])
		roof_y = (roofs[-1][0] as Transform3D).origin.y
	var body: Transform3D = (walls[-1][0] as Transform3D)  # recorded from the transforms actually appended
	placed.append({"at": at, "body_y": body.origin.y, "body_top": body.origin.y + body.basis.get_scale().y, "roof_y": roof_y})
	if plinth:
		walls.append([Transform3D(basis.scaled(Vector3(d + 1.0, 1.4 + sink, w + 1.0)), origin), Color(0.26, 0.24, 0.2).lerp(_haze * 0.8, hz), Color(sink, 0.0, 0.0, 0.0)])


## split: two MultiMeshes, the back one (origins behind SPLIT_Z) named node_name + "Back", each with its own box.
func _commit_boxes(node_name: String, mesh: Mesh, items: Array, wall_shader: bool, split: bool = false) -> void:
	if not split:
		_commit_part(node_name, mesh, items, wall_shader, -Z_HALF - 50.0, Z_HALF + 50.0)
		return
	var back: Array = items.filter(func(it: Array) -> bool: return (it[0] as Transform3D).origin.z < SPLIT_Z)
	var front: Array = items.filter(func(it: Array) -> bool: return (it[0] as Transform3D).origin.z >= SPLIT_Z)
	_commit_part(node_name, mesh, front, wall_shader, SPLIT_Z - SPLIT_PAD_M, Z_HALF + 50.0)
	_commit_part(node_name + "Back", mesh, back, wall_shader, -Z_HALF - 50.0, SPLIT_Z + SPLIT_PAD_M)


func _commit_part(node_name: String, mesh: Mesh, items: Array, wall_shader: bool, z0: float, z1: float) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = wall_shader
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i: int in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])
		if wall_shader:
			mm.set_instance_custom_data(i, items[i][2])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(X0 - 50.0, -10.0, z0), Vector3(X1 - X0 + 100.0, 260.0, z1 - z0))
	if wall_shader:
		var sm := ShaderMaterial.new()
		sm.shader = SHADER
		if _fog_off:
			var day_shader := Shader.new()
			day_shader.code = SHADER.code.replace("// FOG_MARKER", "render_mode fog_disabled;")
			sm.shader = day_shader
		sm.set_shader_parameter("night", _night())
		sm.set_shader_parameter("albedo_k", _albedo_k * (DAY_SHADE_GAIN if _tod == "day" else 1.0))
		mmi.material_override = sm
	else:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.9
		m.metallic_specular = 0.0  # as the terrain: the sheen burnt crowns and cypresses to cream
		m.disable_fog = _fog_off
		m.albedo_color = Color(_albedo_k, _albedo_k, _albedo_k)
		mmi.material_override = m
	add_child(mmi)


func _box_mesh(no_bottom: bool = false) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color.WHITE
	var v: Array[Vector3] = []
	for k: int in 8:
		v.append(Vector3(-0.5 if (k & 1) == 0 else 0.5, 0.0 if (k & 2) == 0 else 1.0, -0.5 if (k & 4) == 0 else 0.5))
	# faces with outward winding (counter-clockwise seen from outside)
	var faces: Array = [[0, 4, 6, 2], [1, 3, 7, 5], [0, 1, 5, 4], [2, 6, 7, 3], [0, 2, 3, 1], [4, 5, 7, 6]]
	if no_bottom:
		faces.remove_at(2)  # [0, 1, 5, 4] is the y = 0 face
	for f: Array in faces:
		for idx: int in [0, 2, 1, 0, 3, 2]:
			st.set_smooth_group(-1)  # flat faces: smoothed corner normals shaded every house like a cylinder
			st.set_color(c)
			st.add_vertex(v[f[idx]])
	st.generate_normals()
	return st.commit()


## Gable roof, ridge along Z (the long side), unit footprint, apex at y 1.
func _gable_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-0.5, 0.0, -0.5)
	var b := Vector3(0.5, 0.0, -0.5)
	var c := Vector3(0.5, 0.0, 0.5)
	var d := Vector3(-0.5, 0.0, 0.5)
	var r0 := Vector3(0.0, 1.0, -0.5)
	var r1 := Vector3(0.0, 1.0, 0.5)
	for tri: Array in [[a, d, r1], [a, r1, r0], [b, r0, r1], [b, r1, c], [a, r0, b], [d, c, r1]]:
		for p: Vector3 in [tri[0], tri[2], tri[1]]:
			st.set_smooth_group(-1)  # flat roof planes
			st.set_color(Color.WHITE)
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


func _build_trees(rng: RandomNumberGenerator, spots: Array[Transform3D]) -> void:
	var cones: Array = []
	var blobs: Array = []
	var shade: float = DAY_SHADE_GAIN if _tod == "day" else 1.0
	var tries: int = 5200 if not _low else 3000  # Low was 2200: bare slopes between the houses; the far bridge gave back the triangles (2026-12-10)
	for i: int in tries:
		var x: float = rng.randf_range(X0 + 18.0, X0 + (X1 - X0) * 0.95)
		var z: float = rng.randf_range(-Z_HALF, Z_HALF)
		var u: float = (x - X0) / (X1 - X0)
		var clump: float = (_clump.get_noise_2d(x * 0.8, z) + 1.0) * 0.5
		var dens: float = (0.5 + 0.5 * u) * (1.15 - smoothstep(0.32, 0.6, clump))  # 0.25 at the water: no tree masses between the houses of the lower town
		if rng.randf() > dens or _near_mosque(Vector3(x, 0, z), spots):
			continue
		var at := Vector3(x, height_at(x, z) - 0.5, z)
		var s: float = rng.randf_range(0.8, 1.5)
		var g: float = rng.randf_range(0.7, 1.15)
		if rng.randf() < 0.3:  # cypress: tall dark cone
			cones.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at), (Color(0.03, 0.07, 0.03) * g * _tree_k * shade).lerp(_tree_haze, _haze_k(u) * TREE_HAZE_SHARE), Color()])
		else:  # pine / plane crown: a flattened green mass
			blobs.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), at + Vector3(0, 2.0, 0)), ((GREENS[rng.randi() % 3] as Color) * 0.85 * g * _tree_k * shade).lerp(_tree_haze, _haze_k(u) * TREE_HAZE_SHARE), Color()])
	# garden crowns beside the hillside houses (own seed: the hill trees above keep their places)
	var grng := RandomNumberGenerator.new()
	grng.seed = SEED + 9
	for h: Dictionary in placed:
		var hat: Vector3 = h.at
		var hu: float = (hat.x - X0) / (X1 - X0)
		if hu < 0.03 or grng.randf() > GARDEN_TREE_SHARE:
			continue  # the yali row stands at the water
		# on the water side and a little beside the house, where the road sees it: the slope behind a crown right in front sank it below the ground floor
		var off := Vector3(-grng.randf_range(2.0, 8.0), 0.0, grng.randf_range(4.0, 10.0) * (1.0 if grng.randf() < 0.5 else -1.0))
		var gx: float = hat.x + off.x
		var gz: float = hat.z + off.z
		if _near_mosque(Vector3(gx, 0.0, gz), spots):
			continue
		var gc: Color = (GREENS[grng.randi() % 3] as Color) * grng.randf_range(0.75, 1.1) * _tree_k * shade
		blobs.append([Transform3D(Basis(Vector3.UP, grng.randf() * TAU).scaled(Vector3.ONE * grng.randf_range(0.7, 1.15)), Vector3(gx, height_at(gx, gz) + 1.0, gz)), gc.lerp(_tree_haze, _haze_k(hu) * TREE_HAZE_SHARE), Color()])
	_commit_boxes("FarCypress", _cone_mesh(), cones, false)
	_commit_boxes("FarCrowns", _blob_mesh(), blobs, false, true)
	stats["trees"] = cones.size() + blobs.size()


## Cypress, 2.4 m wide and 15 m tall at scale 1. The shape is in the mesh, not in the instance scale: stretched 2.4 x 15
## by the instance, the normals were stretched too and the sun burnt every cypress to a cream spike (GPU frames 2026-12-10).
func _cone_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg: int = 6 if not _low else 4  # Low: a 4-sided spire (4 instead of 6 triangles) of a 12 m wide, 15 m tall cypress 650 m+ away
	for i: int in seg:
		var a0: float = TAU * float(i) / float(seg)
		var a1: float = TAU * float(i + 1) / float(seg)
		for p: Vector3 in [Vector3(cos(a1), 0, sin(a1)) * 1.2, Vector3(0, 15.0, 0), Vector3(cos(a0), 0, sin(a0)) * 1.2]:
			st.set_color(Color.WHITE)
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Pine / plane crown, 13 m wide and 6 m tall at scale 1 (shape in the mesh, as _cone_mesh).
func _blob_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg: int = 5  # one dome for every preset: 5 sides is all a crown 650 m+ away shows
	var rings: int = 2 if not _low else 1  # Low: a 5-triangle dome; High/Medium a 5-sided 15-triangle dome (35 before fx/perf: 1249 crowns, 43.7k -> 18.7k primitives at the Bogaz High start)
	for r: int in rings:
		var p0: float = PI * 0.5 * float(r) / float(rings)
		var p1: float = PI * 0.5 * float(r + 1) / float(rings)
		for i: int in seg:
			var a0: float = TAU * float(i) / float(seg)
			var a1: float = TAU * float(i + 1) / float(seg)
			var size := Vector3(6.5, 6.0, 6.5)
			var q: Array[Vector3] = [
				Vector3(cos(a0) * cos(p0), sin(p0), sin(a0) * cos(p0)) * size, Vector3(cos(a1) * cos(p0), sin(p0), sin(a1) * cos(p0)) * size,
				Vector3(cos(a1) * cos(p1), sin(p1), sin(a1) * cos(p1)) * size, Vector3(cos(a0) * cos(p1), sin(p1), sin(a0) * cos(p1)) * size]
			# the top ring closes at the pole: its second triangle has no area, so it is left out
			for k: int in ([0, 1, 2] if r == rings - 1 else [0, 1, 2, 0, 2, 3]):
				st.set_color(Color.WHITE)
				st.add_vertex(q[k])
	st.generate_normals()
	return st.commit()


func _build_mosques(spots: Array[Transform3D]) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := Color(0.6, 0.57, 0.5)
	var lead := Color(0.3, 0.33, 0.37)
	_prism(st, Vector3(0, 0, 0), 11.0, 11.0, 14.0, stone)  # prayer hall, 22 m square, 14 m tall
	_dome(st, Vector3(0, 14.0, 0), 9.5, lead)
	for sx: float in [-1.0, 1.0]:  # two pencil minarets with balconies and cone caps
		var c := Vector3(sx * 13.5, 0, 12.5)
		_prism(st, c, 1.3, 1.3, 36.0, stone)
		_prism(st, c + Vector3(0, 26.0, 0), 2.0, 2.0, 0.9, stone)
		_cone(st, c + Vector3(0, 36.0, 0), 1.9, 8.0, lead)
	st.generate_normals()
	var mesh := st.commit()
	var items: Array = []
	for t: Transform3D in spots:
		items.append([t, Color.WHITE, Color()])
	_commit_boxes("FarMosques", mesh, items, false)  # one draw for all six
	stats["mosques"] = spots.size()


func _prism(st: SurfaceTool, base: Vector3, hx: float, hz: float, h: float, col: Color) -> void:
	var v: Array[Vector3] = []
	for k: int in 8:
		v.append(base + Vector3(-hx if (k & 1) == 0 else hx, 0.0 if (k & 2) == 0 else h, -hz if (k & 4) == 0 else hz))
	for f: Array in [[0, 4, 6, 2], [1, 3, 7, 5], [0, 1, 5, 4], [2, 6, 7, 3], [4, 5, 7, 6]]:
		for idx: int in [0, 2, 1, 0, 3, 2]:
			st.set_smooth_group(-1)
			st.set_color(col)
			st.add_vertex(v[f[idx]])


func _dome(st: SurfaceTool, base: Vector3, r: float, col: Color) -> void:
	var seg: int = 12
	var rings: int = 4
	for ri: int in rings:
		var p0: float = PI * 0.5 * float(ri) / float(rings)
		var p1: float = PI * 0.5 * float(ri + 1) / float(rings)
		for i: int in seg:
			var a0: float = TAU * float(i) / float(seg)
			var a1: float = TAU * float(i + 1) / float(seg)
			var q: Array[Vector3] = [
				Vector3(cos(a0) * cos(p0), sin(p0), sin(a0) * cos(p0)) * r, Vector3(cos(a1) * cos(p0), sin(p0), sin(a1) * cos(p0)) * r,
				Vector3(cos(a1) * cos(p1), sin(p1), sin(a1) * cos(p1)) * r, Vector3(cos(a0) * cos(p1), sin(p1), sin(a0) * cos(p1)) * r]
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.add_vertex(base + q[k])


func _cone(st: SurfaceTool, base: Vector3, r: float, h: float, col: Color) -> void:
	var seg: int = 8
	for i: int in seg:
		var a0: float = TAU * float(i) / float(seg)
		var a1: float = TAU * float(i + 1) / float(seg)
		for p: Vector3 in [Vector3(cos(a1) * r, 0, sin(a1) * r), Vector3(0, h, 0), Vector3(cos(a0) * r, 0, sin(a0) * r)]:
			st.set_color(col)
			st.add_vertex(base + p)
