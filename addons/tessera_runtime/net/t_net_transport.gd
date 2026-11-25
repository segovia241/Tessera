class_name TNetTransport
extends RefCounted
## Base of every way to reach other players. A transport only builds and maintains the
## MultiplayerPeer that a TNetSession runs on, so ENet, WebRTC, a relay or a dedicated server can be
## swapped without touching the session or the world sync. Call poll() once per tick.

signal status_changed(text: String)
signal peer_created(peer: MultiplayerPeer)

var peer: MultiplayerPeer
var status: String = ""


func kind() -> StringName:
	return &"none"


func is_available() -> bool:
	return true


func unavailable_reason() -> String:
	return ""


func poll() -> void:
	pass


func close() -> void:
	if peer != null:
		peer.close()
	peer = null


func set_status(text: String) -> void:
	status = text
	status_changed.emit(text)
