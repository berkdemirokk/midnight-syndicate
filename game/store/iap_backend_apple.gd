class_name IapBackendApple
extends IapBackend
## StoreKit through the godot-ios-plugins "InAppStore" singleton (MIT, built in CI: .github/workflows/build-ios.yml,
## patched by tools/ios/patch_inappstore.py to report error codes and Ask to Buy). Exists only on a device build.

const SINGLETON: String = "InAppStore"
const SK_ERROR_PAYMENT_CANCELLED: int = 2  ## SKErrorPaymentCancelled

var _store: Object = null


static func available() -> bool:
	return Engine.has_singleton(SINGLETON)


func _init() -> void:
	if available():
		_store = Engine.get_singleton(SINGLETON)
		_store.set_auto_finish_transaction(false)  # a transaction is closed only after the entitlement is saved


func backend_name() -> String:
	return "apple"


func request_products(ids: PackedStringArray) -> bool:
	return _store != null and _store.request_product_info({"product_ids": ids}) == OK


func purchase(product_id: String) -> bool:
	return _store != null and _store.purchase({"product_id": product_id}) == OK


func restore() -> bool:
	return _store != null and _store.restore_purchases() == OK


func finish(product_id: String) -> void:
	if _store != null:
		_store.finish_transaction(product_id)


func poll() -> void:
	if _store == null:
		return
	while _store.get_pending_event_count() > 0:
		var e: Variant = _store.pop_pending_event()
		if e is Dictionary:
			var ev: Dictionary = map_event(e)
			if not ev.is_empty():
				events.append(ev)


## Plugin event -> normalized event ({} = nothing to report, e.g. the "purchasing" progress ticks).
static func map_event(e: Dictionary) -> Dictionary:
	var type: String = str(e.get("type", ""))
	var result: String = str(e.get("result", ""))
	var err: String = str(e.get("error", ""))
	if type == "product_info":
		if result != "ok":
			return {"type": "products", "result": "error", "items": {}, "error": err}
		var items: Dictionary = {}
		var ids: Array = _arr(e.get("ids"))
		var prices: Array = _arr(e.get("localized_prices"))
		var titles: Array = _arr(e.get("titles"))
		var descs: Array = _arr(e.get("descriptions"))
		for i: int in ids.size():
			items[str(ids[i])] = {
				"price": prices[i] if i < prices.size() and prices[i] is String else "",
				"title": str(titles[i]) if i < titles.size() else "",
				"desc": str(descs[i]) if i < descs.size() else ""}
		return {"type": "products", "result": "ok", "items": items, "error": ""}
	if type == "purchase":
		var pid: String = str(e.get("product_id", ""))
		match result:
			"ok":
				return {"type": "purchase", "result": "ok", "product_id": pid, "transaction_id": str(e.get("transaction_id", "")), "error": ""}
			"deferred":
				return {"type": "purchase", "result": "pending", "product_id": pid, "transaction_id": "", "error": ""}
			"error":
				var cancelled: bool = int(e.get("error_code", -1)) == SK_ERROR_PAYMENT_CANCELLED
				return {"type": "purchase", "result": "cancelled" if cancelled else "error", "product_id": pid, "transaction_id": "", "error": err}
			"unhandled":
				return {"type": "purchase", "result": "error", "product_id": pid, "transaction_id": "", "error": "unhandled"}
		return {}  # "progress": the sheet is still open
	if type == "restore":
		if result == "ok":
			return {"type": "restore", "result": "ok", "product_id": str(e.get("product_id", "")), "transaction_id": str(e.get("transaction_id", "")), "error": ""}
		if result == "completed" or result == "error":
			return {"type": "restore", "result": result, "error": err}
	return {}


static func _arr(v: Variant) -> Array:
	return Array(v) if v is Array or v is PackedStringArray or v is PackedFloat32Array or v is PackedFloat64Array else []
