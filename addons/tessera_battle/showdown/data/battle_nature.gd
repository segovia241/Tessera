class_name BattleNature
extends BattleDexEntry

@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "atk,def,spa,spd,spe") var plus: String = ""
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "atk,def,spa,spd,spe") var minus: String = ""


func is_neutral() -> bool:
	return plus.is_empty() and minus.is_empty()


func apply_to_stat(stat_id: String, stat: int) -> int:
	if plus == stat_id:
		return BattleUtils.trunc(float(BattleUtils.trunc(stat * 110.0, 16)) / 100.0)
	if minus == stat_id:
		return BattleUtils.trunc(float(BattleUtils.trunc(stat * 90.0, 16)) / 100.0)
	return stat
