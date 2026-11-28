class_name TBattleBackend
extends RefCounted
## A battle simulator as the session sees it. `TShowdownEngine` is the real one; tests may use
## scripted ones. It is driven from one thread at a time and runs synchronously: `start` and
## `choose` simulate until some side has to choose again, emitting `update` with the new protocol
## lines (private and public versions paired), `request` for each side that must answer and `ended`
## when the battle is over. It has no AI and no knowledge of seats or networks.

@warning_ignore("unused_signal")
signal update(events: Array[TBattleEvent])
@warning_ignore("unused_signal")
signal request(side: String, request: TBattleRequest)
@warning_ignore("unused_signal")
signal choice_rejected(side: String, message: String)
@warning_ignore("unused_signal")
signal ended(winner: String)

const SINGLES: String = "singles"
const DOUBLES: String = "doubles"

var format: String = ""
var battle_seed: String = ""
var winner: String = ""
var is_ended: bool = false


## `teams` maps "p1", "p2" to a team as Showdown export text or packed text. `options` may hold
## "names" (side to player name), "dynamax" (bool, default true), "mega_rayquaza" (bool, default true).
func start(_format: String, _teams: Dictionary[String, String], _seed: String = "", _options: Dictionary = {}) -> void:
	pass


func choose(_side: String, _choice: String) -> void:
	pass


func undo(_side: String) -> void:
	pass


## Ends the battle with `side` giving up, as Showdown's `>forfeit`. A backend that cannot leaves it
## to the session, which writes the lines itself.
func forfeit(_side: String) -> void:
	pass


func is_waiting_for(_side: String) -> bool:
	return false


func turn() -> int:
	return 0


func raw_log() -> PackedStringArray:
	return PackedStringArray()
