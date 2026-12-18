class_name DolapdereDressing
extends Node3D
## Dolapdere only, after the concept frame (docs/art/refs_local/districts/06_Dolapdere.png):
##  - a car up on the two-post lift of the open bay of every hero workshop (bld_dd_f4 with hero_workshop in the layout): the game's
##    own LOD2 rival cars as static props, paint and lamps overridden (a car on a lift has its lamps off);
##  - sagging cables strung across the street from facade to facade with a row of hanging bulbs, warm-lit when the lamps are on;
##  - laundry desaturated at night: the cloth materials (track copies made by material_looks) lose most of their colour;
##  - aged walls: every wet_facade wall of the buildings is swapped for a dd_facade.gdshader copy with the same values
##    (per-building paint and age, plaster loss, rust runs, soot, posters and tags, parallax relief). One copy per source
##    material, so the draw count does not change;
##  - wall clutter (dd_clutter.glb, build_dd_clutter.py): AC units, downpipes, junction boxes and cable conduits on the
##    facades of the layout buildings, found by raycasts on their colliders, merged into one mesh per CLUTTER_CELL_M cell
##    (three materials = three draws a cell) and culled by distance.
## The bay lights themselves are layout lights (place_bay_lights.py), so they go through the track's light budget.
## Child of the track (CityBuilder): it places on its first physics frame, after the track built its colliders.

const LAYOUT_KEY: String = "layout_path"
## Open bay of bld_dd_f4 in its local frame (front +Z): centre x, the lift arms' top 1.35 m up, the posts 3.0 m in.
const LIFT_X: float = -2.42
const LIFT_Z: float = -2.8  ## 0.2 m toward the opening, so a 4.4 m car clears the back wall
const LIFT_TOP_M: float = 1.35
const CARS: Array = [  # [model, paint], one per hero workshop in layout order
	["res://assets/vehicles/kestrel_marten/kestrel_marten_lod2.glb", Color(0.36, 0.05, 0.05)],
	["res://assets/vehicles/bosfor_sahil/bosfor_sahil_lod2.glb", Color(0.55, 0.56, 0.55)],
	["res://assets/vehicles/bosfor_lale/bosfor_lale_lod2.glb", Color(0.06, 0.16, 0.11)],
]
const CAR_RANGE_M: Array[float] = [110.0, 60.0]  ## High/Medium, Low
## Cables across the street, layout s (m): by the start houses (352 to 440 in the race frame's view up the street, round 2:
## the concept's sky is crossed by wires), before and after the 1630/1650 workshops, past the 1880 one.
const CABLE_S: Array[float] = [270.0, 352.0, 395.0, 440.0, 1735.0, 1905.0, 1662.0, 1790.0, 330.0]  ## the last two stand in where a facade is missing
const CABLE_MAX: int = 7
const CABLE_H_M: Array[float] = [6.8, 5.8, 4.9]  ## anchor heights above the road centre, tried in order until both facades are hit
const CABLE_SAG_M: float = 1.3
const CABLE_REACH_M: float = 30.0
const CABLE_R_M: float = 0.045  ## reads at 40-80 m (0.022 vanished in the mip)
const CABLE_SEGS: int = 18
const BULB_STEP_M: float = 1.7
const BULB_DROP_M: float = 0.22
const BULB_COLOR := Color(1.0, 0.72, 0.38)
## Extra wires per cable: (offset along the street m, anchor height offset m, sag m).
const BUNDLE: Array[Vector3] = [Vector3(0.18, 0.25, 1.6), Vector3(-0.22, -0.15, 0.9), Vector3(0.35, 0.45, 2.1), Vector3(-0.4, 0.1, 1.3)]
## Wires along the fronts (round 2, concept 06_Dolapdere: power and phone lines sag from house to house over the shops):
## anchors found by a ray from the road every WIRE_STEP_M at WIRE_H_M up, consecutive anchors of a side strung with two
## wires, merged per WIRE_CELL_M cell (one draw a cell, the cable material).
const WIRE_STEP_M: float = 24.0
const WIRE_H_M: Array[float] = [5.6, 4.9]  ## tried in order until a facade is hit (at 6.4 the near span ran up into the timer HUD)
const WIRE_REACH_M: float = 16.0
const WIRE_OUT_M: float = 0.35  ## off the wall, toward the road
const WIRE_SAG_M: Array[float] = [1.3, 1.8]  ## 5 % of a 24 m span or more: at 0.55 they read ruler-straight
const WIRE_DROP_M: float = 0.3  ## the second wire hangs this much lower
const WIRE_MAX_SPAN_M: float = 34.0
const WIRE_SEGS: int = 8
const WIRE_CELL_M: float = 80.0
const WIRE_RANGE_M: Array[float] = [150.0, 100.0]  ## High/Medium, Low
const BUNTING_LINES: int = 2  ## the first cables also carry a chequered flag line beside them
const BUNTING_OFFSET_M: float = 1.6
const FLAG_STEP_M: float = 0.42
const FLAG_M: float = 0.34
const CLOTH_PREFIX: String = "M_Dd_Cloth"
const CLOTH_NIGHT_SAT: float = 0.25  ## share of the colour kept at night
const CLOTH_NIGHT_VAL: float = 0.8
const WORLD_MASK: int = 1
const WET_FACADE: String = "res://shaders/wet_facade.gdshader"
const DD_FACADE: String = "res://world/istanbul_dolapdere/dd_facade.gdshader"
const DECALS: String = "res://assets/world/istanbul_dolapdere/dd_decals.png"
const UNDER_BRICK: String = "res://assets/textures/cc0/red_brick_plaster_patch_02/basecolor.jpg"
const RELIEF_M: Array[float] = [0.035, 0.018]  ## parallax depth High/Medium, Low (shallow on Low: no MSAA, a deep offset shimmers)
const RELIEF_END_M: float = 50.0
const DECAL_NIGHT: float = 0.75
const WALL_NIGHT_WASH: Vector3 = Vector3(0.2, 0.17, 0.14)  ## warm-grey self light of the walls after dark (shop and bay light, the lamps)
const SHUTTER_PREFIX: String = "M_Dd_Shutter"
const SHUTTER_TILE_M: float = 5.0  ## 9 cm slats, a real roller shutter
const CLUTTER_GLB: String = "res://assets/world/istanbul_dolapdere/dd_clutter.glb"
const CLUTTER_CELL_M: float = 30.0
const CLUTTER_RANGE_M: Array[float] = [60.0, 38.0]  ## High/Medium, Low (from the cell centre)
const STOREY_M: float = 3.2
const AC_OVER_SIGN_M: float = 2.2  ## box signs hang 3.6 to 5 m up: first-floor AC units go above them
## Roofline (lane D 2026-12-08): the concept's skyline is broken by chimneys and antennas; the game's hipped roofs read as
## clean tile boxes against the sky. Istanbul kit rooftop pieces (kits/istanbul/ext, project-made) on the ridge of the
## first-row houses (bld_ddh), found by a ray down on the block's collider, merged per cell into one draw.
const ROOF_DIR: String = "res://assets/world/kits/istanbul/ext/"
const ROOF_SHADER: Shader = preload("res://world/street_fronts/street_detail.gdshader")
const COLLIDER_REACH_M: float = 1.6  ## the kit boxes stand 1.15 to 1.35 m in front of the wall
const ROOF_CELL_M: float = 60.0
const ROOF_RANGE_M: Array[float] = [230.0, 120.0]  ## High/Medium, Low: the skyline is seen far up the street
const ROOF_MIRROR_SKIP: int = 1 << 4
## Top of the street wall of each kit house (its GLB): height_m and the box collider also count roof and chimney, so AC
## units and downpipes hung in the sky over the workshops.
const WALL_TOP_M: Dictionary = {"bld_dd_f1": 5.1, "bld_dd_f2": 8.6, "bld_dd_f4": 7.4, "bld_dd_f5": 6.0, "bld_dd_g1": 17.4, "bld_dd_g2": 14.9, "bld_dd_g3": 13.6, "bld_dd_h1": 23.0, "bld_dd_h2": 20.0}
const PHOTO_ROW_KIT: String = "bld_ddh"  ## the kit houses PhotoFronts replaces on this track (its istanbul_dolapdere group)
## Open bays (art pass 2026-12-11, concept 06_Dolapdere: the lit garage bay is the district's identity; the kit bays read as
## black holes at night and as toy shelving by day): one parallax room quad (dd_bay.gdshader) in every open bay of the
## workshop blocks, hero workshops left to their lift car, plus a cold light spill on the pavement at night. Per kit block,
## local frame (front +Z): [x0, x1, top of the opening m]; the half-down shutters hide the top of their bay.
const BAYS: Dictionary = {
	"bld_dd_f1": [[-6.9, -2.63, 3.3], [-2.13, 2.13, 2.88]],
	"bld_dd_f2": [[-4.6, -0.25, 2.88], [0.25, 4.6, 3.3]],
	"bld_dd_f4": [[-4.6, -0.25, 2.88], [0.25, 4.6, 3.3]],
	"bld_dd_f5": [[-2.95, 2.6, 4.2], [3.5, 6.9, 3.9]],
}
const BAY_Z_M: float = -0.3  ## just behind the frame front, in front of the kit's own interior and LOD1 glass card
const BAY_SHADER: String = "res://world/istanbul_dolapdere/dd_bay.gdshader"
const BAY_SPILL_SHADER: String = "res://world/istanbul_dolapdere/dd_bay_spill.gdshader"
const BAY_WALL: String = "res://assets/world/garage_photo/garage_side_wall_day.jpg"
const BAY_SPILL_PAD_M: float = 0.6  ## the spill quad reaches this far past each jamb, room for the pool to fan out
const BAY_SPILL_M: float = 6.0  ## the pool reaches this far out from the opening, past the kerb barrier onto the wet road (at 3.2 m the race camera never saw it)
const BAY_RAY_UP_M: float = 3.2  ## the pool's ground ray starts this high over the block base (below it, on the climbing street, it started under the pavement)
const BAY_CELL_M: float = 60.0
const BAY_RANGE_M: Array[float] = [220.0, 160.0]  ## High/Medium, Low (from the cell centre)
## Hanging trade signs (round 2, concept 06_Dolapdere: square boards on brackets out over the pavement, TORNA FREZE KAYNAK,
## EGZOZ PERFORMANS): one on most workshop blocks, on a pier beside the bays (local x, either listed side), merged into
## the bay cell mesh (one more surface a cell). Atlas dd_blades.png, 4 x 2 boards, make_dd_blades.py, invented trades.
const BLADE_TEX: String = "res://assets/world/istanbul_dolapdere/dd_blades.png"
const BLADE_CELLS: int = 8
const BLADE_SHARE: float = 0.75
const BLADE_X: Dictionary = {"bld_dd_f1": [4.6, 6.9], "bld_dd_f2": [-4.95, 4.95], "bld_dd_f4": [-4.95, 4.95], "bld_dd_f5": [-4.9, -6.6]}
const BLADE_Y_M: Array[float] = [3.4, 4.9]  ## board bottom and top above the block base (1.5 m: at 1 m it was a blob on Low)
const BLADE_Z_M: Array[float] = [0.3, 1.75]  ## board inner and outer edge, out from the facade
const BLADE_NIGHT_GLOW: float = 0.45
## Parapets (round 3, score gap: the corrugated gable roofs of the F1 sheds drew a stair-stepped, pixel-blocky skyline over
## the near right block): a false front with a cornice and returns round the roof, top above the ridge (6.6 m), so the street
## sees one clean edge. Kit local frame (front +Z): [half width, front face z, back face z, bottom, top] m; the front clears
## the sign band (top 4.78) and the eave overhang (z 0.5). Merged per PARAPET_CELL_M cell, one draw a cell.
const PARAPET: Dictionary = {"bld_dd_f1": [7.72, 0.56, -17.5, 4.85, 7.0], "bld_dd_f5": [7.5, 0.1, -17.1, 6.0, 7.75]}  ## f5 (metalworks): hides the sawtooth roof (eave 6.0, ridge 7.5 m)
const PARAPET_T_M: float = 0.3
const CORNICE_M: Vector2 = Vector2(0.2, 0.18)  ## cornice band height, its projection past the parapet face
const PARAPET_MAT: String = "M_Concrete_Stained"
const PARAPET_SHADE: Array[float] = [0.9, 0.55]  ## day, night albedo scale: the top band stays darker than the lit shopfronts under it
const PARAPET_CELL_M: float = 60.0
const PARAPET_RANGE_M: Array[float] = [230.0, 120.0]  ## High/Medium, Low (the kit LOD2 card beyond lod1_end_low_m has no roof)
## Show workshop (round 3, concept 06_Dolapdere: a big painted board over a lit bay with a car up on the lift, seen from the
## start straight): the F1 shed right of the road at layout s 304 (DEREBOYU BAKKAL; the race frame camera is at s 295). Its open middle bay keeps
## the kit's two-post lift (posts x +-1.2, arms 1.35 m up, z -3); the bay room quad moves back behind the car.
const SHOW_ASSET: String = "bld_dd_f1"
const SHOW_AT: Vector2 = Vector2(291.669, -79.157)  ## layout x, z of that instance
const SHOW_BAY: int = 1
const SHOW_ROOM_Z: float = -4.95
const SHOW_CAR: String = "res://assets/vehicles/kestrel_gtr/kestrel_gtr_lod2.glb"
const SHOW_PAINT: Color = Color(0.035, 0.038, 0.045)  ## near-black graphite, as the concept's car on the lift (0.16 and 0.07 read as a pale shell under the bay lamp by day)
const SHOW_CAR_AT: Vector3 = Vector3(0.0, 1.35, -1.3)  ## lift arm top, centre of the car: its tail 0.8 m out of the bay (at -2.65 the race camera saw only its roof)
const SHOW_CAR_SCALE: float = 0.95  ## the LOD2 trim is 2.12 m wide, the lift posts stand 2.0 m apart
const SHOW_PARTS: Dictionary = {"M_Glass": Color(0.03, 0.035, 0.04), "M_Trim": Color(0.05, 0.05, 0.055), "M_Tire": Color(0.025, 0.025, 0.025), "M_Rim": Color(0.5, 0.5, 0.52), "M_LightRear": Color(0.35, 0.03, 0.03), "M_LightFront": Color(0.6, 0.6, 0.58)}
const SHOW_SIGN_TEX: String = "res://assets/world/istanbul_dolapdere/dd_service_sign.png"
const SHOW_SIGN: Array[float] = [-7.4, -0.1, 4.95, 6.78]  ## x0, x1, y0, y1 on the parapet face (4:1 picture): its down-street half, the race camera's side (the HUD timer and the screen edge cut a full-width board)
const SHOW_SIGN_GLOW: float = 1.5  ## night albedo scale of the unshaded board (sRGB, about 2.5x linear): the letters pass the glow threshold, the paint stays dark (0.85 read as a flat decal)
const SHOW_LIGHT_AT: Vector3 = Vector3(0.0, 2.4, -0.4)  ## under the bay lintel, in front of the car tail: lights the car and the pavement
const SHOW_LIGHT_RANGE_M: float = 5.0  ## the car, the bay floor and the pavement (the board and parapets sit on ROOF_MIRROR_SKIP, out of its cull mask)
## The road's kerb barrier (round 3: the plain wall filled the left of the day frame): its wet_facade copy goes to dd_facade in
## barrier mode (tags and flyers, rust and grime placed by its metre UVs).
const SHOW_LIGHT_ENERGY: float = 6.0
const BARRIER_MAT: String = "M_Concrete_Wall"
const BARRIER_NIGHT_WASH: Vector3 = Vector3(0.12, 0.1, 0.08)  ## the kerb wall after dark: lamp-lit enough that its tags read (at 0 a black band)

var cars: Array[Node3D] = []
var cables: int = 0
var cable_s: Array[float] = []  ## layout s of the cables that found a facade on both sides
var bulbs: int = 0
var cloth_dimmed: int = 0
var aged_walls: int = 0  ## wall surfaces now drawn with dd_facade
var aged_materials: int = 0  ## distinct dd_facade copies
var bunting_flags: int = 0
var wire_spans: int = 0  ## facade-to-facade wire spans along the street
var shutters: int = 0  ## roller-shutter surfaces now drawn with dd_facade (tags)
var clutter: Dictionary = {}  ## piece -> count placed
var clutter_cells: int = 0
var roof_pieces: Dictionary = {}  ## piece -> count placed on the roofs
var roof_cells: int = 0
var bays: int = 0  ## open bays given a lit room
var bay_cells: int = 0
var spill_hits: int = 0  ## bay pools that found the pavement (the rest lie at a fixed height)
var blades: int = 0  ## hanging trade signs on the workshop blocks
var parapets: int = 0  ## F1 sheds given a parapet
var barrier_walls: int = 0  ## road barrier surfaces drawn with dd_facade
var show_car: MeshInstance3D = null  ## the car on the lift of the show workshop (one merged draw)
var show_sign: MeshInstance3D = null
var _aged: Dictionary = {}  ## track wall material -> its dd_facade copy
var _done: bool = false


func _physics_process(_delta: float) -> void:
	if CityBuilder.build_pending(self):  # a spread build is still adding the colliders this reads
		return
	if _done:
		return
	_done = true
	set_physics_process(false)
	await _go()
	CityBuilder.helper_end(self)  # the grid waits for this (CityBuilder.helpers_idle)


func _go() -> void:
	var track: Track = get_parent() as Track
	if track == null or track.length <= 0.0:
		return
	var lay: Variant = JSON.parse_string(FileAccess.get_file_as_string(String(track.get(LAYOUT_KEY))))
	if not lay is Dictionary:
		return
	var tod: TimeOfDay = TimeOfDay.preset(String(track.get("time_of_day")), String(track.get("weather"))).for_track(track.scene_file_path)
	var low: bool = Settings.get_preset_id() == "low"
	MaterialLibrary.pave_ground(track)  # the outside of the bend at s 740 looked over bare brown ground
	await CityBuilder.helper_pause_physics(self)
	# A spread load gives frames back inside the loops and between the steps (helper_pause_physics); a plain one never suspends.
	await _age_walls(track, low, tod.is_night())
	await CityBuilder.helper_pause_physics(self)
	_lift_cars(lay, low)
	await CityBuilder.helper_pause_physics(self)
	await _bays(track, lay, low, tod.lamps_on)
	await CityBuilder.helper_pause_physics(self)
	await _parapets(track, lay, low, tod.is_night())
	await CityBuilder.helper_pause_physics(self)
	_show_workshop(track, lay, low, tod.lamps_on)
	await CityBuilder.helper_pause_physics(self)
	await _clutter(track, lay, low)
	await CityBuilder.helper_pause_physics(self)
	await _roofline(track, lay, low, tod.is_night())
	await CityBuilder.helper_pause_physics(self)
	_cables(track, lay, tod.lamps_on)
	await CityBuilder.helper_pause_physics(self)
	_facade_wires(track, low)
	await CityBuilder.helper_pause_physics(self)
	print("DolapdereDressing: cables at s %s, wire spans %d" % [str(cable_s), wire_spans])
	if tod.is_night():
		_dim_cloth(track)
		_night_palette(track)


## Night palette (lead 2026-12-08, docs/research/NFS_ASPHALT_STUDY_2026-12-08.md): one dominant colour per district.
## Dolapdere = sodium orange (lamps, shop fills, their Low pools) cut by the cold fluorescent tubes of the garage bays.
const NIGHT_LIGHT: Dictionary = {"lamp_head": Color(1.0, 0.56, 0.2), "neon_fill": Color(1.0, 0.6, 0.26), "workshop_fluor": Color(0.86, 0.95, 0.9)}  # cool green-white tube, not pure white (round 4)
const NIGHT_FLUOR_GAIN: float = 1.2  ## the bays read cold in the orange street; 1.6 burnt the left bay to a white box (lead review round 4)
const NIGHT_POOL_TINT: Color = Color(1.0, 0.56, 0.24)
const PHOTO_NIGHT_TINT: Vector3 = Vector3(0.24, 0.24, 0.25)  ## PhotoFronts NIGHT_TINT is (0.55, 0.5, 0.5)


func _night_palette(track: Track) -> void:
	for l: Node in track.get_node("Lighting").get_children():
		if l is Light3D:
			var src: String = String(l.name).rsplit("_", true, 1)[0]
			if NIGHT_LIGHT.has(src):
				(l as Light3D).light_color = NIGHT_LIGHT[src]
				if src == "workshop_fluor":
					(l as Light3D).light_energy *= NIGHT_FLUOR_GAIN
	var pools: GeometryInstance3D = track.find_child("LampPools_warm", true, false) as GeometryInstance3D
	if pools != null:
		(pools.material_override as ShaderMaterial).set_shader_parameter("tint", NIGHT_POOL_TINT)
	# the photo row's pale concrete beside a sodium lamp burnt to an orange sheet (round 2): its lit albedo comes down, the
	# picture's own lit rooms (emission) stay
	# the rows (race_scene "StreetFronts") are the track's sibling, not its child: searched from the parent
	var seen: Dictionary = {}
	var rows_root: Node = track.get_parent() if track.get_parent() != null else track
	for n: Node in rows_root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var sm: ShaderMaterial = mi.get_active_material(s) as ShaderMaterial
			if sm != null and sm.shader == PhotoFronts.FACADE_SHADER and not seen.has(sm):
				seen[sm] = true
				sm.set_shader_parameter("tint", PHOTO_NIGHT_TINT)


func _lift_cars(lay: Dictionary, low: bool) -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	var k: int = 0
	for d: Dictionary in lay["instances"]:
		if not d.get("hero_workshop", false) or k >= CARS.size():
			continue
		var path: String = String(CARS[k][0])
		var paint := StandardMaterial3D.new()
		paint.albedo_color = CARS[k][1]
		paint.metallic = 0.4
		paint.roughness = 0.35
		k += 1
		if not ResourceLoader.exists(path):
			continue
		var car: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		var p: Array = d["position"]
		var bld := Transform3D(Basis(Vector3.UP, float(d["yaw"])), Vector3(float(p[0]), float(p[1]), float(p[2])))
		var low_y: float = _lowest_body_y(car)
		car.name = "LiftCar_%d" % k
		car.transform = inv * bld * Transform3D(Basis(), Vector3(LIFT_X, LIFT_TOP_M - low_y, LIFT_Z))  # nose out of the bay
		add_child(car)
		var unlit_lamp := StandardMaterial3D.new()
		unlit_lamp.albedo_color = Color(0.18, 0.17, 0.16)
		unlit_lamp.roughness = 0.2
		for n: Node in car.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n
			if String(mi.name).begins_with("col_"):  # the collision hull ships as a visible mesh: a white shell over the body
				mi.visible = false
				continue
			mi.visibility_range_end = CAR_RANGE_M[1] if low else CAR_RANGE_M[0]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.mesh == null:
				continue
			for s: int in mi.mesh.get_surface_count():
				var m: Material = mi.get_active_material(s)
				var nm: String = m.resource_name if m != null else ""
				if nm == "M_Paint" or nm == "":  # the LOD2 outer body shell ships without a material (Godot draws it white)
					mi.set_surface_override_material(s, paint)
				elif nm == "M_LightFront" or nm == "M_LightRear":
					mi.set_surface_override_material(s, unlit_lamp)
		cars.append(car)


## Lowest point of the body (wheels left out): the sill that rests on the lift arms.
func _lowest_body_y(root: Node3D) -> float:
	var y: float = INF
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if String(mi.name).begins_with("wheel") or String(mi.name).begins_with("col_") or String(mi.get_parent().name).begins_with("wheel"):
			continue
		var xf: Transform3D = root.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else mi.transform
		var box: AABB = xf * mi.get_aabb()
		y = minf(y, box.position.y)
	return 0.2 if y == INF else y


func _cables(track: Track, lay: Dictionary, lit: bool) -> void:
	var to_line: float = track.length / float(lay["lap_length"])
	var inv: Transform3D = global_transform.affine_inverse()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var wire := StandardMaterial3D.new()
	wire.albedo_color = Color(0.035, 0.035, 0.04)
	wire.roughness = 0.75
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.07
	bulb_mesh.height = 0.16
	bulb_mesh.radial_segments = 8
	bulb_mesh.rings = 4
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.9, 0.85, 0.75) if not lit else BULB_COLOR
	glow.emission_enabled = lit
	glow.emission = BULB_COLOR
	glow.emission_energy_multiplier = 6.0
	bulb_mesh.material = glow
	for s0: float in CABLE_S:
		if cables >= CABLE_MAX:
			break
		var s: float = fposmod(s0 * to_line, track.length)
		var p: Vector3 = track.get_point_at(s)
		var t: Vector3 = track.get_tangent_at(s)
		t.y = 0.0
		t = t.normalized()
		var right: Vector3 = t.cross(Vector3.UP).normalized()
		var ends: Array[Vector3] = []
		for h: float in CABLE_H_M:
			var at: Vector3 = p + Vector3.UP * h
			ends.clear()
			for side: float in [-1.0, 1.0]:
				var q := PhysicsRayQueryParameters3D.create(at, at + right * side * CABLE_REACH_M, WORLD_MASK)
				var hit: Dictionary = space.intersect_ray(q)
				if hit.is_empty():
					break
				ends.append((hit["position"] as Vector3) - right * side * 0.05)
			if ends.size() == 2:
				break
		if ends.size() < 2:
			continue
		# one node per cable: a node spanning several would be culled by its visibility range from its far AABB centre
		var a: Vector3 = inv * ends[0]
		var b: Vector3 = inv * ends[1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev: Vector3 = a
		for i: int in range(1, CABLE_SEGS + 1):
			var u: float = float(i) / float(CABLE_SEGS)
			var cur: Vector3 = a.lerp(b, u) + Vector3.DOWN * CABLE_SAG_M * 4.0 * u * (1.0 - u)
			_rod(st, prev, cur, CABLE_R_M)
			prev = cur
		# the bundle: more wires strung from nearly the same anchors, each with its own sag (power, phone, a dead one)
		var tl: Vector3 = (inv.basis * t).normalized()
		for w: Vector3 in BUNDLE:
			var wa: Vector3 = a + tl * w.x + Vector3.UP * w.y
			var wb: Vector3 = b + tl * w.x + Vector3.UP * w.y * 0.6
			var wp: Vector3 = wa
			for i: int in range(1, CABLE_SEGS + 1):
				var u: float = float(i) / float(CABLE_SEGS)
				var wc: Vector3 = wa.lerp(wb, u) + Vector3.DOWN * w.z * 4.0 * u * (1.0 - u)
				_rod(st, wp, wc, CABLE_R_M * 0.8)
				wp = wc
		if cables < BUNTING_LINES:
			_bunting(st, a + tl * BUNTING_OFFSET_M + Vector3.DOWN * 0.4, b + tl * BUNTING_OFFSET_M + Vector3.DOWN * 0.4)
		var n_b: int = int(a.distance_to(b) / BULB_STEP_M)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bulb_mesh
		mm.instance_count = maxi(n_b - 1, 0)
		for j: int in range(1, n_b):
			var u: float = float(j) / float(n_b)
			var c: Vector3 = a.lerp(b, u) + Vector3.DOWN * (CABLE_SAG_M * 4.0 * u * (1.0 - u) + BULB_DROP_M)
			_rod(st, c + Vector3.UP * BULB_DROP_M, c, CABLE_R_M * 0.5)
			mm.set_instance_transform(j - 1, Transform3D(Basis(), c))
		bulbs += mm.instance_count
		st.generate_normals()
		var wmi := MeshInstance3D.new()
		wmi.name = "street_cable_%d" % cables
		wmi.mesh = st.commit()
		wmi.material_override = wire
		var bmi := MultiMeshInstance3D.new()
		bmi.name = "street_bulbs_%d" % cables
		bmi.multimesh = mm
		for g: GeometryInstance3D in [wmi, bmi]:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.visibility_range_end = 160.0
			add_child(g)
		if lit:  # one warm pool on the road under the cable
			var l := OmniLight3D.new()
			l.name = "string_light_dd_%d" % cables
			l.light_color = BULB_COLOR
			l.light_energy = 2.4
			l.omni_range = 10.0
			l.shadow_enabled = false
			l.position = a.lerp(b, 0.5) + Vector3.DOWN * (CABLE_SAG_M + 0.6)
			add_child(l)
		cables += 1
		cable_s.append(s0)


## Chequered flag line from a to b: a rope with square flags hanging under it, black and white in turn, both sides
## drawn (no backface cull in the merge: each flag is two triangles each way). Goes into the cable mesh (its dark material
## would make the white flags grey), so the flags get their own vertex-coloured node.
func _bunting(rope: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var sag: float = 0.7
	var prev: Vector3 = a
	for i: int in range(1, CABLE_SEGS + 1):
		var u: float = float(i) / float(CABLE_SEGS)
		var cur: Vector3 = a.lerp(b, u) + Vector3.DOWN * sag * 4.0 * u * (1.0 - u)
		_rod(rope, prev, cur, CABLE_R_M * 0.6)
		prev = cur
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = int(a.distance_to(b) / FLAG_STEP_M)
	var across: Vector3 = (b - a).normalized()
	for j: int in range(1, n):
		var u: float = float(j) / float(n)
		var top: Vector3 = a.lerp(b, u) + Vector3.DOWN * sag * 4.0 * u * (1.0 - u)
		var c: Color = Color(0.92, 0.92, 0.9) if j % 2 == 0 else Color(0.03, 0.03, 0.035)
		var h: Vector3 = across * FLAG_M * 0.5
		var p0: Vector3 = top - h
		var p1: Vector3 = top + h
		var p2: Vector3 = top + h + Vector3.DOWN * FLAG_M
		var p3: Vector3 = top - h + Vector3.DOWN * FLAG_M
		for tri: Array in [[p0, p1, p2], [p0, p2, p3], [p0, p2, p1], [p0, p3, p2]]:
			for v: Vector3 in tri:
				st.set_color(c)
				st.add_vertex(v)
	st.generate_normals()
	var flags := MeshInstance3D.new()
	flags.name = "bunting_dd_%d" % cables
	flags.mesh = st.commit()
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.roughness = 0.9
	flags.material_override = fm
	flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flags.visibility_range_end = 160.0
	add_child(flags)
	bunting_flags += n - 1


## Square rod from a to b (4 sides): a cable or a bulb drop.
func _rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var d: Vector3 = (b - a).normalized()
	var side: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var up: Vector3 = d.cross(side).normalized() * r
	var ring: Array[Vector3] = [side, up, -side, -up]
	for k: int in 4:
		var o0: Vector3 = ring[k]
		var o1: Vector3 = ring[(k + 1) % 4]
		st.add_vertex(a + o0)
		st.add_vertex(b + o0)
		st.add_vertex(b + o1)
		st.add_vertex(a + o0)
		st.add_vertex(b + o1)
		st.add_vertex(a + o1)


## Night laundry: the track copies of the cloth materials keep CLOTH_NIGHT_SAT of their colour (grey, not glowing).
func _dim_cloth(track: Track) -> void:
	var cache: Variant = track.get("_tint_cache")
	if not cache is Dictionary:
		return
	for key: String in (cache as Dictionary):
		if not key.begins_with(CLOTH_PREFIX):
			continue
		var m: Material = (cache as Dictionary)[key]
		var sm: ShaderMaterial = m as ShaderMaterial
		if sm != null:
			for p: String in ["albedo_tint", "albedo_color", "base_color"]:
				var v: Variant = sm.get_shader_parameter(p)
				if v is Color or v is Vector3:
					sm.set_shader_parameter(p, _desat(v))
		elif m is BaseMaterial3D:
			(m as BaseMaterial3D).albedo_color = _desat((m as BaseMaterial3D).albedo_color)
			(m as BaseMaterial3D).emission_enabled = false
		cloth_dimmed += 1


func _desat(v: Variant) -> Variant:
	var c: Color = Color(v.x, v.y, v.z) if v is Vector3 else v
	var g: float = (c.r * 0.299 + c.g * 0.587 + c.b * 0.114)
	var o := Color(lerpf(g, c.r, CLOTH_NIGHT_SAT), lerpf(g, c.g, CLOTH_NIGHT_SAT), lerpf(g, c.b, CLOTH_NIGHT_SAT), c.a) * CLOTH_NIGHT_VAL
	return Vector3(o.r, o.g, o.b) if v is Vector3 else Color(o.r, o.g, o.b, c.a)


func _age_walls(track: Track, low: bool, night: bool) -> void:
	var shader: Shader = load(DD_FACADE) as Shader
	var rx: RegEx = RegEx.create_from_string(r"uniform\s+\w+\s+(\w+)")
	var copies: Dictionary = {}  # source material -> dd copy
	for n: Node in track.find_children("*", "MeshInstance3D", true, false):
		await CityBuilder.helper_pause_physics(self)
		var mi: MeshInstance3D = n
		if mi.mesh == null or n == self or is_ancestor_of(n):
			continue
		for s: int in mi.mesh.get_surface_count():
			var ov: Material = mi.get_surface_override_material(s)
			var am: Material = mi.get_active_material(s)
			if ov == null and am != null and am.resource_name == BARRIER_MAT:
				ov = am  # the road's split barrier pieces (structure_*_pNN) carry it on the mesh, not as a surface override
			if ov is StandardMaterial3D and ov.resource_name.begins_with(SHUTTER_PREFIX):
				if not copies.has(ov):
					copies[ov] = _shutter_copy(ov as StandardMaterial3D, shader, night)
				mi.set_surface_override_material(s, copies[ov])
				shutters += 1
				continue
			var src: ShaderMaterial = ov as ShaderMaterial
			if src == null or src.shader == null or src.shader.resource_path != WET_FACADE:
				continue
			var barrier: bool = src.resource_name == BARRIER_MAT
			if MaterialLibrary.ROAD_VERTEX_DATA.has(src.resource_name) and not barrier:
				continue  # road walls and kerbs keep their own look
			if not copies.has(src):
				var m := ShaderMaterial.new()
				m.resource_name = src.resource_name
				m.shader = shader
				for r: RegExMatch in rx.search_all(src.shader.code):
					var v: Variant = src.get_shader_parameter(r.get_string(1))
					if v != null:
						m.set_shader_parameter(r.get_string(1), v)
				var plaster: bool = src.resource_name.begins_with("M_Plaster")
				m.set_shader_parameter("plaster_wall", 1.0 if plaster else 0.0)
				m.set_shader_parameter("under_tex", load(UNDER_BRICK))
				m.set_shader_parameter("decal_tex", load(DECALS))
				m.set_shader_parameter("decal_night", DECAL_NIGHT if night else 1.0)
				m.set_shader_parameter("night_wash", WALL_NIGHT_WASH if night else Vector3.ZERO)
				m.set_shader_parameter("relief_depth_m", RELIEF_M[1 if low else 0])
				m.set_shader_parameter("relief_end_m", RELIEF_END_M)
				if barrier:  # tags and flyers by UV, heavy age, no lit-storey wash on a kerb
					m.set_shader_parameter("barrier", 1.0)
					m.set_shader_parameter("decals", 1.0)
					m.set_shader_parameter("age_min", 0.85)
					m.set_shader_parameter("colour_variety", 0.3)
					m.set_shader_parameter("night_wash", BARRIER_NIGHT_WASH if night else Vector3.ZERO)
					m.set_shader_parameter("relief_depth_m", 0.0)
				copies[src] = m
			if mi.material_override == src:
				mi.material_override = copies[src]
			else:
				mi.set_surface_override_material(s, copies[src])
			aged_walls += 1
			barrier_walls += 1 if barrier else 0
	aged_materials = copies.size()
	_aged = copies


## A closed roller shutter: the same corrugated scan and colour as its StandardMaterial3D, turned so the slats run across,
## with spray tags on most of it and rust and grime of a shop that opens late.
func _shutter_copy(st: StandardMaterial3D, shader: Shader, night: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = st.resource_name
	m.shader = shader
	m.set_shader_parameter("albedo_tex", st.albedo_texture)
	m.set_shader_parameter("normal_tex", st.normal_texture)
	m.set_shader_parameter("roughness_tex", st.roughness_texture)
	# about 55 corrugations a tile: at 1.5 m (2.7 cm slats) they beat against the kit's 20 cm ribs into a hatched moire on High
	m.set_shader_parameter("tile_m", SHUTTER_TILE_M)
	m.set_shader_parameter("normal_strength", 0.5)
	m.set_shader_parameter("wall_gloss", 0.1)
	var c: Color = st.albedo_color
	m.set_shader_parameter("albedo_tint", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("roughness_base", st.roughness)
	m.set_shader_parameter("tex_swap", 1.0)
	m.set_shader_parameter("tags_only", 1.0)
	m.set_shader_parameter("decals", 0.85)
	m.set_shader_parameter("age_min", 0.85)
	m.set_shader_parameter("colour_variety", 0.25)
	m.set_shader_parameter("plaster_wall", 0.0)
	m.set_shader_parameter("soot", 0.4)
	m.set_shader_parameter("rust_runs", 0.5)
	m.set_shader_parameter("relief_depth_m", 0.0)
	m.set_shader_parameter("decal_tex", load(DECALS))
	m.set_shader_parameter("under_tex", load(UNDER_BRICK))
	m.set_shader_parameter("decal_night", DECAL_NIGHT if night else 1.0)
	m.set_shader_parameter("night_wash", WALL_NIGHT_WASH if night else Vector3.ZERO)
	return m


## Facade hit at local (x, h) of a building whose front is `fwd`: {} when the ray finds no wall facing the street there.
func _wall_at(space: PhysicsDirectSpaceState3D, o: Vector3, right: Vector3, fwd: Vector3, x: float, h: float) -> Dictionary:
	var from: Vector3 = o + right * x + Vector3.UP * h + fwd * 3.0
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - fwd * 5.0, WORLD_MASK))
	if hit.is_empty() or (hit["normal"] as Vector3).dot(fwd) < 0.8:
		return {}
	if absf(((hit["position"] as Vector3) - o).dot(fwd)) < COLLIDER_REACH_M:
		hit["position"] -= fwd * ((hit["position"] as Vector3) - o).dot(fwd)  # the box reaches out to the awning, the wall stands at the house origin
	return hit


func _clutter(track: Track, lay: Dictionary, low: bool) -> void:
	if not ResourceLoader.exists(CLUTTER_GLB):
		return
	var kit: Node = (load(CLUTTER_GLB) as PackedScene).instantiate()
	var pieces: Dictionary = {}
	for mi: Node in kit.find_children("*", "MeshInstance3D", true, false):
		pieces[String(mi.name)] = (mi as MeshInstance3D).mesh
	kit.free()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var to_track: Transform3D = track.global_transform
	var inv: Transform3D = global_transform.affine_inverse()
	var cells: Dictionary = {}  # Vector2i -> Array of [piece, Transform3D, sx]
	var photo_rows: bool = PhotoFronts.has_set(track.scene_file_path)
	var rng := RandomNumberGenerator.new()
	var idx: int = 0
	for d: Dictionary in lay["instances"]:
		await CityBuilder.helper_pause_physics(self)
		idx += 1
		if String(d.get("kind", "")) != "building" or (photo_rows and String(d.get("asset", "")).begins_with(PHOTO_ROW_KIT)):
			continue  # a photo row stands in front of that kit wall: its clutter would float on the picture
		rng.seed = 7919 * idx + 17
		var pa: Array = d["position"]
		var o: Vector3 = to_track * Vector3(pa[0], pa[1], pa[2])
		var basis := Basis(Vector3.UP, float(d.get("yaw", 0.0)))
		var fwd: Vector3 = (to_track.basis * basis.z).normalized()
		var right: Vector3 = Vector3.UP.cross(fwd).normalized()
		var w: float = float(d.get("width_m", 8.0))
		var hgt: float = WALL_TOP_M.get(String(d.get("asset", "")), float(d.get("height_m", 9.0)))
		var floors: int = maxi(int(hgt / STOREY_M), 1)
		var out: Array = []
		# downpipe at one corner, eave to pavement, with its shoe
		var px: float = (w * 0.5 - 0.3) * (1.0 if rng.randf() < 0.5 else -1.0)
		var lo: Dictionary = _wall_at(space, o, right, fwd, px, 1.6)
		if not lo.is_empty():
			# the layout height_m includes the roof: walk down from it to the highest wall in line with the foot of the pipe
			var top: float = -1.0
			var h: float = hgt
			while h > 3.0 and top < 0.0:
				var hi: Dictionary = _wall_at(space, o, right, fwd, px, h)
				if not hi.is_empty() and absf(((hi["position"] as Vector3) - (lo["position"] as Vector3)).dot(fwd)) < 0.25:
					top = h - 0.25
				h -= 0.5
			if top > 3.0:
				var base: Vector3 = lo["position"]
				base.y = o.y + 0.1
				out.append(["downpipe", Transform3D(Basis(right, Vector3.UP * (top - 0.4), fwd), base + Vector3.UP * 0.3)])
				out.append(["shoe", Transform3D(Basis(right, Vector3.UP, fwd), base)])
		# AC units on the upper floors, one or two a building, a few on the ground floor of the shops
		var n_ac: int = rng.randi_range(1, 2) if floors > 1 else (1 if rng.randf() < 0.4 else 0)
		for k: int in n_ac:
			var fl: int = rng.randi_range(1, maxi(floors - 1, 1)) if floors > 1 else 0
			var ax: float = rng.randf_range(-w * 0.5 + 0.7, w * 0.5 - 0.7)
			var ah: float = fl * STOREY_M + (2.3 if fl == 0 else rng.randf_range(0.5, 1.0))
			if fl == 1:  # the first upper floor is the fascia band: an AC there hid the box sign lettering
				if floors <= 2:
					continue  # a shed: above the band is its roof, the unit floated over it
				ah += AC_OVER_SIGN_M
			var hit: Dictionary = _wall_at(space, o, right, fwd, ax, ah)
			if not hit.is_empty():
				out.append(["ac_unit", Transform3D(Basis(right, Vector3.UP, fwd), hit["position"])])
		# electricity box with its conduits beside a shop
		if rng.randf() < 0.55:
			var bx: float = rng.randf_range(-w * 0.5 + 0.4, w * 0.5 - 0.4)
			var hit2: Dictionary = _wall_at(space, o, right, fwd, bx, 1.7)
			if not hit2.is_empty():
				out.append(["box", Transform3D(Basis(right, Vector3.UP, fwd), hit2["position"])])
		# a cable conduit along the facade above the shop fronts
		if rng.randf() < 0.7:
			var ch: float = rng.randf_range(3.6, 4.3)
			var l: Dictionary = _wall_at(space, o, right, fwd, -w * 0.5 + 0.2, ch)
			var r: Dictionary = _wall_at(space, o, right, fwd, w * 0.5 - 0.2, ch)
			if not l.is_empty() and not r.is_empty() and absf(((r["position"] as Vector3) - (l["position"] as Vector3)).dot(fwd)) < 0.1:
				var span: float = (l["position"] as Vector3).distance_to(r["position"])
				out.append(["conduit", Transform3D(Basis(right * span, Vector3.UP, fwd), l["position"])])
		for e: Array in out:
			var xf: Transform3D = inv * (e[1] as Transform3D)
			var key := Vector2i(floori(xf.origin.x / CLUTTER_CELL_M), floori(xf.origin.z / CLUTTER_CELL_M))
			if not cells.has(key):
				cells[key] = []
			(cells[key] as Array).append([e[0], xf])
			clutter[e[0]] = int(clutter.get(e[0], 0)) + 1
	var rng_m: float = CLUTTER_RANGE_M[1 if low else 0]
	for key: Vector2i in cells:
		await CityBuilder.helper_pause_physics(self)
		var by_mat: Dictionary = {}  # material name -> SurfaceTool
		for e: Array in cells[key]:
			var mesh: Mesh = pieces.get(e[0])
			if mesh == null:
				continue
			for s: int in mesh.get_surface_count():
				var mn: String = mesh.surface_get_material(s).resource_name if mesh.surface_get_material(s) != null else ""
				if not by_mat.has(mn):
					var st0 := SurfaceTool.new()
					st0.begin(Mesh.PRIMITIVE_TRIANGLES)
					by_mat[mn] = st0
				(by_mat[mn] as SurfaceTool).append_from(mesh, s, e[1])
		var am := ArrayMesh.new()
		for mn: String in by_mat:
			(by_mat[mn] as SurfaceTool).commit(am)
			if MaterialLibrary.is_bound(mn):  # an unknown name would count as unbound (magenta) in the library report
				# the track's copy, so its material_looks apply (M_Apt_AC is dimmed in Dolapdere)
				am.surface_set_material(am.get_surface_count() - 1, track.call("_track_material", mn, "") as Material)
		var cmi := MeshInstance3D.new()
		cmi.name = "dd_clutter_%d_%d" % [key.x, key.y]
		cmi.mesh = am
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cmi.visibility_range_end = rng_m
		cmi.visibility_range_end_margin = 4.0
		cmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(cmi)
		clutter_cells += 1


func _roofline(track: Track, lay: Dictionary, low: bool, night: bool) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var to_track: Transform3D = track.global_transform
	var inv: Transform3D = global_transform.affine_inverse()
	var cells: Dictionary = {}  # Vector2i -> Array of [piece, Transform3D]
	var photo_rows: bool = PhotoFronts.has_set(track.scene_file_path)
	var rng := RandomNumberGenerator.new()
	var idx: int = 0
	for d: Dictionary in lay["instances"]:
		await CityBuilder.helper_pause_physics(self)
		idx += 1
		if String(d.get("kind", "")) != "building" or float(d.get("height_m", 0.0)) < 8.0:
			continue
		if photo_rows and String(d.get("asset", "")).begins_with(PHOTO_ROW_KIT):
			continue  # the photo row has a flat roof lower than the kit ridge: a chimney there floats
		rng.seed = 104729 * idx + 3
		var pa: Array = d["position"]
		var o: Vector3 = to_track * Vector3(pa[0], pa[1], pa[2])
		var fwd: Vector3 = (to_track.basis * Basis(Vector3.UP, float(d.get("yaw", 0.0))).z).normalized()
		var right: Vector3 = Vector3.UP.cross(fwd).normalized()
		var face := Basis(right, Vector3.UP, fwd)
		var w: float = float(d.get("width_m", 8.0))
		var dp: float = float(d.get("depth_m", 10.0))
		var top: float = o.y + float(d["height_m"]) + 6.0
		var pitched: bool = String(d.get("asset", "")).begins_with("bld_ddh")
		var out: Array = []
		if pitched:
			# hipped tile roofs: a chimney or two and an antenna on the ridge line
			for k: int in rng.randi_range(1, 2):
				out.append(["ist_chimney_a" if rng.randf() < 0.5 else "ist_chimney_b", rng.randf_range(-w * 0.25, w * 0.25), dp * rng.randf_range(0.4, 0.6), rng.randf_range(0.0, TAU)])
			if rng.randf() < 0.6:
				out.append(["ist_antenna", rng.randf_range(-w * 0.2, w * 0.2), dp * 0.5, rng.randf_range(0.0, TAU)])
		else:
			# flat workshop blocks: their collider box stands above the parapet (stair houses, the bounding box), so a
			# piece on it floats in the sky (lane D round 1): left bare until the kit carries roof anchors
			continue
		for e: Array in out:
			var at: Vector3 = o + right * float(e[1]) - fwd * float(e[2])
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, top, at.z), Vector3(at.x, o.y + 4.0, at.z), WORLD_MASK))
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.5:
				continue
			var xf: Transform3D = inv * Transform3D(face.rotated(Vector3.UP, float(e[3])), Vector3(at.x, (hit["position"] as Vector3).y - 0.05, at.z))
			var key := Vector2i(floori(xf.origin.x / ROOF_CELL_M), floori(xf.origin.z / ROOF_CELL_M))
			if not cells.has(key):
				cells[key] = []
			(cells[key] as Array).append([e[0], xf])
			roof_pieces[e[0]] = int(roof_pieces.get(e[0], 0)) + 1
	var mat := ShaderMaterial.new()
	mat.shader = ROOF_SHADER
	mat.set_shader_parameter("night", 1.0 if night else 0.0)
	var meshes: Dictionary = {}
	for key: Vector2i in cells:
		await CityBuilder.helper_pause_physics(self)
		var centre := Vector3((float(key.x) + 0.5) * ROOF_CELL_M, 0.0, (float(key.y) + 0.5) * ROOF_CELL_M)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e: Array in cells[key]:
			if not meshes.has(e[0]):
				meshes[e[0]] = StreetDetail._mesh_of(ROOF_DIR + String(e[0]) + ".glb")
			if meshes[e[0]] == null:
				continue
			var xf: Transform3D = e[1]
			StreetDetail._append(st, meshes[e[0]], Transform3D(xf.basis, xf.origin - centre))
		st.set_material(mat)
		var mesh: ArrayMesh = st.commit()
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "dd_roof_%d_%d" % [key.x, key.y]
		mi.mesh = mesh
		mi.layers = ROOF_MIRROR_SKIP
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = ROOF_RANGE_M[1 if low else 0]
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
		mi.position = centre
		roof_cells += 1


## A room in every open workshop bay (BAYS), merged per BAY_CELL_M cell: one surface for the rooms, one for the night spill.
func _bays(track: Track, lay: Dictionary, low: bool, lit: bool) -> void:
	var to_track: Transform3D = track.global_transform
	var inv: Transform3D = global_transform.affine_inverse()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var cells: Dictionary = {}  # Vector2i -> [room SurfaceTool, spill SurfaceTool, centre, blade-sign SurfaceTool, signs in it]
	for d: Dictionary in lay["instances"]:
		await CityBuilder.helper_pause_physics(self)
		var asset: String = String(d.get("asset", ""))
		if String(d.get("kind", "")) != "building" or not BAYS.has(asset) or d.get("hero_workshop", false):
			continue
		var pa: Array = d["position"]
		var xf: Transform3D = inv * to_track * Transform3D(Basis(Vector3.UP, float(d.get("yaw", 0.0))), Vector3(pa[0], pa[1], pa[2]))
		var key := Vector2i(floori(xf.origin.x / BAY_CELL_M), floori(xf.origin.z / BAY_CELL_M))
		if not cells.has(key):
			var centre := Vector3((float(key.x) + 0.5) * BAY_CELL_M, xf.origin.y, (float(key.y) + 0.5) * BAY_CELL_M)
			var a := SurfaceTool.new()
			var b := SurfaceTool.new()
			var g := SurfaceTool.new()
			a.begin(Mesh.PRIMITIVE_TRIANGLES)
			b.begin(Mesh.PRIMITIVE_TRIANGLES)
			g.begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[key] = [a, b, centre, g, 0]
		var c: Array = cells[key]
		var local: Transform3D = Transform3D(Basis(), -(c[2] as Vector3)) * xf
		var world: Transform3D = global_transform * xf
		var show_bld: bool = _is_show(asset, pa)
		for bi: int in (BAYS[asset] as Array).size():
			var bay: Array = BAYS[asset][bi]
			var x0: float = bay[0]
			var x1: float = bay[1]
			var top: float = bay[2]
			var bz: float = SHOW_ROOM_Z if show_bld and bi == SHOW_BAY else BAY_Z_M  # the show bay's room stands behind its lift car
			# seed in COLOR.g: each bay its own crop of the wall picture, every other one mirrored (dd_bay.gdshader)
			_quad(c[0], local, [Vector3(x0, 0.0, bz), Vector3(x1, 0.0, bz), Vector3(x1, top, bz), Vector3(x0, top, bz)], Vector2(x1 - x0, top), 1.0, fmod(float(bays) * 0.618034, 1.0))
			# the pavement in front stands above the block's base (and the street climbs): cast from well above it
			var from: Vector3 = world * Vector3((x0 + x1) * 0.5, BAY_RAY_UP_M, 1.6)  # on the pavement, short of the kerb barrier
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (BAY_RAY_UP_M + 3.0), WORLD_MASK))
			var y: float = (world.affine_inverse() * (hit["position"] as Vector3)).y + 0.04 if not hit.is_empty() else 0.2
			spill_hits += 0 if hit.is_empty() else 1
			# padded quad: the pool fans out past the jambs as it leaves the bay (dd_bay_spill.gdshader, UV2 = bay, quad width)
			_quad(c[1], local, [Vector3(x0 - BAY_SPILL_PAD_M, y, 0.0), Vector3(x1 + BAY_SPILL_PAD_M, y, 0.0), Vector3(x1 + BAY_SPILL_PAD_M, y, BAY_SPILL_M), Vector3(x0 - BAY_SPILL_PAD_M, y, BAY_SPILL_M)], Vector2(x1 - x0, x1 - x0 + 2.0 * BAY_SPILL_PAD_M))
			bays += 1
		# a hanging trade sign on most workshops, seeded by position so a block keeps its sign
		var bh: float = fposmod(sin(float(pa[0]) * 12.9898 + float(pa[2]) * 78.233) * 43758.5453, 1.0)
		if bh < BLADE_SHARE:
			var xs: Array = BLADE_X[asset]
			_blade(c[3], local, float(xs[int(bh * 97.0) % xs.size()]), int(bh * 131.0) % BLADE_CELLS)
			c[4] = int(c[4]) + 1
			blades += 1
	var room := ShaderMaterial.new()
	room.shader = load(BAY_SHADER) as Shader
	room.set_shader_parameter("wall_tex", load(BAY_WALL))
	room.set_shader_parameter("night", 1.0 if lit else 0.0)
	room.set_shader_parameter("tube_tint", NIGHT_LIGHT["workshop_fluor"])
	var spill := ShaderMaterial.new()
	spill.shader = load(BAY_SPILL_SHADER) as Shader
	spill.set_shader_parameter("tint", NIGHT_LIGHT["workshop_fluor"])
	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_texture = load(BLADE_TEX) as Texture2D
	blade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	blade_mat.roughness = 0.7
	blade_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if lit:  # the lettering reads after dark: a weak glow of the picture, not a neon box
		blade_mat.emission_enabled = true
		blade_mat.emission_texture = blade_mat.albedo_texture
		blade_mat.emission_energy_multiplier = BLADE_NIGHT_GLOW
	for key: Vector2i in cells:
		await CityBuilder.helper_pause_physics(self)
		var c: Array = cells[key]
		var am := ArrayMesh.new()
		(c[0] as SurfaceTool).set_material(room)
		(c[0] as SurfaceTool).commit(am)
		if lit:  # the spill only exists at night
			(c[1] as SurfaceTool).set_material(spill)
			(c[1] as SurfaceTool).commit(am)
		if int(c[4]) > 0:
			(c[3] as SurfaceTool).set_material(blade_mat)
			(c[3] as SurfaceTool).commit(am)
		var mi := MeshInstance3D.new()
		mi.name = "dd_bays_%d_%d" % [key.x, key.y]
		mi.mesh = am
		mi.position = c[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = BAY_RANGE_M[1 if low else 0]
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)
		bay_cells += 1
	print("DolapdereDressing: bays=%d cells=%d pool_hits=%d blades=%d" % [bays, bay_cells, spill_hits, blades])


## Quad p0..p3 (counter-clockwise from bottom-left, seen from the street) in `xf` space; UV 0..1 over it, UV2 = size_m.
func _quad(st: SurfaceTool, xf: Transform3D, p: Array, size_m: Vector2, shade: float = 1.0, seed_g: float = 1.0) -> void:
	var uv: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var nrm: Vector3 = (xf.basis * ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[3] as Vector3) - (p[0] as Vector3))).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(nrm)
		st.set_color(Color(shade, seed_g, shade))
		st.set_uv(uv[i])
		st.set_uv2(size_m)
		st.add_vertex(xf * (p[i] as Vector3))


## Hanging board at local x of a block (front +Z), atlas cell `cell`: two faces 6 cm apart, each with its lettering the
## right way round from its side, and a flat bracket arm over it. Into `st` in the cell's frame `xf`.
func _blade(st: SurfaceTool, xf: Transform3D, x: float, cell: int) -> void:
	var u0: float = float(cell % 4) * 0.25
	var v0: float = floorf(float(cell) / 4.0) * 0.5
	var y0: float = BLADE_Y_M[0]
	var y1: float = BLADE_Y_M[1]
	var zi: float = BLADE_Z_M[0]
	var zo: float = BLADE_Z_M[1]
	for side: float in [1.0, -1.0]:
		var px: float = x + 0.03 * side
		# seen from +x the viewer's right is -z: the lettering starts at the outer edge; mirrored for the other face
		var ul: float = u0 if side > 0.0 else u0 + 0.25
		var ur: float = u0 + 0.25 if side > 0.0 else u0
		var p: Array[Vector3] = [Vector3(px, y0, zo), Vector3(px, y0, zi), Vector3(px, y1, zi), Vector3(px, y1, zo)]
		var uv: Array[Vector2] = [Vector2(ul, v0 + 0.5), Vector2(ur, v0 + 0.5), Vector2(ur, v0), Vector2(ul, v0)]
		var nrm: Vector3 = (xf.basis * Vector3(side, 0.0, 0.0)).normalized()
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.set_uv(uv[i])
			st.add_vertex(xf * p[i])
	# bracket: a dark strip from the wall to past the board, 5 cm over it (a corner texel of the board frame)
	var dark := Vector2(u0 + 0.004, v0 + 0.004)
	var up: Vector3 = (xf.basis * Vector3.UP).normalized()
	var b: Array[Vector3] = [Vector3(x, y1 + 0.03, 0.0), Vector3(x, y1 + 0.03, zo + 0.08), Vector3(x, y1 + 0.09, zo + 0.08), Vector3(x, y1 + 0.09, 0.0)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(up)
		st.set_uv(dark)
		st.add_vertex(xf * b[i])


func _facade_wires(track: Track, low: bool) -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var cells: Dictionary = {}  # Vector2i -> SurfaceTool
	var last: Array = [null, null]  # previous anchor per side (local), or null after a gap
	var n: int = int(track.length / WIRE_STEP_M)
	for i: int in n + 1:
		var sd: float = fposmod(float(i) * WIRE_STEP_M, track.length)
		var p: Vector3 = track.get_point_at(sd)
		var t: Vector3 = track.get_tangent_at(sd)
		t.y = 0.0
		var right: Vector3 = t.normalized().cross(Vector3.UP).normalized()
		for k: int in 2:
			var side: float = -1.0 if k == 0 else 1.0
			var hit: Dictionary = {}
			for h: float in WIRE_H_M:
				var at: Vector3 = p + Vector3.UP * h
				hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + right * side * WIRE_REACH_M, WORLD_MASK))
				if not hit.is_empty():
					break
			if hit.is_empty():
				last[k] = null
				continue
			var a: Vector3 = inv * ((hit["position"] as Vector3) - right * side * WIRE_OUT_M)
			if last[k] != null and (last[k] as Vector3).distance_to(a) < WIRE_MAX_SPAN_M:
				var b: Vector3 = last[k]
				var mid: Vector3 = (a + b) * 0.5
				var key := Vector2i(floori(mid.x / WIRE_CELL_M), floori(mid.z / WIRE_CELL_M))
				if not cells.has(key):
					var st0 := SurfaceTool.new()
					st0.begin(Mesh.PRIMITIVE_TRIANGLES)
					cells[key] = st0
				var st: SurfaceTool = cells[key]
				for w: int in WIRE_SAG_M.size():
					var off: Vector3 = Vector3.DOWN * WIRE_DROP_M * float(w)
					var prev: Vector3 = b + off
					for j: int in range(1, WIRE_SEGS + 1):
						var u: float = float(j) / float(WIRE_SEGS)
						var cur: Vector3 = b.lerp(a, u) + off + Vector3.DOWN * WIRE_SAG_M[w] * 4.0 * u * (1.0 - u)
						_rod(st, prev, cur, CABLE_R_M * 0.7)
						prev = cur
				wire_spans += 1
			last[k] = a
	var wire := StandardMaterial3D.new()
	wire.albedo_color = Color(0.035, 0.035, 0.04)
	wire.roughness = 0.75
	for key: Vector2i in cells:
		var st: SurfaceTool = cells[key]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "dd_wires_%d_%d" % [key.x, key.y]
		mi.mesh = st.commit()
		mi.material_override = wire
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = WIRE_RANGE_M[1 if low else 0]
		add_child(mi)


func _is_show(asset: String, pa: Array) -> bool:
	return asset == SHOW_ASSET and Vector2(float(pa[0]), float(pa[2])).distance_to(SHOW_AT) < 1.0


## Parapets with a cornice round the roofs of the PARAPET sheds, merged per cell into one draw with the aged wall material.
func _parapets(track: Track, lay: Dictionary, low: bool, night: bool) -> void:
	var src: Material = track.call("_track_material", PARAPET_MAT, "") as Material
	var aged: Material = _aged.get(src, src)
	var mat: Material = aged.duplicate() if aged != null else null
	var sm: ShaderMaterial = mat as ShaderMaterial
	if sm != null:  # matte, dark top band: the wall gloss mirrored the night sky as pale-blue stripes along the cornice
		for k: String in ["wall_gloss", "streak_gloss", "wet_gloss", "decals"]:
			sm.set_shader_parameter(k, 0.0)
		sm.set_shader_parameter("night_wash", Vector3.ZERO)
		var tint: Variant = sm.get_shader_parameter("albedo_tint")
		var t3: Vector3 = Vector3.ONE
		if tint is Color:
			t3 = Vector3(tint.r, tint.g, tint.b)
		elif tint is Vector3:
			t3 = tint
		sm.set_shader_parameter("albedo_tint", t3 * PARAPET_SHADE[1 if night else 0])
	var to_track: Transform3D = track.global_transform
	var inv: Transform3D = global_transform.affine_inverse()
	var cells: Dictionary = {}  # Vector2i -> [SurfaceTool, centre]
	for d: Dictionary in lay["instances"]:
		await CityBuilder.helper_pause_physics(self)
		var asset: String = String(d.get("asset", ""))
		if String(d.get("kind", "")) != "building" or not PARAPET.has(asset):
			continue
		var pa: Array = d["position"]
		var xf: Transform3D = inv * to_track * Transform3D(Basis(Vector3.UP, float(d.get("yaw", 0.0))), Vector3(pa[0], pa[1], pa[2]))
		var key := Vector2i(floori(xf.origin.x / PARAPET_CELL_M), floori(xf.origin.z / PARAPET_CELL_M))
		if not cells.has(key):
			var st0 := SurfaceTool.new()
			st0.begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[key] = [st0, Vector3((float(key.x) + 0.5) * PARAPET_CELL_M, xf.origin.y, (float(key.y) + 0.5) * PARAPET_CELL_M)]
		var c: Array = cells[key]
		var local: Transform3D = Transform3D(Basis(), -(c[1] as Vector3)) * xf
		var p: Array = PARAPET[asset]
		var w: float = p[0]
		var zf: float = p[1]
		var zb: float = p[2]
		var y0: float = p[3]
		var y1: float = p[4]
		var t: float = PARAPET_T_M
		var st: SurfaceTool = c[0]
		_box(st, local, Vector3(-w, y0, zf - t), Vector3(w, y1, zf))  # front
		_box(st, local, Vector3(-w, y0, zb), Vector3(w, y1, zb + t))  # back
		_box(st, local, Vector3(-w, y0, zb + t), Vector3(-w + t, y1, zf - t))  # sides
		_box(st, local, Vector3(w - t, y0, zb + t), Vector3(w, y1, zf - t))
		_box(st, local, Vector3(-w - CORNICE_M.y, y1 - CORNICE_M.x, zf - t), Vector3(w + CORNICE_M.y, y1, zf + CORNICE_M.y))  # cornice
		parapets += 1
	for key: Vector2i in cells:
		await CityBuilder.helper_pause_physics(self)
		var c: Array = cells[key]
		var mi := MeshInstance3D.new()
		mi.name = "dd_parapets_%d_%d" % [key.x, key.y]
		mi.mesh = (c[0] as SurfaceTool).commit()
		mi.material_override = mat
		mi.position = c[1]
		mi.layers = ROOF_MIRROR_SKIP  # out of the High wet-road mirror: there a near parapet drew a cream wedge over the road
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = PARAPET_RANGE_M[1 if low else 0]
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi)


## Axis box lo..hi in `xf` space into st: six faces, outward normals, UV in metres (dd_facade projects its own).
func _box(st: SurfaceTool, xf: Transform3D, lo: Vector3, hi: Vector3) -> void:
	var faces: Array = [
		[Vector3(0, 0, 1), [Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]],
		[Vector3(0, 0, -1), [Vector3(hi.x, lo.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z)]],
		[Vector3(1, 0, 0), [Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z)]],
		[Vector3(-1, 0, 0), [Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z)]],
		[Vector3(0, 1, 0), [Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z)]],
		[Vector3(0, -1, 0), [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z)]],
	]
	for f: Array in faces:
		var q: Array = f[1]
		var nrm: Vector3 = (xf.basis * (f[0] as Vector3)).normalized()
		var u: Vector3 = (q[1] as Vector3) - (q[0] as Vector3)
		var v: Vector3 = (q[3] as Vector3) - (q[0] as Vector3)
		var uv: Array[Vector2] = [Vector2.ZERO, Vector2(u.length(), 0.0), Vector2(u.length(), v.length()), Vector2(0.0, v.length())]
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(nrm)
			st.set_color(Color.WHITE)
			st.set_uv(uv[i] * 0.5)
			st.add_vertex(xf * (q[i] as Vector3))


## The show workshop: its car on the kit lift (merged into one vertex-coloured draw), the painted board on its parapet, and
## at night one cool tube light in the bay (Mobile shades lights per object: no extra draw).
func _show_workshop(track: Track, lay: Dictionary, low: bool, lit: bool) -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	for d: Dictionary in lay["instances"]:
		var pa: Array = d["position"]
		if String(d.get("kind", "")) != "building" or not _is_show(String(d.get("asset", "")), pa):
			continue
		var bld: Transform3D = inv * track.global_transform * Transform3D(Basis(Vector3.UP, float(d.get("yaw", 0.0))), Vector3(pa[0], pa[1], pa[2]))
		if ResourceLoader.exists(SHOW_CAR):
			var mesh: ArrayMesh = _merged_car(SHOW_CAR)
			if mesh != null:
				var car := MeshInstance3D.new()
				car.name = "ShowLiftCar"
				car.mesh = mesh
				var paint := StandardMaterial3D.new()
				paint.vertex_color_use_as_albedo = true
				paint.metallic = 0.0  # at 0.45 the graphite mirrored the sky: a white shell by day
				paint.metallic_specular = 0.2  # the roof is seen edge-on from the race camera: full Fresnel turned it sky-pale
				paint.roughness = 0.4
				car.material_override = paint
				var lo: float = mesh.get_aabb().position.y  # wheels hang below the sill; the sill is what rests on the arms
				var sill: float = float(mesh.get_meta(&"sill_y", lo))
				var s: float = SHOW_CAR_SCALE
				# rear out: the concept's car shows its tail over the pavement
				car.transform = bld * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(s, s, s)), SHOW_CAR_AT - Vector3(0.0, (sill if is_finite(sill) and sill > lo else lo) * s, 0.0))
				car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				car.visibility_range_end = CAR_RANGE_M[1 if low else 0]
				add_child(car)
				show_car = car
		if ResourceLoader.exists(SHOW_SIGN_TEX):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var z: float = float(PARAPET[SHOW_ASSET][1]) + 0.03
			_quad(st, Transform3D(), [Vector3(SHOW_SIGN[0], SHOW_SIGN[2], z), Vector3(SHOW_SIGN[1], SHOW_SIGN[2], z), Vector3(SHOW_SIGN[1], SHOW_SIGN[3], z), Vector3(SHOW_SIGN[0], SHOW_SIGN[3], z)], Vector2.ONE)
			var sm := StandardMaterial3D.new()
			sm.albedo_texture = load(SHOW_SIGN_TEX) as Texture2D
			sm.roughness = 0.9
			sm.albedo_color = Color(0.55, 0.52, 0.5)  # a dark painted board: at full albedo the lamp and moon washed it pale blue-grey
			sm.uv1_scale = Vector3(1.0, -1.0, 1.0)  # _quad's v runs up; the picture's rows run down
			sm.uv1_offset = Vector3(0.0, 1.0, 0.0)
			sm.cull_mode = BaseMaterial3D.CULL_DISABLED  # _quad winds counter-clockwise from the street
			sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if lit:  # lit board, unshaded (the cold bay lights washed a shaded board pale blue), above 1 so the letters bloom
				sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sm.albedo_color = Color(SHOW_SIGN_GLOW, SHOW_SIGN_GLOW, SHOW_SIGN_GLOW)
			var board := MeshInstance3D.new()
			board.name = "ShowSign"
			board.mesh = st.commit()
			board.material_override = sm
			board.transform = bld
			board.layers = ROOF_MIRROR_SKIP  # out of the wet-road mirror and of the bay light's cull mask
			board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			board.visibility_range_end = BAY_RANGE_M[1 if low else 0]
			add_child(board)
			show_sign = board
		if lit:
			var l := OmniLight3D.new()
			l.name = "show_bay_fluor"
			l.light_color = NIGHT_LIGHT["workshop_fluor"]
			l.light_energy = SHOW_LIGHT_ENERGY
			l.omni_range = SHOW_LIGHT_RANGE_M
			l.light_cull_mask = 0xFFFFF & ~ROOF_MIRROR_SKIP  # the board and parapet above stay lit by their own glow only
			l.shadow_enabled = false
			l.transform = bld * Transform3D(Basis(), SHOW_LIGHT_AT)
			add_child(l)
		print("DolapdereDressing: show workshop at %s car=%s board=%s parapets=%d barrier=%d" % [str((global_transform * bld).origin), str(show_car != null), str(show_sign != null), parapets, barrier_walls])
		return


## One surface of a car scene's visible meshes (collision hull left out), each part in its SHOW_PARTS colour (paint for the
## rest), for a single vertex-coloured draw.
func _merged_car(path: String) -> ArrayMesh:
	var root: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var sill: float = INF  # lowest painted vertex
	for n: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null or String(mi.name).begins_with("col_"):
			continue
		var xf: Transform3D = mi.transform
		var up: Node = mi.get_parent()
		while up != root and up is Node3D:
			xf = (up as Node3D).transform * xf
			up = up.get_parent()
		for s: int in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var m: Material = mi.mesh.surface_get_material(s)
			var c: Color = SHOW_PARTS.get(m.resource_name if m != null else "", SHOW_PAINT)
			var base: int = verts.size()
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			for i: int in v.size():
				verts.append(xf * v[i])
				if c == SHOW_PAINT:
					sill = minf(sill, verts[verts.size() - 1].y)
				norms.append((xf.basis * nr[i]).normalized() if i < nr.size() else Vector3.UP)
				cols.append(c)
			if arr[Mesh.ARRAY_INDEX] == null:
				for i: int in v.size():
					idx.append(base + i)
			else:
				for k: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
					idx.append(base + k)
	root.free()
	if verts.is_empty():
		return null
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if is_finite(sill):
		am.set_meta(&"sill_y", sill)
	return am

