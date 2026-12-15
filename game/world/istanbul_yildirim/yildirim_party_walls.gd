extends Node3D
## Where a Yildirim photo frontage ends (the street bends, a side street, a gap to the next row) the last house's side
## wall faces the road, and the dressed party wall (photo_facade.gdshader dress_wall) read as a plain tan wall with a
## sparse window grid (district round 2, base frame x 615-810). Hillside apartment blocks have windows, balconies and
## AC units on every free side, so each exposed side wall gets another house of the row's own generated elevation:
## a quad with the street-face vertex encoding (COLOR alpha 1, atlas UV, house id in UV2), appended to the row's own
## picture surface. Same material, same visibility range, no extra draw call; a few hundred triangles for the lap.
## Runs once, after RaceScene has built the StreetFronts (PhotoFronts); a track scene loaded alone has none: no-op.

const OUT_M: float = 0.04  ## off the side wall, so the two never z-fight
const PROBE_M: float = 0.8  ## a side wall is free when no other house of the rows reaches this far past it
const PROBE_Y: float = 2.5
const PROBE_Z: float = 0.25  ## share of the house depth behind the street face: the part the road sees
const HOUSES_PER_ATLAS: int = 4  ## PhotoFronts.HOUSES_PER_ATLAS
const ID_BUCKETS: int = 16  ## PhotoFronts.ID_BUCKETS: the per-house paint tone and lit level
const WAIT_FRAMES: int = 120

var dressed: int = 0  ## side walls given a picture (read by the capture log)
var _frames: int = 0


func _physics_process(_delta: float) -> void:
	if CityBuilder.build_pending(self):  # a spread build is still adding the colliders this reads
		return
	_frames += 1
	var world: Node = get_parent().get_parent() if get_parent() != null else null
	var fronts: Node = world.get_node_or_null("StreetFronts") if world != null else null
	if fronts == null or fronts.get_node_or_null("Fronts") == null:
		if _frames > WAIT_FRAMES:
			set_physics_process(false)
			CityBuilder.helper_end(self)
		return
	set_physics_process(false)
	_dress(fronts)
	CityBuilder.helper_end(self)
	print("[YildirimPartyWalls] dressed %d side walls" % dressed)


func _dress(fronts: Node) -> void:
	var infos: Array = fronts.get("_shop_info") if fronts.get("_shop_info") != null else []
	var facades: Array = fronts.get("_facades") if fronts.get("_facades") != null else []
	if infos.is_empty() or facades.is_empty():
		return
	var inv: Array[Transform3D] = []
	for info: Dictionary in infos:
		inv.append((info["xf"] as Transform3D).affine_inverse())
	var k: int = 0
	for node: Node in fronts.get_node("Fronts").get_children():
		var row := node as MeshInstance3D
		if row == null or not row.has_meta("houses"):
			continue
		var n: int = int(row.get_meta("houses"))
		var walls: Array = []  # [house index, side]
		for i: int in range(k, mini(k + n, infos.size())):
			for side: float in [-1.0, 1.0]:
				if _free(infos, inv, i, side):
					walls.append([i, side])
		k += n
		if not walls.is_empty():
			_append(row, infos, walls, facades)


## True when no other house covers the point just outside this side wall, near the street.
func _free(infos: Array, inv: Array[Transform3D], i: int, side: float) -> bool:
	var a: Dictionary = infos[i]
	var p: Vector3 = (a["xf"] as Transform3D) * Vector3(side * (float(a["w"]) * 0.5 + PROBE_M), PROBE_Y, float(a["depth_m"]) * PROBE_Z)
	for j: int in infos.size():
		if j == i:
			continue
		var b: Dictionary = infos[j]
		var q: Vector3 = inv[j] * p
		if absf(q.x) < float(b["w"]) * 0.5 + 0.1 and q.z > -0.5 and q.z < float(b["depth_m"]) + 0.5 and absf(q.y) < 40.0:
			return false
	return true


## The row's first picture surface gets one quad per free side wall (the house model frame: street face at z 0 facing
## -Z, body to +Z, so a side wall is x = +-w/2, z 0..depth, y 0..top).
func _append(row: MeshInstance3D, infos: Array, walls: Array, facades: Array) -> void:
	var old: ArrayMesh = row.mesh as ArrayMesh
	if old == null:
		return
	var target: int = -1
	for s: int in old.get_surface_count():
		if facades.has(old.surface_get_material(s)):
			target = s
			break
	if target < 0:
		return
	var base: Array = old.surface_get_arrays(target)
	if base[Mesh.ARRAY_INDEX] != null or base[Mesh.ARRAY_TANGENT] == null or base[Mesh.ARRAY_TEX_UV2] == null:
		return  # not the plain SurfaceTool body this was written for
	var to_row: Transform3D = row.global_transform.affine_inverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for wall: Array in walls:
		var i: int = int(wall[0])
		var side: float = float(wall[1])
		var info: Dictionary = infos[i]
		var xf: Transform3D = to_row * (info["xf"] as Transform3D)
		var x: float = side * (float(info["w"]) * 0.5 + OUT_M)
		var dep: float = float(info["depth_m"])
		var top: float = float(info["top_m"])
		# seen from outside the wall, the left edge is at the back on the +X side and at the front on the -X side
		var zl: float = dep if side > 0.0 else 0.0
		var zr: float = dep - zl
		var pts: Array[Vector3] = [Vector3(x, top, zl), Vector3(x, top, zr), Vector3(x, 0.0, zr), Vector3(x, 0.0, zl)]
		var house: int = (i * 3 + (1 if side > 0.0 else 2)) % HOUSES_PER_ATLAS  # not the house next to it on the street face, mostly
		var u0: float = float(house) / float(HOUSES_PER_ATLAS)
		var u1: float = float(house + 1) / float(HOUSES_PER_ATLAS)
		var uvs: Array[Vector2] = [Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0)]
		var nrm: Vector3 = (xf.basis * Vector3(side, 0.0, 0.0)).normalized()
		var id: float = (float((i * 5 + 3) % ID_BUCKETS) + 0.5) / float(ID_BUCKETS)
		for v: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.set_color(Color.WHITE)
			st.set_uv(uvs[v])
			st.set_uv2(Vector2(id, 0.0))
			st.add_vertex(xf * pts[v])
		dressed += 1
	st.generate_tangents()
	var extra: Array = st.commit_to_arrays()
	for a: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if base[a] == null or extra[a] == null:
			dressed -= walls.size()
			return
		base[a] = base[a] + extra[a]
	# rebuild the mesh with the grown surface in its place: the surface order (and so the draw order) stays
	var mesh := ArrayMesh.new()
	for s: int in old.get_surface_count():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base if s == target else old.surface_get_arrays(s))
		mesh.surface_set_material(s, old.surface_get_material(s))
	row.mesh = mesh
