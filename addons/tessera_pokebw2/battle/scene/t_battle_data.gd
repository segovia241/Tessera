class_name TBattleData
extends Resource
## What the scene needs to know about moves that a request does not say: their type, and the
## display name of Max Moves (requests give only their id). The default resource holds small
## tables; a game can fill them or extend this class and override both methods to read its Dex.

@export var move_types: Dictionary[String, String] = {}
@export var move_names: Dictionary[String, String] = {}


func move_type(move_id: String) -> String:
	return move_types.get(move_id, "")


func move_name(move_id: String, fallback: String) -> String:
	return move_names.get(move_id, fallback)
