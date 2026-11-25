class_name TNetUpnpPortMapper
extends TNetPortMapper
## Port forwarding with Godot's UPNP class (UDP, Internet Gateway Device).

var _upnp: UPNP = UPNP.new()


func discover(timeout_ms: int) -> int:
	if _upnp.discover(timeout_ms, 2, "InternetGatewayDevice") != UPNP.UPNP_RESULT_SUCCESS:
		return NO_ROUTER
	var gateway: UPNPDevice = _upnp.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return NOT_ALLOWED
	return FOUND


func add_mapping(port: int, description: String) -> bool:
	return _upnp.add_port_mapping(port, port, description, "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS


func external_address() -> String:
	return _upnp.query_external_address()


func delete_mapping(port: int) -> void:
	_upnp.delete_port_mapping(port, "UDP")
