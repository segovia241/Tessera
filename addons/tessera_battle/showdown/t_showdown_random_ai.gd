class_name TShowdownRandomAI
extends RefCounted
## Showdown's random player (`PSRandomPlayerAI`): picks a legal choice for a request at random.
## `mechanics_chance` is the chance of using Mega Evolution, Z-Moves, Dynamax or Terastallization
## when available, `move_chance` the chance of moving instead of switching.

var _bot: PSRandomPlayerAI
var _choice: String = ""


func _init(seed_text: String = "", mechanics_chance: float = 0.0, move_chance: float = 1.0) -> void:
	var options: Dictionary = {"mega": mechanics_chance, "move": move_chance}
	if not seed_text.is_empty():
		options["seed"] = seed_text
	_bot = PSRandomPlayerAI.new(_capture, options)


## The choice for `request` in Showdown's syntax, or "" when the side must wait.
func choose(request: TBattleRequest) -> String:
	if request.is_wait():
		return ""
	_choice = ""
	_bot.receiveRequest(request.raw.duplicate(true))
	return _choice if not _choice.is_empty() else "default"


func _capture(choice: Variant) -> void:
	_choice = JS.string(choice)
