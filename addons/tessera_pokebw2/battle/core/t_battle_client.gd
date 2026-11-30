class_name TBattleClient
extends RefCounted
## One player's seat in a battle, the only thing a battle scene talks to. It reports what this side
## may see (events already filtered for it), asks it to choose when its request comes, and takes its
## choices in Showdown's syntax ("move 1 terastallize", "switch 3", "move 2 1, move 1 -1" in
## doubles). The battle may run on this machine (a local session, on a worker thread) or on the
## multiplayer host; signals always arrive on the main thread.
##
## A seat is a whole side ("p1") or, when two players team up on one doubles side, one partner of it
## ("p1a", "p1b"): `side` is still the side ("p1"), `seat` names the partner and `slots` the active
## slot it starts with. A partner sees everything its side sees and gets the side's requests
## already reduced to the slots it chooses for (`TBattleRequest.slots`).

@warning_ignore("unused_signal")
signal events_received(events: Array[TBattleEvent])
@warning_ignore("unused_signal")
signal request_received(request: TBattleRequest)
@warning_ignore("unused_signal")
signal choice_rejected(message: String)
@warning_ignore("unused_signal")
signal ended(winner: String)
## Partner seats: the partner started or stopped owing a choice.
signal partner_waiting_changed(waiting: bool)

var side: String = ""
## The seat id: `side` for a whole side, `side` plus the slot letter for a partner ("p1a").
var seat: String = ""
## Active slots this seat starts with (0 = a, 1 = b); empty means the whole side.
var slots: PackedInt32Array = PackedInt32Array()
var format: String = ""
var last_request: TBattleRequest
## Why the battle ended, set before `ended`: "" for a normal win, or a TBattleSession reason
## (forfeit, cancelled, timeout, opponent left, host left).
var end_reason: String = ""
## Partner seats: true while the partner still owes a choice for the current request.
var partner_waiting: bool = false


func choose(_choice: String) -> void:
	pass


func undo() -> void:
	pass


func forfeit() -> void:
	pass


func is_active() -> bool:
	return false


func set_partner_waiting(value: bool) -> void:
	if partner_waiting == value:
		return
	partner_waiting = value
	partner_waiting_changed.emit(value)


func is_partner() -> bool:
	return not slots.is_empty()


## Whether a choice sent from this seat may have to wait for another player's. False when the
## game plays every other seat: it answers at once, so there is nothing to wait for or to cancel.
func waits_for_players() -> bool:
	return true
