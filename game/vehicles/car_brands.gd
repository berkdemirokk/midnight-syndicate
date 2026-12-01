class_name CarBrands
extends RefCounted
## Fictional car makers and the model each catalog car is sold as. The internal car ids (saves, upgrades, career) never
## change: only the shown names come from here. The spec .tres display_name is kept equal to display_name(id) so older
## UI paths that read spec.display_name show the same text (tests/test_car_brands.gd checks this).
## Every brand and model name was web-checked for clashes with real makes and models on 2026-11-30
## (docs/design/VEHICLE_BRANDS.md); that is not a legal clearance, which the owner needs before release.

const BRANDS: Dictionary = {
	"ardore": {"name": "Ardore", "country": "IT", "segment": "hyper", "paint": Color(0.62, 0.05, 0.06), "accent": Color(0.93, 0.72, 0.30), "caliper": Color(0.93, 0.72, 0.30)},
	"ashcombe": {"name": "Ashcombe", "country": "GB", "segment": "gt", "paint": Color(0.06, 0.16, 0.13), "accent": Color(0.80, 0.78, 0.72), "caliper": Color(0.55, 0.56, 0.58)},
	"gallatin": {"name": "Gallatin", "country": "US", "segment": "muscle", "paint": Color(0.10, 0.18, 0.42), "accent": Color(0.90, 0.18, 0.16), "caliper": Color(0.85, 0.12, 0.10)},
	"shinryu": {"name": "Shinryu", "country": "JP", "segment": "jdm", "paint": Color(0.92, 0.92, 0.90), "accent": Color(0.86, 0.10, 0.18), "caliper": Color(0.86, 0.10, 0.18)},
	"marigny": {"name": "Marigny", "country": "FR", "segment": "hatch", "paint": Color(0.12, 0.42, 0.78), "accent": Color(0.98, 0.80, 0.12), "caliper": Color(0.98, 0.80, 0.12)},
	"vossberg": {"name": "Vossberg", "country": "DE", "segment": "sport", "paint": Color(0.48, 0.50, 0.52), "accent": Color(0.20, 0.62, 0.86), "caliper": Color(0.20, 0.62, 0.86)},
	"lodos": {"name": "Lodos", "country": "TR", "segment": "heritage", "paint": Color(0.80, 0.70, 0.52), "accent": Color(0.70, 0.12, 0.14), "caliper": Color(0.30, 0.30, 0.32)},
}

## car id -> brand id, model name (a variant letter such as R stays part of the model).
const MODELS: Dictionary = {
	"bosfor_yildirim": ["ardore", "Vampa"],
	"kestrel_revenant": ["ardore", "Vortice"],
	"kestrel_vanta": ["ardore", "Rombo"],
	"kestrel_strike": ["ardore", "Favilla"],
	"kestrel_apex": ["ardore", "Tromba"],
	"noctra_meridian": ["ashcombe", "Calder"],
	"noctra_regent": ["ashcombe", "Ellerby"],
	"noctra_sovereign": ["ashcombe", "Ravenscar"],
	"noctra_azure": ["ashcombe", "Kelham"],
	"arden_bruiser": ["gallatin", "Sledge"],
	"arden_havoc": ["gallatin", "Anvil"],
	"arden_shaker": ["gallatin", "Mallet"],
	"arden_ramjet": ["gallatin", "Ironclad"],
	"noctra_sable": ["shinryu", "Tenko R"],
	"atmaca_modified": ["shinryu", "Kumo D"],
	"atmaca_stock": ["shinryu", "Kumo"],
	"kestrel_lynx": ["shinryu", "Tsuki"],
	"bosfor_vali": ["shinryu", "Kaede"],
	"noctra_vela": ["marigny", "Voile R"],
	"bosfor_serce": ["marigny", "Moineau S"],
	"bosfor_kivilcim": ["marigny", "Lucette e"],
	"kestrel_marten": ["vossberg", "Elster"],
	"noctra_titan": ["vossberg", "Gipfel"],
	"noctra_volta": ["vossberg", "Donner"],
	"kestrel_gtr": ["vossberg", "Funkel GT"],
	"bosfor_kartal": ["lodos", "Rüzgar"],
	"bosfor_lale": ["lodos", "Sümbül"],
	"bosfor_galata": ["lodos", "Galata"],
	"bosfor_moda": ["lodos", "Liman"],
	"bosfor_pera": ["lodos", "Ufuk"],
	"bosfor_sahil": ["lodos", "Kumsal"],
}


static func brand_id(car_id: String) -> String:
	return str(MODELS[car_id][0]) if MODELS.has(car_id) else ""


static func brand(car_id: String) -> Dictionary:
	return BRANDS.get(brand_id(car_id), {})


static func brand_name(car_id: String) -> String:
	return str(brand(car_id).get("name", ""))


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
