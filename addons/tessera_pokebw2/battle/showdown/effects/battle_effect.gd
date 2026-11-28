class_name BattleEffect
extends Resource

@export var event_priorities: Dictionary[StringName, int] = {}


func describe() -> String:
	var s: Script = get_script()
	return String(s.get_global_name()) if s != null and not s.get_global_name().is_empty() else "BattleEffect"
