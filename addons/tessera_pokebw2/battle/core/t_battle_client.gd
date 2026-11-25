class_name TBattleClient
extends RefCounted
## One player's seat in a battle, the only thing a battle scene talks to. It reports what this side
## may see (events already filtered for it), asks it to choose when its request comes, and takes its
## choices in Showdown's syntax ("move 1 terastallize", "switch 3", "move 2 1, move 1 -1" in
## doubles). The battle may run on this machine (a local session, on a worker thread) or on the
## multiplayer host; signals always arrive on the main thread.

signal events_received(events: Array[TBattleEvent])
signal request_received(request: TBattleRequest)
signal choice_rejected(message: String)
signal ended(winner: String)

var side: String = ""
var format: String = ""
var last_request: TBattleRequest
## Why the battle ended, set before `ended`: "" for a normal win, or a TBattleSession reason
## (forfeit, cancelled, timeout, opponent left, host left).
var end_reason: String = ""


func choose(_choice: String) -> void:
	pass


func undo() -> void:
	pass


func forfeit() -> void:
	pass


func is_active() -> bool:
	return false
