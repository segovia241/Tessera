class_name BattleCondition
extends BattleEventEffect

@export var duration: int = 0
@export var counter_max: int = 0
@export var effect_type: String = ""
@export var no_copy: bool = false


func get_effect_type() -> String:
	return effect_type if not effect_type.is_empty() else "Condition"
