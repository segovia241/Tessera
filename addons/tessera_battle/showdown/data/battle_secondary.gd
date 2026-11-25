class_name BattleSecondary
extends Resource

@export_range(0, 100) var chance: int = 0
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "brn,par,psn,tox,slp,frz") var status: String = ""
@export var volatile_status: String = ""
@export var boosts: Dictionary[String, int] = {}
@export var self_boosts: Dictionary[String, int] = {}
@export var side_condition: String = ""
@export var pseudo_weather: String = ""
@export var extra: Dictionary = {}


func is_empty() -> bool:
	return status.is_empty() and volatile_status.is_empty() and boosts.is_empty() \
		and self_boosts.is_empty() and side_condition.is_empty() and pseudo_weather.is_empty() \
		and extra.is_empty() and not has_method(&"on_hit")
