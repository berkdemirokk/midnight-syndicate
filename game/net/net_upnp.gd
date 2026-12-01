class_name NetUpnp
extends RefCounted
## Asks the home router (UPnP) to forward the game's UDP port to this device and reports the router's external
## address: what lets a friend on another network join with no account and no server. The search takes seconds, so it
## runs on a thread; the session polls it. `open` is the whole exchange and takes any object with the UPNP methods,
## so tests pass a fake router.

const NO_GATEWAY: String = "no_gateway"  ## no UPnP router answered (UPnP off, or not a home network)
const MAP_REFUSED: String = "map_refused"  ## the router refused the port (in use, or mapping not allowed)
const NO_ADDRESS: String = "no_address"  ## the router gave no external IPv4 address
const DOUBLE_NAT: String = "double_nat"  ## the router's own address is private: it sits behind another NAT
const DESCRIPTION: String = "Street Empire"
const PROTOCOL: String = "UDP"
const LEASE_S: int = 14400  ## the mapping expires by itself after 4 h if the game dies before it can remove it

var _thread: Thread = null
var _upnp: Object = null
var _port: int = 0
var _mapped: bool = false


## Blocking: finds the gateway, maps `port` (UDP, same port outside) and reads the external address.
## {"ok": bool, "reason": "" or one of the keys above, "address": String}. A mapping that cannot be used is removed.
static func open(upnp: Object, port: int) -> Dictionary:
	if int(upnp.discover(NetConfig.UPNP_DISCOVER_MS, 2, "InternetGatewayDevice")) != UPNP.UPNP_RESULT_SUCCESS:
		return _fail(NO_GATEWAY)
	var gateway: Object = upnp.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return _fail(NO_GATEWAY)
	# Some routers refuse a lease time and only take permanent mappings (0): try the lease first.
	if int(upnp.add_port_mapping(port, port, DESCRIPTION, PROTOCOL, LEASE_S)) != UPNP.UPNP_RESULT_SUCCESS \
			and int(upnp.add_port_mapping(port, port, DESCRIPTION, PROTOCOL, 0)) != UPNP.UPNP_RESULT_SUCCESS:
		return _fail(MAP_REFUSED)
	var address: String = str(upnp.query_external_address())
	var reason: String = ""
	if NetInvite.ipv4_bytes(address).is_empty():
		reason = NO_ADDRESS
	elif not NetInvite.is_public_ipv4(address):
		reason = DOUBLE_NAT
	if reason != "":
		upnp.delete_port_mapping(port, PROTOCOL)
		return _fail(reason)
	return {"ok": true, "reason": "", "address": address}


## Starts the exchange on a thread. `upnp`: a fake router in tests, else Godot's UPNP.
func start(port: int, upnp: Object = null) -> void:
	_port = port
	_upnp = upnp if upnp != null else UPNP.new()
	_thread = Thread.new()
	_thread.start(NetUpnp.open.bind(_upnp, _port))


## The result once the exchange has finished, {} while it runs or after it was read.
func poll() -> Dictionary:
	if _thread == null or _thread.is_alive():
		return {}
	var result: Dictionary = _thread.wait_to_finish()
	_thread = null
	_mapped = bool(result.get("ok", false))
	return result


## Removes the port mapping (waits for a running exchange first). Call when the server stops.
func close() -> void:
	if _thread != null:
		_mapped = bool((_thread.wait_to_finish() as Dictionary).get("ok", false))
		_thread = null
	if _mapped and _upnp != null:
		_upnp.delete_port_mapping(_port, PROTOCOL)
	_mapped = false


static func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "address": ""}
