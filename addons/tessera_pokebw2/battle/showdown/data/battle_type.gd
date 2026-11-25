class_name BattleType
extends BattleDexEntry

const NEUTRAL: int = 0
const WEAK: int = 1
const RESIST: int = 2
const IMMUNE: int = 3

@export var damage_taken: Dictionary[String, int] = {}
@export var hp_ivs: Dictionary[String, int] = {}
@export var hp_dvs: Dictionary[String, int] = {}


func get_multiplier_from(attacking_type: String) -> float:
	match damage_taken.get(attacking_type, NEUTRAL):
		WEAK: return 2.0
		RESIST: return 0.5
		IMMUNE: return 0.0
	return 1.0


static func get_effectiveness(source_type: Variant, target: Variant) -> int:
	if target is Array:
		var total: int = 0
		for t: Variant in target:
			total += get_effectiveness(source_type, t)
		return total

	var type_data: BattleType = _resolve(target)
	if type_data == null:
		return 0
	match type_data.damage_taken.get(_type_name(source_type), NEUTRAL):
		WEAK: return 1
		RESIST: return -1
	return 0


static func get_immunity(source_type: Variant, target: Variant) -> bool:
	if target is Array:
		for t: Variant in target:
			if not get_immunity(source_type, t):
				return false
		return true

	var type_data: BattleType = _resolve(target)
	return type_data == null or type_data.damage_taken.get(_type_name(source_type), NEUTRAL) != IMMUNE


static func get_damage_multiplier(source_type: Variant, target: Variant) -> float:
	if not get_immunity(source_type, target):
		return 0.0
	return pow(2.0, get_effectiveness(source_type, target))


static func _resolve(t: Variant) -> BattleType:
	return t if t is BattleType else BattleDex.get_type(t)


static func _type_name(t: Variant) -> String:
	return (t as BattleType).name if t is BattleType else String(t)
