class_name TBattleData
extends Resource
## What the scene needs to know about moves that a request does not say: their type. The default
## resource holds a small table; a game can point `move_types` at a full table or extend this class
## and override `move_type` to read its Dex.

@export var move_types: Dictionary[String, String] = {}


func move_type(move_id: String) -> String:
	return move_types.get(move_id, "")
