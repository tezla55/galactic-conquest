class_name GcUpnp
extends RefCounted


const DESCRIPTION := "Galactic Conquest"

static func try_map_port(port: int, description: String = DESCRIPTION) -> Dictionary:
	var upnp := UPNP.new()
	var discover_err := upnp.discover()
	if discover_err != UPNP.UPNP_RESULT_SUCCESS:
		return {"ok": false, "reason": "no UPnP-capable router found on this network"}
	var gateway := upnp.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return {"ok": false, "reason": "this router doesn't support UPnP (or it's turned off)"}
	upnp.delete_port_mapping(port, "TCP")
	var map_err := upnp.add_port_mapping(port, port, description, "TCP", 0)
	if map_err != UPNP.UPNP_RESULT_SUCCESS:
		return {"ok": false, "reason": "the router refused the port-mapping request"}
	return {"ok": true}


static func remove_mapping(port: int) -> void:
	var upnp := UPNP.new()
	if upnp.discover() == UPNP.UPNP_RESULT_SUCCESS:
		upnp.delete_port_mapping(port, "TCP")


static var _threads: Array[Thread] = []

static func try_map_port_async(port: int, on_done: Callable, description: String = DESCRIPTION) -> void:
	var thread := Thread.new()
	_threads.append(thread)
	thread.start(func() -> void:
		var result := try_map_port(port, description)
		on_done.call_deferred(result)
		_join_thread.call_deferred(thread)
	)


static func _join_thread(thread: Thread) -> void:
	thread.wait_to_finish()
	_threads.erase(thread)
