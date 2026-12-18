extends "res://tests/test_case.gd"
## Shared car materials: procedural maps load (five of them with mipmaps, by their .import text), paint finishes differ
## as set, glass/rim/tyre/trim properties are set, every surface still gets exactly one material (no extra draw calls),
## the default rim is the player's default silver, the textured materials seen at grazing angles ask for anisotropic
## filtering, and a rear lamp without UVs is LED rows on a modern car and a plain glow on a vintage one.

const SCENE: String = "res://vehicles/noctra_sable/noctra_sable.tscn"
const MAPS: PackedStringArray = [
	"car_flake_normal.png", "car_flake_roughness.png", "car_rubber_roughness.png",
	"car_brushed_roughness.png", "car_grain_normal.png", "car_carbon_weave.png", "car_carbon_normal.png",
]
const PROPS: PackedStringArray = [
	"anisotropy_enabled", "anisotropy", "rim_enabled", "rim", "rim_tint", "normal_texture", "roughness_texture",
	"clearcoat_enabled", "texture_filter", "emission_texture", "emission_operator", "uv1_triplanar", "uv1_world_triplanar",
	"uv1_triplanar_sharpness",
]
const SHARED_DIR: String = "res://assets/vehicles/shared/"
## Tiled maps that shimmered without mipmaps (interior grain at 6 repeats per metre, paint flake at 48 on a car with UVs).
const MIPMAPPED: PackedStringArray = [
	"car_flake_normal.png", "car_flake_roughness.png", "car_grain_normal.png", "car_brushed_roughness.png", "car_rubber_roughness.png",
]
const ANISO: int = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
const GRAZING_KINDS: PackedStringArray = ["tyre picture", "carbon weave", "tail atlas", "number plate", "interior"]
const LED_CAR: String = "res://vehicles/bosfor_vali/bosfor_vali.tscn"  ## a modern car whose rear lamps carry no UVs
const BULB_CAR: String = "res://vehicles/bosfor_galata/bosfor_galata.tscn"  ## a vintage car: no UVs either, bulb lamps
const OFF_CATALOG_CAR: String = "res://vehicles/bosfor_atmaca/atmaca_stock.tscn"  ## the pursuit police sedan: no UVs, not in the catalog
const LED_MEAN_TOL: float = 0.01  ## the LED map's mean is 1: a lamp emits what the uniform lamp did


func _car(scene: String = SCENE) -> CarLod:
	# Not added to the tree: apply() only needs the nodes, so the test stays fast and does not run _ready.
	var packed: PackedScene = load(scene) as PackedScene
	return packed.instantiate() as CarLod


func _material(root: Node, nm: String) -> StandardMaterial3D:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m != null and m.resource_name == nm:
				return m
	return null


func _surfaces(root: Node) -> Array[int]:
	# [known surfaces, of those with an engine override]: the counts must match after apply, or a part lost its material.
	var total: int = 0
	var overridden: int = 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var src: StandardMaterial3D = mi.mesh.surface_get_material(s) as StandardMaterial3D
			if src == null or not CarMaterials.KNOWN.has(src.resource_name):
				continue
			total += 1
			if mi.get_surface_override_material(s) != null:
				overridden += 1
	return [total, overridden]


func test_procedural_maps_load() -> void:
	for f: String in MAPS:
		var t: Texture2D = load("res://assets/vehicles/shared/" + f) as Texture2D
		check(t != null, "map missing or not imported: %s" % f)
		if t != null:
			check(t.get_width() >= 256 and t.get_width() == t.get_height(), "map %s is not square 256+" % f)


func test_engine_properties_exist() -> void:
	# Godot renames these between versions. Fail here with the name, not in a silent no-op.
	for p: String in PROPS:
		check(_has_prop(StandardMaterial3D.new(), p), "StandardMaterial3D has no property %s" % p)


func _has_prop(obj: Object, p: String) -> bool:
	for d: Dictionary in obj.get_property_list():
		if d["name"] == p:
			return true
	return false


func test_finishes_differ_and_keep_material_count() -> void:
	var car: CarLod = _car()
	var before: Array[int] = _surfaces(car)
	CarMaterials.apply(car, CarMaterials.DEFAULT_PAINT, CarMaterials.FINISH_SOLID)
	var solid: StandardMaterial3D = _material(car, "M_Paint")
	check(solid != null and solid.metallic == 0.0, "solid finish is not non-metallic")
	check(solid != null and not solid.rim_enabled, "solid finish has the pearl sheen")
	check(solid != null and is_equal_approx(solid.normal_scale, CarMaterials.PAINT_PEEL_SCALE), "solid finish normal is not orange peel only")
	CarMaterials.apply(car, CarMaterials.DEFAULT_PAINT, CarMaterials.FINISH_PEARL)
	var pearl: StandardMaterial3D = _material(car, "M_Paint")
	check(pearl != null and pearl.rim_enabled and is_equal_approx(pearl.metallic, CarMaterials.PAINT_PEARL_METALLIC), "pearl finish: rim %s metallic %s" % [pearl.rim_enabled if pearl else "-", pearl.metallic if pearl else "-"])
	check(pearl != null and pearl.clearcoat_enabled, "pearl finish lost its clearcoat")
	CarMaterials.apply(car, CarMaterials.DEFAULT_PAINT, CarMaterials.FINISH_METALLIC)
	var metal: StandardMaterial3D = _material(car, "M_Paint")
	check(metal != null and not metal.rim_enabled and is_equal_approx(metal.metallic, CarMaterials.PAINT_METALLIC), "metallic finish: rim %s metallic %s" % [metal.rim_enabled if metal else "-", metal.metallic if metal else "-"])
	var after: Array[int] = _surfaces(car)
	check(after[0] == before[0], "surface count changed: %d -> %d" % [before[0], after[0]])
	check(after[1] == after[0], "%d of %d surfaces without an engine material" % [after[0] - after[1], after[0]])
	metric("surfaces", after[0])
	car.free()


## A white paint keeps its colour and gives up most of the finish's metallic (as a two-thirds mirror it read grey-beige in
## the garage); silver and coloured paints keep the full metallic, and set_paint carries the rule both ways.
func test_white_paint_keeps_its_colour_and_loses_metallic() -> void:
	var white := Color(0.93, 0.92, 0.88)
	var white_metallic: float = CarMaterials.PAINT_METALLIC * CarMaterials.WHITE_PAINT_METALLIC
	var car: CarLod = _car()
	CarMaterials.apply(car, white)
	var m: StandardMaterial3D = _material(car, "M_Paint")
	check(m != null and m.albedo_color.is_equal_approx(white), "a white paint lost its colour")
	check(m != null and is_equal_approx(m.metallic, white_metallic), "white paint metallic %s" % (m.metallic if m else "-"))
	check(is_equal_approx(CarMaterials.paint_metallic(Color(0.75, 0.76, 0.78)), CarMaterials.PAINT_METALLIC), "silver lost its metallic")
	check(is_equal_approx(CarMaterials.paint_metallic(CarMaterials.DEFAULT_PAINT), CarMaterials.PAINT_METALLIC), "a coloured paint lost its metallic")
	CarMaterials.set_paint(car, CarMaterials.DEFAULT_PAINT)
	check(m != null and is_equal_approx(m.metallic, CarMaterials.PAINT_METALLIC), "set_paint to a colour did not bring the metallic back")
	CarMaterials.set_paint(car, white)
	check(m != null and is_equal_approx(m.metallic, white_metallic), "set_paint to white kept the full metallic")
	car.free()


func test_surface_materials_set_properties() -> void:
	var car: CarLod = _car()
	CarMaterials.apply(car)
	var glass: StandardMaterial3D = _material(car, "M_Glass")
	check(glass != null and glass.rim_enabled and is_equal_approx(glass.rim, CarMaterials.GLASS_RIM), "glass has no rim edge")
	var rim: StandardMaterial3D = _material(car, "M_Rim")
	check(rim != null and rim.anisotropy_enabled, "rim is not anisotropic")
	check(rim != null and rim.albedo_color.is_equal_approx(CarMaterials.DEFAULT_RIM), "a car nobody picked a rim for does not wear DEFAULT_RIM")
	var tire: StandardMaterial3D = _material(car, "M_Tire")
	check(tire != null and tire.roughness_texture != null, "tyre has no sidewall roughness map")
	var trim: StandardMaterial3D = _material(car, "M_Trim")
	check(trim != null and trim.normal_texture != null, "trim has no grain normal")
	var chrome: StandardMaterial3D = _material(car, "M_Chrome")
	check(chrome == null or chrome.metallic == 1.0, "chrome is not metallic")
	car.free()


func test_look_constants_in_range() -> void:
	# carpaint pass: a sharper street mirror and a glass tint that lets the interior show (alpha is opacity).
	check(CarMaterials.REFLECTION_BLUR_MAX > 0.0 and CarMaterials.REFLECTION_BLUR_MAX <= 2.0, "reflection blur cap out of range")
	check(CarMaterials.GLASS_TINT.a >= 0.5 and CarMaterials.GLASS_TINT.a <= 0.7, "glass opacity out of range")


func test_reflection_blur_cap_reaches_mirror_shader() -> void:
	# the carpaint sharpening is only real if the capped value is what the mirror shader reads
	var car: CarLod = _car()
	CarMaterials.apply(car)
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGB8))
	CarMaterials.set_reflection(car, tex, 0.5, 2.5, 0.0)
	var paint: StandardMaterial3D = _material(car, "M_Paint")
	var mirror: ShaderMaterial = paint.next_pass as ShaderMaterial if paint != null else null
	check(mirror != null, "paint has no mirror pass")
	if mirror != null:
		check(is_equal_approx(float(mirror.get_shader_parameter("blur")), CarMaterials.REFLECTION_BLUR_MAX), "mirror blur not capped")
	car.free()


func test_glass_tint_and_specular_reach_glass_material() -> void:
	var car: CarLod = _car()
	CarMaterials.apply(car)
	var glass: StandardMaterial3D = _material(car, "M_Glass")
	check(glass != null and is_equal_approx(glass.albedo_color.a, CarMaterials.GLASS_TINT.a), "glass alpha is not GLASS_TINT.a")
	check(glass != null and is_equal_approx(glass.metallic_specular, CarMaterials.GLASS_SPECULAR), "glass specular is not GLASS_SPECULAR")
	car.free()


## Rivals, police and studio cars get CarMaterials.DEFAULT_RIM; the player's car gets the saved rim, GameState.DEFAULT_RIM
## for a new profile. The two were 0.40 gunmetal and 0.753 silver: rivals ran dull dark wheels next to the player's.
func test_default_rim_is_the_players_default() -> void:
	var player: Color = Color.from_string(GameState.DEFAULT_RIM, Color.BLACK)
	check(CarMaterials.DEFAULT_RIM.is_equal_approx(player), "CarMaterials.DEFAULT_RIM %s is not GameState.DEFAULT_RIM %s" % [CarMaterials.DEFAULT_RIM, player])
	check(player.r > 0.7 and is_equal_approx(player.r, player.g) and is_equal_approx(player.g, player.b), "the player's default rim is not a neutral silver: %s" % player)
	metric("default_rim", [snappedf(CarMaterials.DEFAULT_RIM.r, 0.001), snappedf(CarMaterials.DEFAULT_RIM.g, 0.001), snappedf(CarMaterials.DEFAULT_RIM.b, 0.001)])


## A gunmetal rim as full metal mirrored the dark garage and went black (Kagero, 2026-12-14): a dark rim is paint over the
## alloy, the silver default stays metal, and set_rim_color carries the share to the material.
func test_dark_rim_is_painted_and_silver_is_metal() -> void:
	var gunmetal: Color = Color(0.17, 0.18, 0.20)  # the dark rim of the paint shop and the Kagero's until 2026-12-14
	var dark: float = CarMaterials.rim_metallic(gunmetal)
	var silver: float = CarMaterials.rim_metallic(CarMaterials.DEFAULT_RIM)
	check(is_equal_approx(silver, CarMaterials.RIM_METALLIC), "the silver default rim is not RIM_METALLIC: %.2f" % silver)
	check(dark >= CarMaterials.RIM_METALLIC_DARK and dark < 0.6, "a gunmetal rim is not a painted one: metallic %.2f" % dark)
	var car: CarLod = _car()
	CarMaterials.apply(car)
	CarMaterials.set_rim_color(car, gunmetal)
	var rim: StandardMaterial3D = _material(car, "M_Rim")
	check(rim != null and is_equal_approx(rim.metallic, dark), "set_rim_color did not set the rim's metallic")
	car.free()


## The import files, not the loaded textures: the test must fail on the setting even before a reimport.
func test_tiled_shared_maps_import_with_mipmaps() -> void:
	for f: String in MIPMAPPED:
		var text: String = FileAccess.get_file_as_string(SHARED_DIR + f + ".import")
		check(text != "", "%s.import not readable" % f)
		check(text.replace("\r", "").split("\n").has("mipmaps/generate=true"), "%s.import does not say mipmaps/generate=true" % f)


func _grazing_kind(m: StandardMaterial3D) -> String:
	match m.resource_name:
		"M_Tire":
			return "tyre picture" if m.albedo_texture != null else ""
		"M_Carbon":
			return "carbon weave" if m.albedo_texture != null else ""
		"M_LightRear":
			return "tail atlas" if m.emission_texture != null else ""
		"M_Plate":
			return "number plate"
		"M_Interior":
			return "interior" if m.albedo_texture != null or m.normal_texture != null else ""
	return ""


## The presets set 16x anisotropy on the viewport, and a material only gets it by asking: the BaseMaterial3D default is
## linear with mipmaps. Tyre picture, carbon weave, tail atlas, number plate and interior are read at flat angles.
func test_grazing_textures_ask_for_anisotropic_filtering() -> void:
	var car: CarLod = _car()
	CarMaterials.apply(car)
	var seen: Dictionary = {}
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s: int in mi.mesh.get_surface_count():
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			var kind: String = _grazing_kind(m) if m != null else ""
			if kind == "":
				continue
			seen[kind] = true
			check(m.texture_filter == ANISO, "%s (%s on %s): texture filter %d is not anisotropic with mipmaps" % [kind, m.resource_name, mi.name, m.texture_filter])
	for kind: String in GRAZING_KINDS:
		check(seen.has(kind), "the test car has no %s surface" % kind)
	car.free()


func _lamp_mesh(root: Node) -> MeshInstance3D:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s: int in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m: StandardMaterial3D = mi.get_active_material(s) as StandardMaterial3D
			if m != null and m.resource_name == "M_LightRear":
				return mi
	return null


## A modern car's rear lamp without UVs: LED rows by object-space projection instead of one flat glow. The map's mean is
## 1 at full size and at its smallest mip, so the lamp emits what the uniform lamp did, near and far, and REAR_REST and
## REAR_BRAKE keep their meaning. The three projections agree: rows run along U, an upward face reads one row at the
## map's mean, a side face one column inside the segment.
func test_led_tail_lamp_rows_keep_the_mean_light() -> void:
	var car: CarLod = _car(LED_CAR)
	check(CarMaterials.led_tail_lamps(car), "the brand table does not give %s LED lamps" % LED_CAR)
	CarMaterials.apply(car)
	var lamp: StandardMaterial3D = _material(car, "M_LightRear")
	var map: ImageTexture = lamp.emission_texture as ImageTexture if lamp != null else null
	check(map != null, "the lamp has no LED map as its emission texture")
	if map == null:
		car.free()
		return
	var img: Image = map.get_image()
	check(img != null and img.has_mipmaps(), "the LED map has no mipmaps")
	check(lamp.albedo_texture == map, "the lens albedo is not shaped by the LED map")
	check(lamp.albedo_color.is_equal_approx(CarMaterials.LED_LENS), "the lens is not LED_LENS")
	check(lamp.albedo_color.r > 0.2 and lamp.albedo_color.g < lamp.albedo_color.r * 0.2 and lamp.albedo_color.b < lamp.albedo_color.r * 0.2, "the lens is not a dark red: %s" % lamp.albedo_color)
	check(lamp.emission_enabled and lamp.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY, "the LED map does not multiply the lamp red")
	check(lamp.emission.r > 0.9 and lamp.emission.g < 0.2, "the lamp red changed: %s" % lamp.emission)
	check(is_equal_approx(lamp.emission_energy_multiplier, CarMaterials.REAR_REST), "the lamp does not rest at REAR_REST")
	check(lamp.uv1_triplanar and not lamp.uv1_world_triplanar, "the rows are not projected in object space")
	check(lamp.uv1_triplanar_sharpness >= 4.0, "projection blend %.1f is soft" % lamp.uv1_triplanar_sharpness)
	check(lamp.texture_filter == ANISO, "the LED map is not filtered anisotropic with mipmaps")
	check(is_equal_approx(lamp.uv1_scale.y, 1.0 / CarMaterials.LED_ROW_PITCH_M) and is_equal_approx(lamp.uv1_scale.x, 1.0 / CarMaterials.LED_SEGMENT_M), "row pitch or segment length not in the scale: %s" % lamp.uv1_scale)
	check(is_zero_approx(lamp.uv1_scale.z), "a depth scale lets the top projection print rows over the rear face's")
	if img != null and img.has_mipmaps():
		var w: int = img.get_width()
		var h: int = img.get_height()
		var total: float = 0.0
		var peak: float = 0.0
		var gap: float = INF
		var rows := PackedFloat32Array()
		rows.resize(h)
		var along_u: bool = true
		for y: int in h:
			for x: int in w:
				var v: float = img.get_pixel(x, y).r
				rows[y] += v / w
				peak = maxf(peak, v)
				gap = minf(gap, v)
			total += rows[y]
			along_u = along_u and is_equal_approx(img.get_pixel(w / 2, y).r, img.get_pixel(w / 4, y).r)
		var mean: float = total / h
		var data: PackedByteArray = img.get_data()
		var far: float = data.decode_half(data.size() - 8)  # the 1 x 1 mip: the last RGBA half-float pixel
		metric("led_map", {"size": [w, h], "mips": img.get_mipmap_count(), "mean": snappedf(mean, 0.0001), "peak": snappedf(peak, 0.001), "gap": snappedf(gap, 0.001), "smallest_mip": snappedf(far, 0.0001)})
		metric("led_lamp_light", {"rest_mean": snappedf(CarMaterials.REAR_REST * mean, 0.01), "rest_bar": snappedf(CarMaterials.REAR_REST * peak, 0.01), "rest_gap": snappedf(CarMaterials.REAR_REST * gap, 0.01),
			"brake_mean": snappedf(CarMaterials.REAR_BRAKE * mean, 0.01), "brake_bar": snappedf(CarMaterials.REAR_BRAKE * peak, 0.01), "brake_gap": snappedf(CarMaterials.REAR_BRAKE * gap, 0.01)})
		check_range(mean, 1.0 - LED_MEAN_TOL, 1.0 + LED_MEAN_TOL, "LED map mean")
		check_range(far, 1.0 - LED_MEAN_TOL, 1.0 + LED_MEAN_TOL, "LED map smallest mip")
		check(peak > 1.5, "bars at %.2f of the mean do not stand out" % peak)
		check(gap > 0.05 and gap < 0.5, "gaps at %.2f of the mean: black or not dark" % gap)
		check(along_u, "a row changes along U inside the segment: side and rear faces would disagree")
		check(img.get_pixel(0, h / 2).r < img.get_pixel(w / 2, h / 2).r * 0.5, "no dark joint at the end of a segment")
		# the row an upward face reads (offset.z, between two texel rows as the bilinear filter does)
		var fy: float = lamp.uv1_offset.z * h - 0.5
		var top: float = lerpf(rows[posmod(floori(fy), h)], rows[posmod(floori(fy) + 1, h)], fy - floorf(fy))
		check_range(top, 1.0 - 2.0 * LED_MEAN_TOL, 1.0 + 2.0 * LED_MEAN_TOL, "the row an upward lamp face reads")
		# the column a side face reads (-offset.z): inside the segment, where the bar is at its peak
		var side_x: int = posmod(floori(fposmod(-lamp.uv1_offset.z, 1.0) * w), w)
		check(is_equal_approx(img.get_pixel(side_x, h / 2).r, peak), "a side face reads the segment joint")
	# a bar is centred on the lamp: the rear face reads v = -(y * scale.y + offset.y), the bar sits at v = 0.5
	var mesh: MeshInstance3D = _lamp_mesh(car)
	var centre_v: float = fposmod(-(mesh.mesh.get_aabb().get_center().y * lamp.uv1_scale.y + lamp.uv1_offset.y), 1.0)
	check(absf(centre_v - 0.5) < 0.001, "no bar on the lamp's centre height (v %.3f)" % centre_v)
	check(is_equal_approx(lamp.uv1_offset.x, 0.5), "no segment centred on the car's centre line")
	# brake and rest only write the multiplier: the map stays
	CarMaterials.set_brake_lights(car, true)
	check(is_equal_approx(lamp.emission_energy_multiplier, CarMaterials.REAR_BRAKE) and lamp.emission_texture == map, "braking does not light the LED lamp")
	CarMaterials.set_brake_lights(car, false)
	check(is_equal_approx(lamp.emission_energy_multiplier, CarMaterials.REAR_REST), "the LED lamp does not go back to rest")
	# every car shares the one map
	var other: CarLod = _car(LED_CAR)
	CarMaterials.apply(other)
	var lamp_b: StandardMaterial3D = _material(other, "M_LightRear")
	check(lamp_b != null and lamp_b != lamp and lamp_b.emission_texture == map, "the LED map is not shared, or the lamp material is not per car")
	other.free()
	car.free()


func _is_plain_lamp(m: StandardMaterial3D) -> bool:
	return m != null and m.emission_enabled and m.emission_texture == null and m.albedo_texture == null and not m.uv1_triplanar \
		and is_equal_approx(m.emission_energy_multiplier, CarMaterials.REAR_REST)


## Bulb lamps stay one plain red glow: the vintage cars (the heritage maker in the brand table), every car outside the
## catalog, and any car whose caller says TAIL_PLAIN.
func test_bulb_tail_lamps_stay_plain() -> void:
	var vintage: CarLod = _car(BULB_CAR)
	check(not CarMaterials.led_tail_lamps(vintage), "the brand table gives a vintage car LED lamps")
	CarMaterials.apply(vintage)
	check(_is_plain_lamp(_material(vintage, "M_LightRear")), "the vintage lamp is not the plain glow")
	vintage.free()
	var police: CarLod = _car(OFF_CATALOG_CAR)
	check(not CarMaterials.led_tail_lamps(police), "a car outside the catalog gets LED lamps")
	CarMaterials.apply(police)
	check(_is_plain_lamp(_material(police, "M_LightRear")), "the lamp of a car outside the catalog is not the plain glow")
	police.free()
	var modern: CarLod = _car(LED_CAR)
	CarMaterials.apply(modern, CarMaterials.DEFAULT_PAINT, CarMaterials.DEFAULT_FINISH, CarMaterials.TAIL_PLAIN)
	check(_is_plain_lamp(_material(modern, "M_LightRear")), "TAIL_PLAIN does not keep a modern lamp plain")
	modern.free()
	var forced: CarLod = _car(BULB_CAR)
	CarMaterials.apply(forced, CarMaterials.DEFAULT_PAINT, CarMaterials.DEFAULT_FINISH, CarMaterials.TAIL_LED)
	var lamp: StandardMaterial3D = _material(forced, "M_LightRear")
	check(lamp != null and lamp.emission_texture != null and lamp.uv1_triplanar, "TAIL_LED does not give a lamp without UVs its rows")
	forced.free()


## Lumessa's round ring lamps (glowing torus, dark centre) keep the plain glow: LED rows would stripe the ring.
func test_ring_lamp_car_stays_plain() -> void:
	var ring: CarLod = _car("res://vehicles/kestrel_vanta/kestrel_vanta.tscn")
	check(not CarMaterials.led_tail_lamps(ring), "the ring-lamp car gets LED rows")
	CarMaterials.apply(ring)
	check(_is_plain_lamp(_material(ring, "M_LightRear")), "the ring lamp is not the plain glow")
	ring.free()


## Barcelona races swap the number picture of one car only (M_Plate is per car); Istanbul keeps the cars' own plates.
func test_city_plate_picture_is_per_car() -> void:
	var a: CarLod = _car()
	var b: CarLod = _car()
	CarMaterials.apply(a)
	CarMaterials.apply(b)
	var before: Texture2D = _material(b, "M_Plate").albedo_texture
	check(before != null, "the hero car's plate carries a number picture")
	for i: int in 8:
		check(ResourceLoader.exists(RaceScene.CITY_PLATES["barcelona_"] % i), "Barcelona plate %d is shipped" % i)
	var tex: Texture2D = load(RaceScene.CITY_PLATES["barcelona_"] % 3) as Texture2D
	CarMaterials.set_plate_picture(a, tex)
	check(_material(a, "M_Plate").albedo_texture == tex, "set_plate_picture did not reach M_Plate")
	check(_material(b, "M_Plate").albedo_texture == before, "another car's plate changed with it")
	a.free()
	b.free()


func test_low_wet_beads_are_shallower_and_coat_is_partial() -> void:
	# fx/r4-paint: a full clear coat mirrored the body ripples as white blotches; Low beads speckled at 0.67 scale, no MSAA.
	check(CarMaterials.PAINT_CLEAR > 0.0 and CarMaterials.PAINT_CLEAR <= 0.5, "clear coat back at full strength")
	var hi: CarLod = _car()
	var lo: CarLod = _car()
	CarMaterials.apply(hi)
	CarMaterials.apply(lo)
	check(is_equal_approx(_material(hi, "M_Paint").clearcoat, CarMaterials.PAINT_CLEAR), "paint clear coat not set")
	CarMaterials.set_wet(hi, true)
	CarMaterials.set_wet(lo, true, true)
	var mh: StandardMaterial3D = _material(hi, "M_Paint")
	var ml: StandardMaterial3D = _material(lo, "M_Paint")
	# phase 6 (2026-12-07): High beads are the shader's domed drops, not the bead normal map; Low has neither
	check(is_equal_approx(float(mh.get_meta("rain_drops", 0.0)), CarMaterials.RAIN_DROPS) and CarMaterials.RAIN_DROPS > 0.0, "High drops missing")
	check(mh.normal_scale == 0.0 or CarMaterials.RAIN_DROPS == 0.0, "High still stacks the bead map on the drops")
	check(float(ml.get_meta("rain_drops", 0.0)) == 0.0 and ml.normal_scale <= mh.normal_scale, "Low got beads")
	check(ml.roughness > mh.roughness, "Low beads not softened")
	hi.free()
	lo.free()

func test_race_night_paint_extras_reach_the_materials() -> void:
	# 2026-12-04 art pass: street strip and road damp in the mirror, grazing sheen on Low, no beads on Low
	var car: CarLod = _car()
	CarMaterials.apply(car)
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGB8))
	CarMaterials.set_reflection(car, tex, 0.3, 2.5, 0.0, 0.0, CarMaterials.STREET_STRIP, CarMaterials.STREET_ROAD_DAMP)
	var mirror: ShaderMaterial = _material(car, "M_Paint").next_pass as ShaderMaterial
	check(mirror != null and is_equal_approx(float(mirror.get_shader_parameter("strip")), CarMaterials.STREET_STRIP), "street strip not in the mirror")
	check(mirror != null and is_equal_approx(float(mirror.get_shader_parameter("road_damp")), CarMaterials.STREET_ROAD_DAMP), "road damp not in the mirror")
	var plain: CarLod = _car()
	CarMaterials.apply(plain)
	CarMaterials.set_reflection(plain, tex)
	var off: ShaderMaterial = _material(plain, "M_Paint").next_pass as ShaderMaterial
	check(off != null and float(off.get_shader_parameter("strip")) == 0.0 and float(off.get_shader_parameter("road_damp")) == 1.0, "garage and menu mirrors must keep strip 0, damp 1")
	CarMaterials.set_edge_sheen(car, CarMaterials.EDGE_SHEEN_LOW)
	var paint: StandardMaterial3D = _material(car, "M_Paint")
	check(paint.rim_enabled and is_equal_approx(paint.rim, CarMaterials.EDGE_SHEEN_LOW), "edge sheen not on the paint")
	CarMaterials.set_wet(car, true, true)
	check(not paint.normal_enabled or paint.normal_scale > 0.0, "Low wet paint keeps a zero-strength normal map")
	car.free()
	plain.free()

func test_layer_paint_folds_the_mirror_into_one_pass_and_keeps_the_paint() -> void:
	# 2026-12-04 wave4/art: the paint is one ShaderMaterial (car_paint.gdshader): Low gets the street mirror without a second draw
	var tex := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGB8))
	var car: CarLod = _car()
	CarMaterials.apply(car, Color(0.2, 0.1, 0.5))
	var std: StandardMaterial3D = _material(car, "M_Paint")
	var made: int = CarMaterials.layer_paint(car, tex, 0.5, 2.5, 0.0, 0.0, CarMaterials.STREET_STRIP, CarMaterials.STREET_ROAD_DAMP)
	check(made >= 1, "no paint swapped")
	var sm: ShaderMaterial = null
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		for s: int in mi.mesh.get_surface_count():
			var m: ShaderMaterial = mi.get_active_material(s) as ShaderMaterial
			if m != null and m.resource_name == "M_Paint":
				sm = m
				check(m.next_pass == null, "layered paint must be one pass")
	check(sm != null, "no layered paint on the car")
	if sm != null:
		check(float(sm.get_shader_parameter("strength")) > 0.0 and sm.get_shader_parameter("pano") == tex, "mirror not folded in")
		check(is_equal_approx(float(sm.get_shader_parameter("strip")), CarMaterials.STREET_STRIP), "street strip lost")
		check(is_equal_approx(float(sm.get_shader_parameter("mirror_max")), CarMaterials.MIRROR_MAX), "mirror emission not capped")
		check(is_equal_approx(float(sm.get_shader_parameter("clearcoat")), std.clearcoat), "clear coat differs from the standard paint")
		check((sm.get_shader_parameter("albedo") as Color).is_equal_approx(std.albedo_color), "paint colour differs")
		CarMaterials.set_paint(car, Color(0.9, 0.1, 0.1))
		check((sm.get_shader_parameter("albedo") as Color).is_equal_approx(Color(0.9, 0.1, 0.1)), "set_paint does not reach the layered paint")
	car.free()


## 2026-12-11 materials audit: brake lamps bloomed into red blobs (7.5 = 2.7x rest) and the night paint mirror alone
## passed the glow threshold. The ratio and the cap are held here, measured against the default night TimeOfDay.
func test_brake_lamp_and_mirror_stay_under_the_bloom_limits() -> void:
	# Row 17 (test_gap_fixes.gd) holds the floor: braking more than twice the running light. This holds the ceiling: the
	# lit LED peak stays under the 7.5 that bloomed a braking pack into a red blob.
	check(CarMaterials.REAR_BRAKE <= 2.0, "brake lamp peak %.2f, max 2.0 (6.0 was near white under the tonemap, 7.5 bloomed a braking pack)" % CarMaterials.REAR_BRAKE)
	check(CarMaterials.REAR_BRAKE > CarMaterials.REAR_REST * 2.0, "braking no longer stands out from the running light")
	var tod := TimeOfDay.new()
	check(CarMaterials.MIRROR_MAX < tod.glow_threshold, "paint mirror cap %.2f reaches the night glow threshold %.2f" % [CarMaterials.MIRROR_MAX, tod.glow_threshold])

## Directive #036: the Aurelion's satin carbon (splitter, intake louvres, sills, wing) failed both ways on 2026-12-14: a
## pale slab (its sheen) and one black mass with the trim behind it (a dark tint over a weave picture that is dark
## already). The tint keeps most of the picture's own grey and the sheen stays low.
func test_aurelion_carbon_is_neither_black_nor_a_pale_slab() -> void:
	var car: CarLod = _car(CarCatalog.scene_path("bosfor_yildirim"))
	CarMaterials.apply(car)
	var carbon: StandardMaterial3D = _material(car, "M_Carbon")
	check(carbon != null and carbon.albedo_texture != null and not carbon.clearcoat_enabled, "the Aurelion's carbon is not the satin weave")
	if carbon != null:
		var tint: float = carbon.albedo_color.srgb_to_linear().get_luminance()
		check(tint >= 0.5, "carbon tint %.2f linear: under half of the weave picture's grey the splitter is a black mass" % tint)
		check(carbon.metallic_specular <= 0.1 and carbon.roughness >= 0.6, "carbon sheen %.2f at roughness %.2f: the pale slab" % [carbon.metallic_specular, carbon.roughness])
		metric("aurelion_carbon", {"tint_linear": snappedf(tint, 0.01), "specular": carbon.metallic_specular, "roughness": carbon.roughness})
	car.free()


func test_vantaro_glass_isolated_from_other_cars() -> void:
	var hero := _car(CarCatalog.scene_path("kestrel_revenant"))
	var other := _car()
	CarMaterials.apply(hero)
	CarMaterials.apply(other)
	var glass := _material(hero, "M_Glass")
	var stock := _material(other, "M_Glass")
	check(glass != stock and glass.roughness > stock.roughness, "Vantaro has a separate canopy finish")
	check(stock.albedo_color.is_equal_approx(CarMaterials.GLASS_TINT), "other cars keep their tint")
	var coat := _material(hero, "M_Paint")
	check(coat.clearcoat_enabled and coat.roughness > coat.clearcoat_roughness, "paint has two distinct lobes")
	hero.free()
	other.free()


## Directive #036: satin rims. The Vantaro's turbine wheel (one dished plate) mirrored the floor as near-white patches,
## the Lumessa's gunmetal spokes had the tone of the brake disc behind them. Both get the wide lobe and a model rim colour
## between gunmetal and the plain silver; every other car keeps RIM_ROUGHNESS, and a rim the player picks keeps the lobe.
func test_satin_rim_cars_keep_their_lobe() -> void:
	check(CarMaterials.RIM_ROUGHNESS_SATIN >= CarMaterials.RIM_ROUGHNESS + 0.15, "the satin lobe %.2f is not wider than RIM_ROUGHNESS %.2f" % [CarMaterials.RIM_ROUGHNESS_SATIN, CarMaterials.RIM_ROUGHNESS])
	for id: String in CarMaterials.RIM_SATIN_CARS:
		check(CarBrands.MODEL_RIM.has(id), "%s has satin rims without a model rim colour" % id)
		var alloy: Color = CarBrands.default_rim(id)
		var lum: float = alloy.get_luminance()
		check(lum > 0.45 and lum < CarMaterials.DEFAULT_RIM.get_luminance() - 0.03, "%s: rim %.2f is not between gunmetal and the plain silver" % [id, lum])
		var car: CarLod = _car(CarCatalog.scene_path(id))
		CarMaterials.apply(car)
		var rim: StandardMaterial3D = _material(car, "M_Rim")
		check(rim != null and is_equal_approx(rim.roughness, CarMaterials.RIM_ROUGHNESS_SATIN), "%s: the rim is not satin" % id)
		CarMaterials.set_rim_color(car, alloy)
		check(rim != null and is_equal_approx(rim.roughness, CarMaterials.RIM_ROUGHNESS_SATIN) and is_equal_approx(rim.metallic, CarMaterials.rim_metallic(alloy)) and rim.albedo_color.is_equal_approx(alloy),
			"%s: set_rim_color did not keep the satin lobe or did not set colour and metallic" % id)
		metric("satin_rim_" + id, {"colour": alloy.to_html(false), "metallic": snappedf(CarMaterials.rim_metallic(alloy), 0.01), "roughness": CarMaterials.RIM_ROUGHNESS_SATIN})
		car.free()
	var plain: CarLod = _car()
	CarMaterials.apply(plain)
	var other: StandardMaterial3D = _material(plain, "M_Rim")
	check(other != null and is_equal_approx(other.roughness, CarMaterials.RIM_ROUGHNESS), "a car outside RIM_SATIN_CARS lost RIM_ROUGHNESS")
	plain.free()


## The Tenryu R's reverse lamps wore the head lamp material: two white-hot blocks under the tail lamps in every race.
func test_reverse_lamps_do_not_burn_like_head_lamps() -> void:
	for id: String in ["kestrel_lynx", "kestrel_apex", "noctra_sable"]:
		var car: Node3D = (load("res://vehicles/%s/%s.tscn" % [id, id]) as PackedScene).instantiate() as Node3D
		add(car)
		await frames(1)
		var found: bool = false
		for n: Node in car.find_children("lights_front*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			for s: int in mi.mesh.get_surface_count():
				var nm: String = mi.get_active_material(s).resource_name
				found = found or nm == "M_ReverseLamp"
				if nm != "M_LightFront":
					continue
				var arrays: Array = mi.mesh.surface_get_arrays(s)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var behind: int = 0
				for i: int in (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array):
					behind += int(verts[i].z < CarMaterials.REVERSE_LAMP_Z_M)
				check(behind == 0, "%s %s: %d head lamp corners at the tail" % [id, mi.get_parent().name, behind])
		check(found == (id != "noctra_sable"), "%s: reverse lens found=%s" % [id, found])
		await cleanup([car])


## Rivals drop to LOD1 at 6 m, and twenty cars carried only a white patch there: a blank plate in every race.
func test_lod1_shows_the_number_of_lod0() -> void:
	var shown: int = 0
	for entry: Dictionary in CarCatalog.ALL_CARS:
		var id: String = entry["id"]
		var car: Node3D = (load(CarCatalog.scene_path(id)) as PackedScene).instantiate() as Node3D
		add(car)
		await frames(1)
		var near: MeshInstance3D = car.get_node("LOD0").find_child(CarLod.PLATE_NAME, true, false) as MeshInstance3D
		var far: MeshInstance3D = car.get_node("LOD1").find_child(CarLod.PLATE_NAME, true, false) as MeshInstance3D
		check(near != null, "%s: LOD0 has no plate" % id)
		if CarLod.PLATE_INTO_TRIM.has(id):
			check(car.find_child("PlatePicture", true, false) != null, "%s: the number decal is missing" % id)
		else:
			var m: StandardMaterial3D = far.get_active_material(0) as StandardMaterial3D if far != null else null
			check(m != null and m.resource_name == "M_Plate" and m.albedo_texture != null, "%s: LOD1 wears a blank plate" % id)
			shown += int(m != null)
		await cleanup([car])
	check(shown >= 28, "only %d cars show their number on LOD1" % shown)
