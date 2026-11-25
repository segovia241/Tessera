class_name TNetPortMapper
extends RefCounted
## Asks the router to forward a port. TNetEnetTransport calls these methods on a background thread,
## one attempt per instance at a time, so they may block. TNetUpnpPortMapper is the real one; tests
## inject fakes through TNetEnetTransport.port_mapper.

const FOUND := 0
const NO_ROUTER := 1
const NOT_ALLOWED := 2


func discover(_timeout_ms: int) -> int:
	return NO_ROUTER


func add_mapping(_port: int, _description: String) -> bool:
	return false


func external_address() -> String:
	return ""


func delete_mapping(_port: int) -> void:
	pass
