class_name TNetTransport
extends RefCounted
## Base of every way to reach other players. A transport only builds and maintains the
## MultiplayerPeer that a TNetSession runs on, so ENet, WebRTC, a relay or a dedicated server can be
## swapped without touching the session or the world sync. Call poll() once per tick.

signal status_changed(text: String)
@warning_ignore("unused_signal")
signal peer_created(peer: MultiplayerPeer)

var peer: MultiplayerPeer
var status: String = ""
var status_key: String = ""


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
	status_key = ""
	status = text
	status_changed.emit(text)


func set_status_key(key: String, args: Dictionary = {}) -> void:
	status_key = key
	status = String(TranslationServer.translate(key)).format(args)
	status_changed.emit(status)
