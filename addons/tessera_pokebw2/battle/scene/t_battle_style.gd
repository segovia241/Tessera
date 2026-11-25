class_name TBattleStyle
extends Resource
## Colors and thresholds the battle scene reads at run time: type colors (move buttons, Tera badges),
## status colors (HP box badges) and when an HP bar turns yellow or red. Everything else about the
## look lives in the scene's Theme.

@export var type_colors: Dictionary[String, Color] = {}
@export var status_colors: Dictionary[String, Color] = {}
@export var unknown_type_color: Color = Color(0.45, 0.47, 0.52)
## Below this fraction of max HP the bar uses the `BattleHpBarMid` variation.
@export_range(0.0, 1.0) var hp_mid_ratio: float = 0.5
## Below this fraction of max HP the bar uses the `BattleHpBarLow` variation.
@export_range(0.0, 1.0) var hp_low_ratio: float = 0.2


func type_color(type_name: String) -> Color:
	return type_colors.get(type_name.capitalize(), unknown_type_color)


func status_color(status: String) -> Color:
	return status_colors.get(status, unknown_type_color)


func hp_variation(ratio: float) -> StringName:
	if ratio <= hp_low_ratio:
		return &"BattleHpBarLow"
	if ratio <= hp_mid_ratio:
		return &"BattleHpBarMid"
	return &"BattleHpBarHigh"
