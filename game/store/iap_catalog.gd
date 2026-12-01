class_name IapCatalog
extends RefCounted
## The five real-money products. Cosmetic or time-saver only: no stat boost, no random reward, no currency.
## Every car is a normal in-game purchase for free players (CarCatalog); a pack reserves it
## (no cash needed) but it still opens only at its normal rep gate (IAPService.reapply_entitlements).
## Prices are never stored here: StoreKit supplies the localized price at runtime (IAPService.price_text).

const PREFIX: String = "com.berkdemirok.midnightsyndicate."
const SAVE_VERSION: int = 1
const TX_KEEP: int = 200  ## newest transaction ids kept for the duplicate check

## sku -> {cars, paints (hex, no #), vip, title/desc i18n keys}. Order = shop order.
const PRODUCTS: Dictionary = {
	"starter_pack": {
		"cars": ["bosfor_kivilcim", "bosfor_serce", "bosfor_pera"], "paints": [], "vip": false,
		"title": "store.starter.title", "desc": "store.starter.desc"},
	"premium_car_collection": {
		"cars": ["bosfor_lale", "bosfor_moda", "bosfor_kartal"], "paints": [], "vip": false,
		"title": "store.premium.title", "desc": "store.premium.desc"},
	"legendary_collection": {
		"cars": ["kestrel_vanta", "noctra_titan", "kestrel_apex"], "paints": [], "vip": false,
		"title": "store.legendary.title", "desc": "store.legendary.desc"},
	"exclusive_paint_pack": {
		"cars": [], "paints": ["F2F0E6", "14B8A6", "D6336C", "E8A317", "5B6CFF", "2E2A3B", "9FE870", "B87333"], "vip": false,
		"title": "store.paints.title", "desc": "store.paints.desc"},
	"vip_collection": {
		"cars": [], "paints": ["D4AF37", "C0C7D1", "7A0019", "0B3D2E"], "vip": true,
		"title": "store.vip.title", "desc": "store.vip.desc"},
}


static func skus() -> Array[String]:
	var out: Array[String] = []
	for k: String in PRODUCTS:
		out.append(k)
	return out


static func product_id(sku: String) -> String:
	return PREFIX + sku


## "com.berkdemirok.midnightsyndicate.starter_pack" -> "starter_pack"; "" when the id is not ours.
static func sku_of(pid: String) -> String:
	if not pid.begins_with(PREFIX):
		return ""
	var sku: String = pid.trim_prefix(PREFIX)
	return sku if PRODUCTS.has(sku) else ""


static func store_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for sku: String in PRODUCTS:
		out.append(product_id(sku))
	return out


static func cars_of(sku: String) -> Array:
	return (PRODUCTS[sku] as Dictionary)["cars"] if PRODUCTS.has(sku) else []


static func paints_of(sku: String) -> Array:
	return (PRODUCTS[sku] as Dictionary)["paints"] if PRODUCTS.has(sku) else []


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
			if p is String and PRODUCTS.has(p) and not (out["products"] as Array).has(p):
				(out["products"] as Array).append(p)
	if d.get("tx") is Array:
		for t: Variant in d["tx"]:
			if t is String and not (t as String).is_empty() and (t as String).length() <= 128 and not (out["tx"] as Array).has(t):
				(out["tx"] as Array).append(t)
		var tx: Array = out["tx"]
		if tx.size() > TX_KEEP:
			out["tx"] = tx.slice(tx.size() - TX_KEEP)
	return out
