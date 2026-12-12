class_name RoadLightFeed
extends Node
## Low preset, wet night: the road has no planar mirror, so wet_asphalt.gdshader draws one stretched highlight per light
## source it is given (road_light_pos / road_light_col). This node picks the MAX_LIGHTS nearest sources in front of the
## camera every frame and writes them on the road materials: street lamp heads (CityBuilder layout and dressing lights),
## lit shop fronts (StreetFronts) and the tail lamps of every race car. No draw, no texture; RaceScene adds it only on Low
## at night with a wet road.

const ORIGINS_META: StringName = &"instance_origins"  ## PackedVector3Array of local instance origins on lamp MultiMeshes (CityBuilder)
const MAX_LIGHTS: int = 12  ## matches the uniform arrays in wet_asphalt.gdshader
const RANGE_M: float = 150.0  ## sources farther ahead are not considered
const NEAR_REBUILD_M: float = 25.0  ## the eye moves this far before the short list of static sources is rebuilt
## layout light source -> [radius m, brightness, reach]: the lamp head is the bright small one, the shop neon a weak wide
## one. Reach divides the depth when the nearest sources are picked: a lamp mirrors on the road ahead from three times as
## far as a shop window, whose low light mirrors right in front of the car.
const LAYOUT_SOURCES: Dictionary = {"lamp_head": [0.3, 24.0, 3.0], "plaza_light": [0.25, 8.0, 1.5], "neon_fill": [0.3, 5.0, 1.0]}
const LAMP_MERGE_M: float = 2.0  ## double lamp heads 1.8 m apart share one slot
const SHOP_RADIUS_M: float = 0.35  ## a lit shop window: weaker than a lamp; 1 m drew a shapeless haze, not a window streak
const SHOP_BRIGHTNESS: float = 12.0
const SHOP_COLOUR: Color = Color(1.0, 0.62, 0.30)  ## linear, warm interior light
const SHOP_AT: Vector3 = Vector3(0.0, 1.9, -0.2)  ## window centre in the shop front's space (-Z faces the street)
const TAIL_RADIUS_M: float = 0.06  ## small: 0.12 m drew round discs right behind the car
const TAIL_BRIGHTNESS: float = 10.0
const TAIL_COLOUR: Color = Color(1.0, 0.06, 0.03)
const TAIL_REACH: float = 2.0  ## a car's tail lamps count as half as far: the streak under a car matters more than a far shop
## Bogaz landmarks: the gold mosque hall and the red bridge towers mirror on the road from far off (the concept's two
## brightest reflections). Big, dim sources with their own range; skipped closer than LANDMARK_MIN_M, where a sphere is
## a poor stand-in for a facade.
const LANDMARK_RANGE_M: float = 1500.0
const LANDMARK_MIN_M: float = 80.0
const HALL_RADIUS_M: float = 10.0
const HALL_BRIGHTNESS: float = 4.0
const HALL_COLOUR: Color = Color(1.0, 0.68, 0.3)  ## linear, the floodlit sandstone
const TOWER_RADIUS_M: float = 6.0  ## narrow: 15 m mirrored as a round red smudge, not a column
const TOWER_BRIGHTNESS: float = 30.0
const FALLBACK_TAIL: Vector3 = Vector3(0.65, 0.8, 2.1)  ## right tail lamp in car space (mirrored for the left) when the model has no lights_rear

var _mats: Array[ShaderMaterial] = []
var _pos: Array[Vector4] = []  ## static sources: xyz, radius
var _col: Array[Vector4] = []  ## static sources: linear rgb, brightness
var _reach: Array[float] = []  ## static sources: depth divisor when picking
## static sources: xyz = centre of the lamp prop MultiMesh that draws its head, w = that MultiMesh's view range (the
## renderer measures it to the centre); w < 0: no mesh bound, always shown. A culled lamp chunk leaves no head to mirror.
var _shown: Array[Vector4] = []
var _heads: PackedInt32Array = PackedInt32Array()  ## indices of the lamp head sources, for bind_lamp_meshes
var _cars: Array[Node3D] = []
var _tails: Array[PackedVector3Array] = []  ## per car, tail lamp centres in car space
var picked: int = 0  ## sources written last frame (tests, captures)
var _far: PackedInt32Array = PackedInt32Array()  ## landmark sources: never in the near list, scanned every frame
var _track: Track = null  ## Bogaz: the sea lies left of the race direction; a landmark on the land side is behind the houses
var _s_hint: float = Track.UNSET_HINT
var _near: PackedInt32Array = PackedInt32Array()  ## static sources within RANGE_M + NEAR_REBUILD_M of _near_at: the per-frame scan reads only these
var _near_at: Vector3 = Vector3.INF


## track: the CityBuilder track (layout_path, _dress_lights); world: searched for StreetFronts; cars: race cars.
func setup(track: Node, world: Node, cars: Array, mats: Array[ShaderMaterial]) -> void:
	_mats = mats
	_pos.clear()
	_col.clear()
	_reach.clear()
	_shown.clear()
	_heads.clear()
	_far.clear()
	_track = track as Track
	_near_at = Vector3.INF
	if track != null:
		var raw: Array = []
		var path: String = String(track.get("layout_path")) if "layout_path" in track else ""
		if path != "" and FileAccess.file_exists(path):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if d is Dictionary:
				raw.append_array((d as Dictionary).get("lights", []))
		if "_dress_lights" in track:
			raw.append_array(track.get("_dress_lights") as Array)
		add_layout_lights(raw)
		bind_lamp_meshes(track)
	if world != null:
		for n: Node in world.find_children("StreetFronts", "", true, false):
			if "_shop_fronts" in n:
				for xf: Transform3D in n.get("_shop_fronts") as Array:
					add_source(xf * SHOP_AT, SHOP_RADIUS_M, SHOP_COLOUR, SHOP_BRIGHTNESS, 1.0)
	if world != null:
		var lm: Node = world.get_node_or_null("Landmarks")
		if lm != null and lm.has_method("hall_centre"):
			_far.append(_pos.size())
			add_source(lm.call("hall_centre"), HALL_RADIUS_M, HALL_COLOUR, HALL_BRIGHTNESS, 1.0)
		var fs: Node3D = world.get_node_or_null("FarScenery") as Node3D
		if fs != null:
			_far.append(_pos.size())  # the far mosque the chase view drives toward: a 48 m hall
			add_source(fs.global_transform * (FarScenery.MOSQUE_AT + Vector3.UP * 18.0), 12.0, HALL_COLOUR, 9.0, 1.0)
			var b := Basis(Vector3.UP, FarScenery.BRIDGE_YAW)
			for sx: float in [-FarScenery.TOWER_X, FarScenery.TOWER_X]:
				_far.append(_pos.size())
				add_source(fs.global_transform * (FarScenery.CENTRE + b * Vector3(sx, FarScenery.DECK_Y + FarScenery.TOWER_H * 0.3, 0.0)),
						TOWER_RADIUS_M, FarScenery.NIGHT_FLOOD, TOWER_BRIGHTNESS, 1.0)
	_cars.clear()
	_tails.clear()
	for c: Variant in cars:
		var car: Node3D = c as Node3D
		if car != null:
			_cars.append(car)
			_tails.append(_tail_centres(car))


## Layout light dictionaries (CityBuilder format): the lamp heads, plaza lights and shop neon become sources.
func add_layout_lights(raw: Array) -> void:
	var heads: Array[Vector3] = []
	for v: Variant in raw:
		var d: Dictionary = v
		var src: String = String(d.get("source", ""))
		if not LAYOUT_SOURCES.has(src):
			continue
		var a: Array = d["position"]
		var p := Vector3(float(a[0]), float(a[1]), float(a[2]))
		if src == "lamp_head":
			var dup: bool = false
			for q: Vector3 in heads:
				dup = dup or q.distance_to(p) < LAMP_MERGE_M
			if dup:
				continue
			heads.append(p)
			_heads.append(_pos.size())
		var spec: Array = LAYOUT_SOURCES[src]
		add_source(p, float(spec[0]), Color.html(String(d.get("color", "#FFB873"))).srgb_to_linear(), float(spec[1]), float(spec[2]))


func add_source(p: Vector3, radius: float, colour: Color, brightness: float, reach: float) -> void:
	_near_at = Vector3.INF
	_pos.append(Vector4(p.x, p.y, p.z, radius))
	_col.append(Vector4(colour.r, colour.g, colour.b, brightness))
	_reach.append(reach)
	_shown.append(Vector4(0.0, 0.0, 0.0, -1.0))


## Ties every lamp head to the lamp prop MultiMeshes (name contains "lamp") under root that stand within 2.5 m of it: on
## Low the lamp chunks end at 75 m from their centre, and a lamp whose post is not drawn must not streak (mosque view).
func bind_lamp_meshes(root: Node) -> void:
	for n: Node in root.find_children("*lamp*", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = n as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.visibility_range_end <= 0.0:
			continue
		# chunk centre from the instance origins: the headless renderer reports an empty MultiMesh AABB and no transforms (CI)
		var local: PackedVector3Array = lamp_origins(mmi)
		if local.is_empty():
			continue
		var box := AABB(local[0], Vector3.ZERO)
		for o: Vector3 in local:
			box = box.expand(o)
		var centre: Vector3 = mmi.global_transform * box.get_center()
		var reach: float = mmi.visibility_range_end + mmi.visibility_range_end_margin * 0.5
		for lo: Vector3 in local:
			var o: Vector3 = mmi.global_transform * lo
			for i: int in _heads:
				if Vector2(_pos[i].x - o.x, _pos[i].z - o.z).length_squared() < 6.25:
					_shown[i] = Vector4(centre.x, centre.y, centre.z, maxf(_shown[i].w, reach))


## Local instance origins of a lamp MultiMesh: the ORIGINS_META array the builder stores (a headless MultiMesh hands no
## transforms back), else the MultiMesh's own instance transforms.
static func lamp_origins(mmi: MultiMeshInstance3D) -> PackedVector3Array:
	if mmi.has_meta(ORIGINS_META):
		return mmi.get_meta(ORIGINS_META) as PackedVector3Array
	var out := PackedVector3Array()
	for k: int in mmi.multimesh.instance_count:
		out.append(mmi.multimesh.get_instance_transform(k).origin)
	return out


func source_count() -> int:
	return _pos.size()


func _tail_centres(car: Node3D) -> PackedVector3Array:
	var rear: MeshInstance3D = car.find_child("lights_rear", true, false) as MeshInstance3D
	var fallback := PackedVector3Array([FALLBACK_TAIL * Vector3(-1.0, 1.0, 1.0), FALLBACK_TAIL])
	if rear == null:
		return fallback
	var to_car: Transform3D = car.global_transform.affine_inverse() * rear.global_transform
	var out: PackedVector3Array = LampGlow.lamp_centres(rear, to_car, false)
	return out if out.size() > 0 else fallback


func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var tan_v: float = tan(deg_to_rad(cam.fov) * 0.5)
	write(cam.global_transform, tan_v * size.x / maxf(size.y, 1.0), tan_v, _road_y(cam.global_position))


## Road height under the eye: the origin of the nearest car sits on the road (eye height if there is no car).
func _road_y(eye: Vector3) -> float:
	var best: float = INF
	var y: float = eye.y - 2.0
	for car: Node3D in _cars:
		if is_instance_valid(car) and car.is_inside_tree():
			var d: float = car.global_position.distance_squared_to(eye)
			if d < best:
				best = d
				y = car.global_position.y
	return y


## Picks the nearest sources whose mirror image on the road (height road_y) lies in the view (half-width and
## half-height tangents tan_h, tan_v) and writes them on the materials.
func write(eye: Transform3D, tan_h: float, tan_v: float, road_y: float) -> void:
	var inv: Transform3D = eye.affine_inverse()
	var best_s: Array[float] = []
	var best_i: Array[int] = []  ## >= 0 static source, < 0 car tail lamp -(k + 1) in tail_pos
	var tail_pos: Array[Vector4] = []
	if eye.origin.distance_to(_near_at) > NEAR_REBUILD_M:  # _near_at INF after a source is added: always rebuilt
		# hundreds of shop fronts per track: a short list rebuilt every 25 m keeps the per-frame scan to the nearby ones
		_near_at = eye.origin
		_near.clear()
		var r2: float = (RANGE_M + NEAR_REBUILD_M) * (RANGE_M + NEAR_REBUILD_M)
		for i: int in _pos.size():
			if Vector3(_pos[i].x, _pos[i].y, _pos[i].z).distance_squared_to(_near_at) < r2 and i not in _far:
				_near.append(i)
	for i: int in _near:
		var sh: Vector4 = _shown[i]
		if sh.w >= 0.0 and eye.origin.distance_to(Vector3(sh.x, sh.y, sh.z)) > sh.w:
			continue
		var p: Vector4 = _pos[i]
		_offer(best_s, best_i, _score(eye, inv, Vector3(p.x, p.y, p.z), p.w, tan_h, tan_v, road_y) / _reach[i], i)
	var sea := Vector3.ZERO  # left of the race direction (zero: no track, no side test)
	if not _far.is_empty() and _track != null:
		_s_hint = _track.get_progress(eye.origin, _s_hint)
		var t: Vector3 = _track.get_tangent_at(_s_hint)
		sea = Vector3(t.z, 0.0, -t.x) * (-1.0 if _track.is_reversed() else 1.0)
	for i: int in _far:
		var p: Vector4 = _pos[i]
		var w := Vector3(p.x, p.y, p.z)
		# a tower on the land side stands behind the houses: its mirror would be a red streak with no source (quay view)
		if eye.origin.distance_to(w) > LANDMARK_MIN_M and (w - eye.origin).dot(sea) >= 0.0:  # landmarks first: score 0 beats every lamp
			_offer(best_s, best_i, 0.0 if _score(eye, inv, w, p.w, tan_h, tan_v, road_y, LANDMARK_RANGE_M) < INF else INF, i)
	for c: int in _cars.size():
		var car: Node3D = _cars[c]
		if not is_instance_valid(car) or not car.is_inside_tree():
			continue
		for t: Vector3 in _tails[c]:
			var w: Vector3 = car.global_transform * t
			tail_pos.append(Vector4(w.x, w.y, w.z, TAIL_RADIUS_M))
			_offer(best_s, best_i, _score(eye, inv, w, 1.0, tan_h, tan_v, road_y) / TAIL_REACH, -tail_pos.size())
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	pos.resize(MAX_LIGHTS)
	col.resize(MAX_LIGHTS)
	for k: int in best_i.size():
		var i: int = best_i[k]
		pos[k] = _pos[i] if i >= 0 else tail_pos[-i - 1]
		col[k] = _col[i] if i >= 0 else Vector4(TAIL_COLOUR.r, TAIL_COLOUR.g, TAIL_COLOUR.b, TAIL_BRIGHTNESS)
	picked = best_i.size()
	for m: ShaderMaterial in _mats:
		if is_instance_valid(m):
			m.set_shader_parameter("road_light_pos", pos)
			m.set_shader_parameter("road_light_col", col)
			m.set_shader_parameter("road_light_count", picked)


## Depth of the source in front of the eye, or INF when the point of the road that mirrors it (where the eye ray to
## its image below the road meets the road) is outside the view: a near lamp mirrors under the camera, not ahead.
func _score(eye: Transform3D, inv: Transform3D, p: Vector3, radius: float, tan_h: float, tan_v: float, road_y: float, range_m: float = RANGE_M) -> float:
	var q: Vector3 = inv * p
	var depth: float = -q.z
	if depth < 0.5 or depth > range_m:
		return INF
	var h_eye: float = maxf(eye.origin.y - road_y, 0.1)
	var at: Vector3 = eye.origin.lerp(p, h_eye / (h_eye + maxf(p.y - road_y, 0.0)))
	at.y = road_y
	var r: Vector3 = inv * at
	var d_r: float = -r.z
	if d_r < 0.3 or absf(r.x) > d_r * tan_h * 1.1 + radius + 1.0 or r.y < -d_r * tan_v * 1.1 - radius:
		return INF
	return depth


## Keeps the MAX_LIGHTS lowest scores, sorted.
func _offer(best_s: Array[float], best_i: Array[int], s: float, i: int) -> void:
	if s == INF or (best_s.size() >= MAX_LIGHTS and s >= best_s[-1]):
		return
	var at: int = best_s.bsearch(s)
	best_s.insert(at, s)
	best_i.insert(at, i)
	if best_s.size() > MAX_LIGHTS:
		best_s.pop_back()
		best_i.pop_back()


func _exit_tree() -> void:
	for m: ShaderMaterial in _mats:
		if is_instance_valid(m):
			m.set_shader_parameter("road_light_count", 0)
