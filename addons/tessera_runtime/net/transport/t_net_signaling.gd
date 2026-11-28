class_name TNetSignaling
extends RefCounted
## Moves WebRTC session descriptions (offer or answer plus ICE candidates, as a Dictionary blob)
## between two peers before they can talk directly. TNetInviteSignaling does it by hand with
## copy-paste codes; a signaling server provider would send the same blobs over a WebSocket.

@warning_ignore("unused_signal")
signal received(blob: Dictionary)
@warning_ignore("unused_signal")
signal status_changed(text: String)


func send(_peer_id: int, _blob: Dictionary) -> void:
	pass


func poll() -> void:
	pass


func close() -> void:
	pass
