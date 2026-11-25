class_name TBattleLocalClient
extends TBattleClient
## A seat of a `TBattleSession` on this machine. It keeps the session alive while it is held; two
## of them on one session make a hot-seat battle. Get it with `TBattleSession.client(side)`.

var session: TBattleSession


func _init(p_session: TBattleSession, p_side: String) -> void:
	session = p_session
	side = p_side
	format = p_session.setup.format


func choose(choice: String) -> void:
	session.choose(side, choice, last_request.rqid if last_request != null else -1)


func undo() -> void:
	session.undo(side)


func forfeit() -> void:
	session.forfeit(side)


func is_active() -> bool:
	return session.is_running()


func end_reason() -> String:
	return session.end_reason
