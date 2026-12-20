class_name CarBrands
extends RefCounted
## Fictional car makers and the model each catalog car is sold as. The internal car ids (saves, upgrades, career) never
## change: only the shown names come from here. The spec .tres display_name is kept equal to display_name(id) so older
## UI paths that read spec.display_name show the same text (tests/test_car_brands.gd checks this).
## Wave 10 (premium identity): the makers were renamed to the owner's direction (VEXRON, BLACKRIDGE, AEROVANE,
## KRYVEX, RAVENHOLT, VOLTRANE, NIGHTFORGE). Every brand and model name was web-checked for clashes with real
## makes and models (docs/design/VEHICLE_BRANDS.md); that is not a legal clearance, which the owner needs before
## release.

const BRANDS: Dictionary = {
	"vexron": {"name": "Vexron", "country": "DE", "segment": "sport", "paint": Color(0.48, 0.50, 0.52), "accent": Color(0.20, 0.62, 0.86), "caliper": Color(0.20, 0.62, 0.86)},
	"blackridge": {"name": "Blackridge", "country": "US", "segment": "muscle", "paint": Color(0.10, 0.18, 0.42), "accent": Color(0.90, 0.18, 0.16), "caliper": Color(0.85, 0.12, 0.10)},
	"aerovane": {"name": "Aerovane", "country": "IT", "segment": "hyper", "paint": Color(0.62, 0.05, 0.06), "accent": Color(0.93, 0.72, 0.30), "caliper": Color(0.93, 0.72, 0.30)},
	"kairova": {"name": "Kairova", "country": "JP", "segment": "jdm", "paint": Color(0.92, 0.92, 0.90), "accent": Color(0.86, 0.10, 0.18), "caliper": Color(0.86, 0.10, 0.18)},
	"ravenholt": {"name": "Ravenholt", "country": "GB", "segment": "gt", "paint": Color(0.06, 0.16, 0.13), "accent": Color(0.80, 0.78, 0.72), "caliper": Color(0.55, 0.56, 0.58)},
	"voltrone": {"name": "Voltrone", "country": "FR", "segment": "hatch", "paint": Color(0.12, 0.42, 0.78), "accent": Color(0.98, 0.80, 0.12), "caliper": Color(0.98, 0.80, 0.12)},
	"nightforge": {"name": "Nightforge", "country": "TR", "segment": "heritage", "paint": Color(0.80, 0.70, 0.52), "accent": Color(0.70, 0.12, 0.14), "caliper": Color(0.30, 0.30, 0.32)},
}

## car id -> brand id, model name (a variant letter or suffix such as R stays part of the model).
## Naming conventions per maker:
##   AEROVANE   coined Italian-sounding words (Vantaro, Aurelion, Cassira, Lumessa, Furore); not Altessa (a real model name)
##   VEXRON     German word + motorsport trim (Stahl R9, Funke GT-X, Kante GT, Falke RS); no GT-R (a real maker's mark)
##   BLACKRIDGE blunt American nouns (Ironclad, Stampede, Wildfire, Hardline)
##   RAVENHOLT  English place, bird and family names (Ashcombe, Halcyon, Windmere, Marlowe)
##   KAIROVA    Japanese nature words, optional variant letter (Kagero, Hotaru D, Tenryu R, Kumo)
##   VOLTRONE   light and energy words + trim letter (Lumen S, Flux R, Arc E)
##   NIGHTFORGE heritage classics: star, bird and coast names with Mk numerals (Vesper Mk I, Belvane Mk II, ...)
const MODELS: Dictionary = {
	# AEROVANE - exotic European supercars and hypercars
	"kestrel_revenant": ["aerovane", "Vantaro"],
	"bosfor_yildirim": ["aerovane", "Aurelion"],
	"kestrel_apex": ["aerovane", "Cassira"],
	"kestrel_vanta": ["aerovane", "Lumessa"],
	"kestrel_strike": ["aerovane", "Furore"],
	# VEXRON - aggressive high-performance sports machines
	"noctra_titan": ["vexron", "Stahl R9"],
	"noctra_volta": ["vexron", "Funke GT-X"],
	"kestrel_gtr": ["vexron", "Kante GT"],
	"kestrel_marten": ["vexron", "Falke RS"],
	# BLACKRIDGE - American muscle
	"arden_bruiser": ["blackridge", "Ironclad"],
	"arden_shaker": ["blackridge", "Stampede"],
	"arden_havoc": ["blackridge", "Wildfire"],
	"arden_ramjet": ["blackridge", "Hardline"],
	# RAVENHOLT - precision sports and luxury performance
	"noctra_sovereign": ["ravenholt", "Ashcombe"],
	"noctra_meridian": ["ravenholt", "Halcyon"],
	"noctra_azure": ["ravenholt", "Windmere"],
	"noctra_regent": ["ravenholt", "Marlowe"],
	# KAIROVA - Japanese-inspired performance
	"noctra_sable": ["kairova", "Kagero"],
	"kestrel_lynx": ["kairova", "Tenryu R"],
	"bosfor_vali": ["kairova", "Kumo"],
	"atmaca_modified": ["kairova", "Hotaru D"],
	"atmaca_stock": ["kairova", "Hotaru"],
	# VOLTRONE - electric performance
	"noctra_vela": ["voltrone", "Lumen S"],
	"bosfor_serce": ["voltrone", "Flux R"],
	"bosfor_kivilcim": ["voltrone", "Arc E"],
	# NIGHTFORGE - heritage classics that echo the modern line
	"bosfor_kartal": ["nightforge", "Arcturus Mk II"],
	"bosfor_lale": ["nightforge", "Vesper Mk I"],
	"bosfor_galata": ["nightforge", "Belvane Mk I"],
	"bosfor_moda": ["nightforge", "Belvane Mk II"],
	"bosfor_pera": ["nightforge", "Linnet Mk I"],
	"bosfor_sahil": ["nightforge", "Tidewater Mk I"],
}


## Factory colour of a model when it is not the maker's own paint. Several makers sell look-alike hulls (Blackridge's
## four coupes share a shape), so every model of a
## maker gets its own colour and the collection, the rival grid and the thumbnails read as different cars. The ids and
## saves are untouched: this is only the default paint of a car the player has not painted (BrandPaint.for_car).
const MODEL_PAINT: Dictionary = {
	"noctra_sable": Color(0.557, 0.059, 0.118),  # Kagero: the candy red of its brief (CarMaterials.DEFAULT_PAINT) and of every picture of the game. Navy until 2026-12-14: the first car a player drives was nearly black in its first race at sunset
	"bosfor_yildirim": Color(0.035, 0.13, 0.22),  # Aurelion: deep petrol-blue metallic under clearcoat (titanium grey did not separate from the grey plinth); gold Aerovane calipers
	"kestrel_vanta": Color(0.79, 0.78, 0.74),  # Lumessa: pearl (its design sheet). 0.93 until 2026-12-14: two thirds of its flank clipped to flat white by day and it read as clay
	"kestrel_strike": Color(0.80, 0.31, 0.035),  # Furore: blood orange
	"kestrel_apex": Color(0.10, 0.42, 0.20),  # Cassira: verde
	"noctra_regent": Color(0.05, 0.07, 0.15),  # Marlowe: midnight blue
	"noctra_sovereign": Color(0.32, 0.04, 0.08),  # Ashcombe: claret
	"noctra_azure": Color(0.56, 0.64, 0.72),  # Windmere: glacier blue
	"arden_bruiser": Color(0.05, 0.17, 0.12),  # Ironclad: racing green (the Blackridge blue made its flat bumper shelf mirror the sky as one thick pale bar, R4-CAR-05)
	"arden_havoc": Color(0.67, 0.27, 0.055),  # Wildfire: burnt copper under the black stripes
	"kestrel_revenant": Color(0.055, 0.235, 0.54),  # Vantaro: sapphire blue with gold calipers
	"arden_shaker": Color(0.26, 0.44, 0.10),  # Stampede: olive
	"arden_ramjet": Color(0.17, 0.18, 0.20),  # Hardline: gunmetal
	"atmaca_modified": Color(0.22, 0.08, 0.34),  # Hotaru D: midnight purple
	"kestrel_lynx": Color(0.06, 0.19, 0.48),  # Tenryu R: sapphire, a little deeper from 2026-12-15 (0.05, 0.21, 0.55 read flat and over-saturated, R4 V4-CAR-04); (crimson until 2026-12-14: too close to the red Kagero it races in the first event)
	"bosfor_vali": Color(0.52, 0.24, 0.09),  # Kumo: copper
	"bosfor_serce": Color(0.98, 0.78, 0.10),  # Flux R: Voltrone yellow
	"bosfor_kivilcim": Color(0.20, 0.54, 0.50),  # Arc E: teal
	"noctra_titan": Color(0.065, 0.215, 0.22),  # Stahl R9: deep mineral teal
	"noctra_volta": Color(0.82, 0.82, 0.81),  # Funke GT-X: white
	"kestrel_gtr": Color(0.33, 0.105, 0.52),  # Kante GT, metallic amethyst
	"bosfor_lale": Color(0.24, 0.20, 0.42),  # Vesper Mk I: hyacinth
	"bosfor_galata": Color(0.08, 0.20, 0.14),  # Belvane Mk I: bottle green
	"bosfor_moda": Color(0.08, 0.12, 0.27),  # Belvane Mk II: navy
	"bosfor_pera": Color(0.38, 0.06, 0.07),  # Linnet Mk I: maroon
	"bosfor_sahil": Color(0.56, 0.70, 0.62),  # Tidewater Mk I: sea foam
}

## Default rim colour of a model whose wheels are not the plain silver (CarMaterials.DEFAULT_RIM): worn by rivals, the
## shop and the studio, and the starting rim of a new setup (GameState.default_rim). A rim the player picked wins.
const MODEL_RIM: Dictionary = {
	"arden_havoc": Color(0.52, 0.51, 0.49),  # Wildfire: smoked five-spoke alloy
	"noctra_azure": Color(0.61, 0.64, 0.68),  # Windmere: cool satin silver
	"kestrel_apex": Color(0.54, 0.55, 0.57),  # Cassira: graphite split spokes
	"noctra_sable": Color(0.66, 0.67, 0.70),  # Kagero: satin alloy 5-spokes (0.44 gunmetal until 2026-12-15: a dark rim on a black tyre read as one disc, V4-CAR-01). Gunmetal 5-spokes. 0.17 until 2026-12-14: rim and tyre were one black disc in the garage and in the race
	"kestrel_vanta": Color(0.56, 0.57, 0.59),  # Lumessa: satin titanium over a machined rotor
	"kestrel_marten": Color(0.54, 0.55, 0.57),
	"kestrel_gtr": Color(0.53, 0.55, 0.56),
	"noctra_meridian": Color(0.58, 0.57, 0.55),
	"noctra_titan": Color(0.45, 0.47, 0.50),  # Stahl R9: satin graphite with recessed spoke faces
	"kestrel_strike": Color(0.53, 0.51, 0.48),
	"kestrel_revenant": Color(0.56, 0.57, 0.59),  # Vantaro: satin alloy turbine wheel. The plain silver made its wide petals near-white mirror patches (see CarMaterials.RIM_SATIN_CARS)
}


static func default_rim(car_id: String) -> Color:
	return MODEL_RIM.get(car_id, Color("c0c0c0"))


static func brand_id(car_id: String) -> String:
	return str(MODELS[car_id][0]) if MODELS.has(car_id) else ""


static func brand(car_id: String) -> Dictionary:
	return BRANDS.get(brand_id(car_id), {})


static func brand_name(car_id: String) -> String:
	return str(brand(car_id).get("name", ""))


## Default (factory) paint of car_id: its model colour, else its maker's paint; fallback for a car without a maker.
static func paint(car_id: String, fallback: Color = Color.WHITE) -> Color:
	if MODEL_PAINT.has(car_id):
		return MODEL_PAINT[car_id] as Color
	var b: Dictionary = brand(car_id)
	return b["paint"] as Color if b.has("paint") else fallback


static func model_name(car_id: String) -> String:
	return str(MODELS[car_id][1]) if MODELS.has(car_id) else car_id


## "Brand Model", or the id for cars without a maker (police, traffic).
static func display_name(car_id: String) -> String:
	return "%s %s" % [brand_name(car_id), model_name(car_id)] if MODELS.has(car_id) else car_id


## Vector emblem (SVG, imported by Godot) and wordmark of a brand; "" when the brand has none yet.
static func emblem_path(bid: String) -> String:
	var p: String = "res://assets/branding/brands/%s_emblem.svg" % bid
	return p if ResourceLoader.exists(p) else ""


static func wordmark_path(bid: String) -> String:
	var p: String = "res://assets/branding/brands/%s_wordmark.svg" % bid
	return p if ResourceLoader.exists(p) else ""


static func emblem(car_id: String) -> Texture2D:
	var p: String = emblem_path(brand_id(car_id))
	return load(p) as Texture2D if p != "" else null
