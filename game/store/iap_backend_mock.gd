class_name IapBackendMock
extends IapBackend
## Fake store for tests and desktop development. IAPService refuses to build it unless IAPService.mock_allowed()
## (debug build only), so a release export can never grant a purchase without Apple.
## `next` picks the outcome of the next purchase: "ok", "cancel", "pending", "fail", "dup" (ok twice, same transaction),
## "hang" (the sheet never answers).

## Approved US preview fixtures. Production prices always come from StoreKit.
const US_PREVIEW := {
	"exclusive_paint_pack": "0.99", "starter_pack": "1.99", "vip_collection": "2.99",
	"premium_car_collection": "4.99", "legendary_collection": "9.99",
}

var next: String = "ok"
var products_fail: bool = false
var restorable: Array[String] = []  ## product ids a restore returns
var pending: Array[String] = []  ## product ids waiting for Ask to Buy approval
var finished: Array[String] = []
var _tx: int = 0


func backend_name() -> String:
	return "mock"


func request_products(ids: PackedStringArray) -> bool:
	if products_fail:
		events.append({"type": "products", "result": "error", "items": {}, "error": "mock: store offline"})
		return true
	var items: Dictionary = {}
	for pid: String in ids:
		var sku := IapCatalog.sku_of(pid)
		items[pid] = {"price": "MOCK " + str(US_PREVIEW.get(sku, "—")), "title": sku, "desc": ""}
	events.append({"type": "products", "result": "ok", "items": items, "error": ""})
	return true


func purchase(product_id: String) -> bool:
	_tx += 1
	var tid: String = "mock-tx-%d" % _tx
	match next:
		"ok":
			events.append(_ok(product_id, tid))
		"dup":
			events.append(_ok(product_id, tid))
			events.append(_ok(product_id, tid))
		"cancel":
			events.append({"type": "purchase", "result": "cancelled", "product_id": product_id, "transaction_id": "", "error": ""})
		"hang":
			pass
		"pending":
			pending.append(product_id)
			events.append({"type": "purchase", "result": "pending", "product_id": product_id, "transaction_id": "", "error": ""})
		_:
			events.append({"type": "purchase", "result": "error", "product_id": product_id, "transaction_id": "", "error": "mock: failure"})
	return true


## The parent approves a pending purchase.
func approve(product_id: String) -> void:
	if pending.has(product_id):
		pending.erase(product_id)
		_tx += 1
		events.append(_ok(product_id, "mock-tx-%d" % _tx))


func restore() -> bool:
	for pid: String in restorable:
		events.append({"type": "restore", "result": "ok", "product_id": pid, "transaction_id": "mock-restore-" + pid, "error": ""})
	events.append({"type": "restore", "result": "completed", "error": ""})
	return true


func finish(product_id: String) -> void:
	finished.append(product_id)


func _ok(product_id: String, tid: String) -> Dictionary:
	return {"type": "purchase", "result": "ok", "product_id": product_id, "transaction_id": tid, "error": ""}
