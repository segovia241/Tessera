class_name TBattleLocalClient
extends TBattleClient
## A seat of a `TBattleSession` on this machine. It keeps the session alive while it is held; two
## of them on one session make a hot-seat battle (also two partners of one side against the
## computer). Get it with `TBattleSession.client(seat)`.

var session: TBattleSession


func _init(p_session: TBattleSession, p_seat: String) -> void:
	session = p_session
	seat = p_seat
	side = TBattleSetup.side_of(p_seat)
	slots = p_session.setup.initial_slots(p_seat)
	format = p_session.setup.format


func choose(choice: String) -> void:
	session.choose(seat, choice, last_request.rqid if last_request != null else -1)


func undo() -> void:
	session.undo(seat)


func forfeit() -> void:
	session.forfeit(seat)


func is_active() -> bool:
	return session.is_running()


func waits_for_players() -> bool:
	for other: String in session.setup.seat_ids():
		if other != seat and not session.is_ai_seat(other):
			return true
	return false
