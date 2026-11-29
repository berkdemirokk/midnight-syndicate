extends SceneTree
## One real UPnP exchange with this network's router, for the owner check in docs/design/ONLINE_INTERNET.md:
##   godot --headless --path game -s res://devtools/net_upnp_probe.gd [-- --port=24580]
## Maps the UDP port, reads the router's answer and removes the mapping again at once. Prints the outcome and
## whether the external address is public. The address itself is never printed.


func _initialize() -> void:
	var port: int = int(NetConfig.cmdline_value("port", str(NetConfig.DEFAULT_PORT)))
	var router := UPNP.new()
	var t0: int = Time.get_ticks_msec()
	var out: Dictionary = NetUpnp.open(router, port)
	var ms: int = Time.get_ticks_msec() - t0
	if bool(out["ok"]):
		var removed: int = router.delete_port_mapping(port, NetUpnp.PROTOCOL)
		print("[upnp] ok: UDP %d mapped, external address is public, invite can be made; mapping removed (result %d), %d ms" % [port, removed, ms])
	else:
		print("[upnp] failed: %s, %d device(s) answered, %d ms" % [out["reason"], router.get_device_count(), ms])
	quit(0 if bool(out["ok"]) else 1)
