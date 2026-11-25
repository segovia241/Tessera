class_name TBattleRecord
extends Resource
## A finished or running battle as its setup (with the seed actually used) plus every accepted input
## in order, in Showdown's input log syntax: ">p1 move 1", ">p2 undo", ">forfeit p1". Replaying it
## on a fresh backend reproduces the battle.

@export var setup: TBattleSetup
@export var inputs: PackedStringArray = PackedStringArray()
@export var winner: String = ""
@export var end_reason: String = ""
## The full protocol log with every private line, as the backend wrote it (host only).
@export var raw_log: PackedStringArray = PackedStringArray()


## Runs the whole battle again on `backend`, synchronously on the calling thread (use a worker for a
## real engine), and returns its protocol log.
func replay(backend: TBattleBackend) -> PackedStringArray:
	backend.start(setup.format, setup.teams, setup.battle_seed, setup.backend_options())
	for input: String in inputs:
		if input.begins_with(">forfeit "):
			if backend.has_method("forfeit"):
				backend.call("forfeit", input.substr(9))
			break
		var space: int = input.find(" ")
		if space < 0:
			continue
		var side: String = input.substr(1, space - 1)
		var choice: String = input.substr(space + 1)
		if choice == "undo":
			backend.undo(side)
		else:
			backend.choose(side, choice)
	return backend.raw_log()
