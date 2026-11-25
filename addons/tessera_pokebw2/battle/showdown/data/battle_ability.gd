class_name BattleAbility
extends BattleEventEffect

@export var rating: float = 0.0
@export var flags: PackedStringArray = PackedStringArray()
@export var suppress_weather: bool = false
@export var condition: BattleCondition


func has_flag(flag: String) -> bool:
	return flags.has(flag)


func get_effect_type() -> String:
	return "Ability"
