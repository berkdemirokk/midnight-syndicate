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
##   AEROVANE   elemental single words (Phantom, Valkyr, Eclipse, Velocity, Raze)
##   VEXRON     base name + motorsport trim (Obsidian R9, Pulse GT-X, Apex GT-R, Raptor RS)
##   BLACKRIDGE blunt nouns (Outlaw, Havoc, Nemesis, Surge)
##   RAVENHOLT  refined single words (Sovereign, Spectre, Ronin, Valiance)
##   KRYVEX     blade/nature words, optional variant letter (Katana, Cinder D, Shogun R, Warden)
##   VOLTRONE   electrical units + trim letter (Volt S, Amp R, Watt E)
##   NIGHTFORGE heritage line that echoes the modern names with Mk numerals (Phantom Mk I, Valkyr Mk I, ...)
const MODELS: Dictionary = {
	# AEROVANE - exotic European supercars and hypercars
	"kestrel_revenant": ["aerovane", "Phantom"],
	"bosfor_yildirim": ["aerovane", "Valkyr"],
	"kestrel_apex": ["aerovane", "Eclipse"],
	"kestrel_vanta": ["aerovane", "Velocity"],
	"kestrel_strike": ["aerovane", "Raze"],
	# VEXRON - aggressive high-performance sports machines
	"noctra_titan": ["vexron", "Obsidian R9"],
	"noctra_volta": ["vexron", "Pulse GT-X"],
	"kestrel_gtr": ["vexron", "Apex GT-R"],
	"kestrel_marten": ["vexron", "Raptor RS"],
	# BLACKRIDGE - American muscle
	"arden_bruiser": ["blackridge", "Outlaw"],
	"arden_shaker": ["blackridge", "Havoc"],
	"arden_havoc": ["blackridge", "Nemesis"],
	"arden_ramjet": ["blackridge", "Surge"],
	# RAVENHOLT - precision sports and luxury performance
	"noctra_sovereign": ["ravenholt", "Sovereign"],
	"noctra_meridian": ["ravenholt", "Ronin"],
	"noctra_azure": ["ravenholt", "Spectre"],
	"noctra_regent": ["ravenholt", "Valiance"],
	# KRYVEX - Japanese-inspired performance
	"noctra_sable": ["kairova", "Katana"],
	"kestrel_lynx": ["kairova", "Shogun R"],
	"bosfor_vali": ["kairova", "Warden"],
	"atmaca_modified": ["kairova", "Cinder D"],
	"atmaca_stock": ["kairova", "Cinder"],
	# VOLTRONE - electric performance
	"noctra_vela": ["voltrone", "Volt S"],
	"bosfor_serce": ["voltrone", "Amp R"],
	"bosfor_kivilcim": ["voltrone", "Watt E"],
	# NIGHTFORGE - heritage classics that echo the modern line
	"bosfor_kartal": ["nightforge", "Raze Mk II"],
	"bosfor_lale": ["nightforge", "Eclipse Mk I"],
	"bosfor_galata": ["nightforge", "Phantom Mk I"],
	"bosfor_moda": ["nightforge", "Phantom Mk II"],
	"bosfor_pera": ["nightforge", "Valkyr Mk I"],
	"bosfor_sahil": ["nightforge", "Velocity Mk I"],
}


## Factory colour of a model when it is not the maker's own paint. Several makers sell look-alike hulls (one vinish.dev
## body family carries the Valkyr, Phantom and Katana; Blackridge's four coupes share a shape), so every model of a
## maker gets its own colour and the collection, the rival grid and the thumbnails read as different cars. The ids and
## saves are untouched: this is only the default paint of a car the player has not painted (BrandPaint.for_car).
const MODEL_PAINT: Dictionary = {
	"bosfor_yildirim": Color(0.30, 0.32, 0.36),  # Valkyr: titanium with the gold Aerovane calipers
	"kestrel_vanta": Color(0.96, 0.70, 0.06),  # Velocity: giallo
	"kestrel_strike": Color(0.95, 0.38, 0.06),  # Raze: arancio
	"kestrel_apex": Color(0.10, 0.42, 0.20),  # Eclipse: verde
	"noctra_regent": Color(0.05, 0.07, 0.15),  # Valiance: midnight blue
	"noctra_sovereign": Color(0.32, 0.04, 0.08),  # Sovereign: claret
	"noctra_azure": Color(0.56, 0.64, 0.72),  # Spectre: glacier blue
	"arden_havoc": Color(0.50, 0.04, 0.05),  # Nemesis: brick red
	"arden_shaker": Color(0.26, 0.44, 0.10),  # Havoc: olive
	"arden_ramjet": Color(0.17, 0.18, 0.20),  # Surge: gunmetal
	"atmaca_modified": Color(0.22, 0.08, 0.34),  # Cinder D: midnight purple
	"kestrel_lynx": Color(0.70, 0.06, 0.09),  # Shogun R: crimson
	"bosfor_vali": Color(0.52, 0.24, 0.09),  # Warden: copper
	"bosfor_serce": Color(0.98, 0.78, 0.10),  # Amp R: Voltrone yellow
	"bosfor_kivilcim": Color(0.20, 0.54, 0.50),  # Watt E: teal
	"noctra_titan": Color(0.11, 0.12, 0.13),  # Obsidian R9: graphite
	"noctra_volta": Color(0.88, 0.88, 0.86),  # Pulse GT-X: pearl white
	"kestrel_gtr": Color(0.08, 0.32, 0.60),  # Apex GT-R: Vexron blue
	"bosfor_lale": Color(0.24, 0.20, 0.42),  # Eclipse Mk I: hyacinth
	"bosfor_galata": Color(0.08, 0.20, 0.14),  # Phantom Mk I: bottle green
	"bosfor_moda": Color(0.08, 0.12, 0.27),  # Phantom Mk II: navy
	"bosfor_pera": Color(0.38, 0.06, 0.07),  # Valkyr Mk I: maroon
	"bosfor_sahil": Color(0.56, 0.70, 0.62),  # Velocity Mk I: sea foam
}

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
