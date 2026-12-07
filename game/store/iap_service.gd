extends Node
## Real-money purchases (autoload IAPService). Apple StoreKit through the InAppStore plugin on a device build;
## a fake store only in debug builds started with --iap-mock (or set by a test). Entitlements live in GameState's
## "iap" block: saved first, then the transaction is closed, so a crash between the two just repeats the grant.
## No price is hard-coded: price_text() is whatever StoreKit returned for the player's storefront.

signal products_changed
signal purchase_finished(sku: String, result: String)  ## "ok", "duplicate", "pending", "cancelled", "error"
signal restore_finished(result: String, count: int)  ## "ok", "error"
signal entitlements_changed

const MOCK_ARG: String = "--iap-mock"
## Owner decision 2026-12-07 ("Ücretsiz, buton kalksın"): 1.0 ships free. With this false no build installs a store
## backend, the shop button is never shown and buy() refuses, on iOS too. Entitlements already saved still apply.
## Flip to true (and re-answer the App Privacy and store texts, docs/release/IAP_AUDIT.md) to bring purchases back.
const PURCHASES_ENABLED: bool = false
const POLL_S: float = 0.25
## A purchase sheet with no answer after this long frees the shop (an "error" result); a late answer still grants.
const PURCHASE_TIMEOUT_MS: int = 180000

var enabled: bool = PURCHASES_ENABLED  ## tests of the purchase flow switch it on for their own service instance
var backend: IapBackend = null
var status: String = "idle"  ## "idle", "loading", "ready", "error", "unavailable"
var busy_sku: String = ""  ## the purchase sheet is open for this product
var busy_since_ms: int = 0  ## Time.get_ticks_msec() when busy_sku was set
var restoring: bool = false
var last_error: String = ""
var pending_skus: Array[String] = []  ## Ask to Buy: waiting for approval
var _info: Dictionary = {}  ## sku -> {price, title, desc}
var _poll_t: float = 0.0
var _restored: int = 0
var _applying: bool = false


## Which backend a build gets. The mock needs a debug build AND the opt-in flag: a release export never gets it.
static func pick(has_apple: bool, is_debug: bool, mock_flag: bool) -> String:
	if has_apple:
		return "apple"
	if mock_allowed(is_debug) and mock_flag:
		return "mock"
	return "none"


static func mock_allowed(is_debug: bool = OS.is_debug_build()) -> bool:
	return is_debug


func _ready() -> void:
	if not enabled:
		status = "unavailable"
		set_process(false)
		GameState.profile_changed.connect(reapply_entitlements)
		return
	match pick(IapBackendApple.available(), OS.is_debug_build(), OS.get_cmdline_user_args().has(MOCK_ARG)):
		"apple":
			use_backend(IapBackendApple.new())
		"mock":
			use_backend(IapBackendMock.new())
		_:
			status = "unavailable"
	set_process(backend != null)
	GameState.profile_changed.connect(reapply_entitlements)


## Installs a backend and loads the products. Refuses a mock in a release build.
func use_backend(b: IapBackend, is_debug: bool = OS.is_debug_build()) -> bool:
	if b is IapBackendMock and not mock_allowed(is_debug):
		push_warning("IAPService: mock store refused in a release build")
		return false
	backend = b
	status = "idle"
	reapply_entitlements()
	refresh_products()
	set_process(true)
	return true


func _process(delta: float) -> void:
	_poll_t += delta
	if _poll_t >= POLL_S:
		_poll_t = 0.0
		pump()


## Pulls the store's queue and handles every event. Tests call it instead of waiting for frames.
func pump() -> void:
	if backend == null:
		return
	backend.poll()
	if not busy_sku.is_empty() and Time.get_ticks_msec() - busy_since_ms > PURCHASE_TIMEOUT_MS:
		var sku: String = busy_sku
		busy_sku = ""
		last_error = "timeout"
		purchase_finished.emit(sku, "error")
	while true:
		var e: Dictionary = backend.pop_event()
		if e.is_empty():
			break
		_on_event(e)


## The shop button is shown only when a store exists on this build.
func store_visible() -> bool:
	return enabled and backend != null


func backend_name() -> String:
	return backend.backend_name() if backend != null else "none"


func refresh_products() -> void:
	if backend == null:
		status = "unavailable"
		return
	status = "loading"
	last_error = ""
	if not backend.request_products(IapCatalog.store_ids()):
		status = "error"
		last_error = "request"
	products_changed.emit()


func price_text(sku: String) -> String:
	return str((_info.get(sku, {}) as Dictionary).get("price", ""))


func can_buy(sku: String) -> bool:
	return enabled and backend != null and status == "ready" and busy_sku.is_empty() and not restoring \
		and _info.has(sku) and not is_owned(sku) and not pending_skus.has(sku)


## Starts the purchase sheet. The outcome arrives through purchase_finished.
func buy(sku: String) -> bool:
	if not can_buy(sku):
		return false
	busy_sku = sku
	busy_since_ms = Time.get_ticks_msec()
	if not backend.purchase(IapCatalog.product_id(sku)):
		busy_sku = ""
		purchase_finished.emit(sku, "error")
		return false
	return true


func restore() -> bool:
	if backend == null or restoring or not busy_sku.is_empty():
		return false
	restoring = true
	_restored = 0
	if not backend.restore():
		restoring = false
		restore_finished.emit("error", 0)
		return false
	return true


func is_owned(sku: String) -> bool:
	return GameState.iap_owns(sku)


func has_vip() -> bool:
	for sku: String in IapCatalog.PRODUCTS:
		if is_owned(sku) and bool((IapCatalog.PRODUCTS[sku] as Dictionary)["vip"]):
			return true
	return false


## Colours the garage adds to its swatches, in shop order.
func extra_paints() -> Array[Color]:
	var out: Array[Color] = []
	for sku: String in IapCatalog.PRODUCTS:
		if is_owned(sku):
			for hex: Variant in IapCatalog.paints_of(sku):
				out.append(Color(str(hex)))
	return out


## Owned products give their cars, but only once the career rep that normally opens each car is reached:
## a pack never skips the rep gate, so nobody starts with a supercar. Idempotent: runs at start, after every
## grant and whenever the profile changes (rep earned in a race).
func reapply_entitlements() -> void:
	if _applying:
		return
	_applying = true
	var changed: bool = false
	for sku: String in IapCatalog.PRODUCTS:
		if is_owned(sku):
			for car: Variant in IapCatalog.cars_of(sku):
				if not CarCatalog.info(str(car)).is_empty() and GameState.get_rep() >= CarCatalog.rep_needed(str(car)) \
						and GameState.own_car(str(car)):
					changed = true
	_applying = false
	if changed:
		entitlements_changed.emit()


## True when an owned product holds this car and it is not in the garage yet (it waits for its rep gate).
func is_reserved(car_id: String) -> bool:
	if GameState.has_car(car_id):
		return false
	for sku: String in IapCatalog.PRODUCTS:
		if is_owned(sku) and IapCatalog.cars_of(sku).has(car_id):
			return true
	return false


## Cars of owned products still waiting for their rep: [{id, rep}] (owned but locked).
func locked_cars() -> Array:
	var out: Array = []
	for sku: String in IapCatalog.PRODUCTS:
		if is_owned(sku):
			for car: Variant in IapCatalog.cars_of(sku):
				if not GameState.has_car(str(car)) and GameState.get_rep() < CarCatalog.rep_needed(str(car)):
					out.append({"id": str(car), "rep": CarCatalog.rep_needed(str(car))})
	return out


func _on_event(e: Dictionary) -> void:
	match str(e.get("type", "")):
		"products":
			_on_products(e)
		"purchase":
			_on_purchase(e)
		"restore":
			_on_restore(e)


func _on_products(e: Dictionary) -> void:
	if str(e.get("result", "")) != "ok":
		status = "error"
		last_error = str(e.get("error", ""))
		products_changed.emit()
		return
	_info.clear()
	for pid: Variant in (e.get("items", {}) as Dictionary):
		var sku: String = IapCatalog.sku_of(str(pid))
		if not sku.is_empty():
			_info[sku] = (e["items"] as Dictionary)[pid]
	status = "ready" if not _info.is_empty() else "error"
	last_error = "" if status == "ready" else "no_products"
	products_changed.emit()


func _on_purchase(e: Dictionary) -> void:
	var pid: String = str(e.get("product_id", ""))
	var sku: String = IapCatalog.sku_of(pid)
	var result: String = str(e.get("result", ""))
	if busy_sku == sku:
		busy_sku = ""
	if sku.is_empty():
		if result == "ok":
			backend.finish(pid)  # not ours: close it so the queue does not repeat it
		return
	match result:
		"ok":
			pending_skus.erase(sku)
			var fresh: bool = _grant(sku, str(e.get("transaction_id", "")))
			backend.finish(pid)
			purchase_finished.emit(sku, "ok" if fresh else "duplicate")
		"pending":
			if not pending_skus.has(sku):
				pending_skus.append(sku)
			purchase_finished.emit(sku, "pending")
		"cancelled":
			purchase_finished.emit(sku, "cancelled")
		_:
			last_error = str(e.get("error", ""))
			purchase_finished.emit(sku, "error")


func _on_restore(e: Dictionary) -> void:
	var result: String = str(e.get("result", ""))
	if result == "ok":
		var pid: String = str(e.get("product_id", ""))
		var sku: String = IapCatalog.sku_of(pid)
		if not sku.is_empty():
			pending_skus.erase(sku)
			var had: bool = is_owned(sku)
			_grant(sku, str(e.get("transaction_id", "")))
			if not had:
				_restored += 1
		backend.finish(pid)
		return
	restoring = false
	if result == "completed":
		restore_finished.emit("ok", _restored)
	else:
		last_error = str(e.get("error", ""))
		restore_finished.emit("error", 0)


## True when this transaction was new. The cars are (re)granted either way.
## City packs (IapCatalog.CITY_PRODUCTS) are only granted with a transaction id: StoreKit always sends one for a real
## purchase or restore, so an event without one is refused. This is a client-side guard, not receipt validation
## (no server exists; docs/design/CITY_CONTRACT.md "Known limits").
func _grant(sku: String, transaction_id: String) -> bool:
	if IapCatalog.is_city_pack(sku) and transaction_id.strip_edges().is_empty():
		last_error = "no_transaction"
		return false
	var fresh: bool = GameState.iap_record(sku, transaction_id)
	reapply_entitlements()
	if fresh:
		entitlements_changed.emit()
	return fresh
