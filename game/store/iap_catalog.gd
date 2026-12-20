class_name IapCatalog
extends RefCounted
## The five real-money products. Cosmetic or time-saver only: no stat boost, no random reward, no currency.
## Every car is a normal in-game purchase for free players (CarCatalog); a pack puts it in the garage at once, with no
## cash and no rep (IAPService.reapply_entitlements). Every pack car is faster than the 240 km/h starter.
## Packs keep their original four car IDs as the career roster grows.
## Prices are never stored here: StoreKit supplies the localized price at runtime (IAPService.price_text).

const PREFIX: String = "com.berkdemirok.midnightsyndicate."
const SAVE_VERSION: int = 1
const TX_KEEP: int = 200  ## newest transaction ids kept for the duplicate check

## sku -> {cars, paints (hex, no #), vip, title/desc i18n keys}. Order = shop order.
const PRODUCTS: Dictionary = {
	"starter_pack": {
		"cars": ["arden_havoc"], "paints": ["00A3E0", "D7F205"], "vip": false,
		"title": "store.starter.title", "desc": "store.starter.desc"},
	"premium_car_collection": {
		"cars": ["noctra_azure", "kestrel_apex"], "paints": [], "vip": false,
		"title": "store.premium.title", "desc": "store.premium.desc"},
	"legendary_collection": {
		"cars": ["kestrel_revenant"], "paints": ["FF2400", "E3D2A6", "6E7276"], "vip": false,
		"title": "store.legendary.title", "desc": "store.legendary.desc"},
	"exclusive_paint_pack": {
		"cars": [], "paints": ["F2F0E6", "14B8A6", "D6336C", "E8A317", "5B6CFF", "2E2A3B", "9FE870", "B87333"], "vip": false,
		"title": "store.paints.title", "desc": "store.paints.desc"},
	"vip_collection": {
		"cars": [], "paints": ["D4AF37", "C0C7D1", "7A0019", "0B3D2E"], "vip": true,
		"title": "store.vip.title", "desc": "store.vip.desc"},
}

## City packs (CityCatalog "entitlement"): sku -> {city, title/desc i18n keys}. A city sku is offered by the store only
## while its city is finished ("available", CityCatalog.sellable_skus), so an unfinished city is never sold; it is
## always recognised (sku_of, sanitize) so a restored purchase is never lost. The five products above are unchanged.
const CITY_PRODUCTS: Dictionary = {
	"city_barcelona": {"city": "barcelona", "title": "store.city_barcelona.title", "desc": "store.city_barcelona.desc"},
}


## Products the store shows now: the five packs, then the city packs whose city is finished.
static func skus() -> Array[String]:
	var out: Array[String] = []
	for k: String in PRODUCTS:
		out.append(k)
	for k: String in CityCatalog.sellable_skus():
		if CITY_PRODUCTS.has(k):
			out.append(k)
	return out


## Any sku of ours, sellable now or not (purchase records, restore).
static func is_known(sku: String) -> bool:
	return PRODUCTS.has(sku) or CITY_PRODUCTS.has(sku)


static func is_city_pack(sku: String) -> bool:
	return CITY_PRODUCTS.has(sku)


## Product definition for the store card: a pack, or a city pack (no cars, no paints, no vip).
static func def_of(sku: String) -> Dictionary:
	if PRODUCTS.has(sku):
		return PRODUCTS[sku]
	if CITY_PRODUCTS.has(sku):
		var c: Dictionary = (CITY_PRODUCTS[sku] as Dictionary).duplicate()
		c.merge({"cars": [], "paints": [], "vip": false})
		return c
	return {}


static func product_id(sku: String) -> String:
	return PREFIX + sku


## "com.berkdemirok.midnightsyndicate.starter_pack" -> "starter_pack"; "" when the id is not ours.
static func sku_of(pid: String) -> String:
	if not pid.begins_with(PREFIX):
		return ""
	var sku: String = pid.trim_prefix(PREFIX)
	return sku if is_known(sku) else ""


static func store_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for sku: String in skus():
		out.append(product_id(sku))
	return out


static func cars_of(sku: String) -> Array:
	return (PRODUCTS[sku] as Dictionary)["cars"] if PRODUCTS.has(sku) else []


static func paints_of(sku: String) -> Array:
	return (PRODUCTS[sku] as Dictionary)["paints"] if PRODUCTS.has(sku) else []


static func is_vip_paint(color: Color) -> bool:
	return paints_of("vip_collection").has(color.to_html(false).to_upper())


static func default_save() -> Dictionary:
	return {"v": SAVE_VERSION, "products": [], "tx": []}


## Rebuilds the saved block with type checks. Missing, old or damaged data = empty (an old save has no "iap" key).
static func sanitize(raw: Variant) -> Dictionary:
	var out: Dictionary = default_save()
	if not (raw is Dictionary):
		return out
	var d: Dictionary = raw
	if d.get("products") is Array:
		for p: Variant in d["products"]:
			if p is String and is_known(p) and not (out["products"] as Array).has(p):
				(out["products"] as Array).append(p)
	if d.get("tx") is Array:
		for t: Variant in d["tx"]:
			if t is String and not (t as String).is_empty() and (t as String).length() <= 128 and not (out["tx"] as Array).has(t):
				(out["tx"] as Array).append(t)
		var tx: Array = out["tx"]
		if tx.size() > TX_KEEP:
			out["tx"] = tx.slice(tx.size() - TX_KEEP)
	return out
