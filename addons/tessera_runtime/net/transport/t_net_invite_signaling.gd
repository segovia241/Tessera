class_name TNetInviteSignaling
extends TNetSignaling
## Manual signaling: every blob becomes a short invite code (see TNetInviteCode) that players send
## each other by chat or the system share sheet. The host shares an invite code, the joiner pastes
## it and shares back the answer code, the host pastes that.

signal code_ready(peer_id: int, code: String)

var last_code: String = ""


func send(peer_id: int, blob: Dictionary) -> void:
	last_code = TNetInviteCode.encode(blob)
	code_ready.emit(peer_id, last_code)


func submit(code: String) -> Error:
	var blob: Dictionary = TNetInviteCode.decode(code)
	if blob.is_empty():
		status_changed.emit(String(TranslationServer.translate("NET_INVITE_INVALID")))
		return ERR_INVALID_DATA
	received.emit(blob)
	return OK
