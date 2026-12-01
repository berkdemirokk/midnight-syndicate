class_name IapBackend
extends RefCounted
## Store connection. Subclasses push normalized events into the queue; IAPService pops them.
## Event shapes (all Dictionary):
##   {type: "products", result: "ok"|"error", items: {product_id: {price, title, desc}}, error}
##   {type: "purchase", result: "ok"|"pending"|"cancelled"|"error", product_id, transaction_id, error}
##   {type: "restore", result: "ok", product_id, transaction_id}  one per restored product
##   {type: "restore", result: "completed"|"error", error}

var events: Array[Dictionary] = []


func backend_name() -> String:
	return "none"


func request_products(_ids: PackedStringArray) -> bool:
	return false


func purchase(_product_id: String) -> bool:
	return false


func restore() -> bool:
	return false


## Tells the store the entitlement was saved; the transaction may now be closed.
func finish(_product_id: String) -> void:
	pass


## Apple pulls its plugin queue here; the mock has nothing to pull.
func poll() -> void:
	pass


func pop_event() -> Dictionary:
	return events.pop_front() if not events.is_empty() else {}
