extends RefCounted
## Car-specific roof panel for the showroom: splits the up-facing roof triangles off the body's paint surface (LOD0) into
## their own surface with a dark satin carbon. Kagero's design sheet has a dark carbon roof between the screens; its GLB has
## a single paint surface. The earlier try with M_Carbon read silver: clearcoat 0.6 at roughness 0.2 mirrored the softboxes
## and the probe strips as a white sheet. Here the clear coat is low and rough, so the softboxes give a soft sheen only.
## shortcut: one zone per car in car space (nose +Z, y up); a car with a real roof surface in its GLB should drop its entry.

const CarMaterialsScript: Script = preload("res://vehicles/noctra_sable/car_materials.gd")
## The split follows triangle edges, so a zone must end where the body ends (a screen opening) or on a cut edge, never
## across a panel: z_min -1.35 ran the carbon down both C-pillars of the first body of 2026-12-14 as a row of teeth.
## The coupe body has the roof cut out along x +-0.50 and dark in the paint's vertex colour (build_kagero_coupe.py), so the
## zone is that panel: from the windscreen to the rear screen's header at z -1.13.
const ZONES: Dictionary = {
	"noctra_sable": {"y_min": 1.08, "z_min": -1.13, "z_max": 0.10, "x_max": 0.50, "up": 0.4},
}
const ROOF_ALBEDO: Color = Color(0.06, 0.065, 0.08)
const ROOF_ROUGHNESS: float = 0.7
const ROOF_CLEAR: float = 0.1
const ROOF_CLEAR_ROUGHNESS: float = 0.55
const ROOF_SPECULAR: float = 0.2
const CARBON_CLEAR: float = 0.15
const CARBON_CLEAR_ROUGHNESS: float = 0.45
const CARBON_SPECULAR: float = 0.4
const GLASS_SPECULAR: float = 0.12  ## a raked windscreen under a softbox: the race value turned it into a pale plate
const GLASS_ROUGHNESS: float = 0.1
## Headlamp emission in the showroom (race value 2.6, past the clip): Aurelion's lamp is one long strip across the nose and
## read as a white bar painted on the hood; it keeps a lit but unclipped strip. Others: a bright lens that still has detail.
const LAMP_CAP_DEFAULT: float = 1.5
const LAMP_CAP: Dictionary = {"bosfor_yildirim": 0.55}

static var _meshes: Dictionary = {}  ## car id -> split ArrayMesh (shared by every instance)
static var _material: StandardMaterial3D = null


## Showroom tune of one car: carbon and glass get calmer clear coat (the shared race materials mirror the softboxes and the lit
## probe floor as white sheets: Kagero's sill and the windscreens read silver), then the roof panel when the car has a zone.
static func apply(car: Node, car_id: String) -> void:
	if car == null:
		return
	_tune_surfaces(car, car_id)
	_calm_paint(car, car_id)
	if not ZONES.has(car_id):
		return
	var lod0: Node = car.get_node_or_null("LOD0")
	var body: MeshInstance3D = (lod0 if lod0 != null else car).find_child("body", true, false) as MeshInstance3D
	if body == null or not (body.mesh is ArrayMesh) or body.mesh.get_surface_count() != 1:
		return  # already split, or a body this does not know
	var keep: Material = body.get_active_material(0)
	if not _meshes.has(car_id):
		_meshes[car_id] = _split(body.mesh as ArrayMesh, ZONES[car_id])
	body.mesh = _meshes[car_id]
	if _meshes[car_id].get_surface_count() < 2:
		body.set_surface_override_material(0, keep)
		return
	body.set_surface_override_material(0, keep)
	body.set_surface_override_material(1, roof_material())


## Per-car paint calm: a tight clear-coat lobe (race value 0.04) mirrors the probe strips and the key as one washed white blob on
## a big dark-blue bonnet. A wider, weaker lobe keeps the colour and the shape of the highlight.
const PAINT_CALM: Dictionary = {"noctra_sable": {"clear": 0.3, "clear_rough": 0.22, "metallic": 0.38, "specular": 0.4}}


static func _calm_paint(car: Node, car_id: String) -> void:
	if not PAINT_CALM.has(car_id):
		return
	var c: Dictionary = PAINT_CALM[car_id]
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		for s: int in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m != null and m.resource_name == "M_Paint":
				m.clearcoat = float(c["clear"])
				m.clearcoat_roughness = float(c["clear_rough"])
				m.metallic = float(c["metallic"])
				m.metallic_specular = float(c["specular"])


static var _tuned: Dictionary = {}  ## source material -> showroom copy


static func _tune_surfaces(car: Node, car_id: String) -> void:
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null or mi.is_in_group("showroom_tuned"):
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m == null or not ["M_Carbon", "M_Glass", "M_LightFront"].has(m.resource_name):
				continue
			var key: String = "%d:%s" % [m.get_instance_id(), car_id if m.resource_name == "M_LightFront" else ""]
			if not _tuned.has(key):
				var t: StandardMaterial3D = m.duplicate() as StandardMaterial3D
				if m.resource_name == "M_LightFront":
					t.emission_energy_multiplier = float(LAMP_CAP.get(car_id, LAMP_CAP_DEFAULT))
					if LAMP_CAP.has(car_id):  # the lens itself is white-ish albedo: under the room lights it is a white bar even without emission
						t.albedo_color = t.albedo_color * 0.15
				elif m.resource_name == "M_Carbon":
					t.clearcoat = CARBON_CLEAR
					t.clearcoat_roughness = CARBON_CLEAR_ROUGHNESS
					t.roughness = maxf(t.roughness, 0.5)
					t.metallic_specular = CARBON_SPECULAR
				else:
					t.metallic_specular = GLASS_SPECULAR
					t.roughness = maxf(t.roughness, GLASS_ROUGHNESS)
				_tuned[key] = t
			mi.set_surface_override_material(s, _tuned[key])
		mi.add_to_group("showroom_tuned")


static func roof_material() -> StandardMaterial3D:
	if _material != null:
		return _material
	var m: StandardMaterial3D = CarMaterialsScript._carbon_weave(StandardMaterial3D.new())
	m.resource_name = "M_Roof"
	m.albedo_color = ROOF_ALBEDO * 2.5  # the weave picture is dark: the tint keeps a satin navy-black
	m.metallic = 0.0
	m.roughness = ROOF_ROUGHNESS
	m.metallic_specular = ROOF_SPECULAR
	m.clearcoat_enabled = true
	m.clearcoat = ROOF_CLEAR
	m.clearcoat_roughness = ROOF_CLEAR_ROUGHNESS
	_material = m
	return m


static func _split(src: ArrayMesh, z: Dictionary) -> ArrayMesh:
	var arr: Array = src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var rest := PackedInt32Array()
	var roof := PackedInt32Array()
	for i: int in range(0, idx.size(), 3):
		var a: int = idx[i]
		var b: int = idx[i + 1]
		var c: int = idx[i + 2]
		var cen: Vector3 = (v[a] + v[b] + v[c]) / 3.0
		var up: float = (n[a].y + n[b].y + n[c].y) / 3.0
		var in_roof: bool = up > float(z["up"]) and cen.y >= float(z["y_min"]) and cen.z >= float(z["z_min"]) \
			and cen.z <= float(z["z_max"]) and absf(cen.x) <= float(z["x_max"])
		var dst: PackedInt32Array = roof if in_roof else rest
		dst.append(a)
		dst.append(b)
		dst.append(c)
	var out := ArrayMesh.new()
	arr[Mesh.ARRAY_INDEX] = rest
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if roof.size() > 0:
		arr[Mesh.ARRAY_INDEX] = roof
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out
