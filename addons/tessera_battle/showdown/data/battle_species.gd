class_name BattleSpecies
extends BattleEventEffect

@export_group("Basics")
@export var types: Array[BattleType] = []
@export var base_stats: Dictionary[String, int] = {"hp": 1, "atk": 1, "def": 1, "spa": 1, "spd": 1, "spe": 1}
@export var abilities: Dictionary[String, BattleAbility] = {}
@export var weight_kg: float = 0.0
@export var height_m: float = 0.0
@export var color: String = ""
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, "M,F,N") var gender: String = ""
@export var gender_ratio: Dictionary[String, float] = {}
@export var egg_groups: PackedStringArray = PackedStringArray()
@export var tags: PackedStringArray = PackedStringArray()

@export_group("Forms")
@export var base_species: String = ""
@export var forme: String = ""
@export var base_forme: String = ""
@export var other_formes: PackedStringArray = PackedStringArray()
@export var changes_from: String = ""
@export var required_item: String = ""
@export var required_items: PackedStringArray = PackedStringArray()
@export var required_ability: String = ""
@export var required_move: String = ""
@export var required_tera_type: String = ""
@export var can_gigantamax: String = ""
@export var cannot_dynamax: bool = false

@export_group("Evolution")
@export var prevo: String = ""
@export var evos: PackedStringArray = PackedStringArray()
@export var evo_level: int = 0
@export var evo_type: String = ""
@export var evo_item: String = ""
@export var evo_move: String = ""
@export var evo_condition: String = ""

@export_group("Formats")
@export var tier: String = ""
@export var doubles_tier: String = ""
@export var nat_dex_tier: String = ""

@export_group("Moves")
@export var learnset: Dictionary[StringName, PackedStringArray] = {}
@export var learnset_data: Dictionary = {}
@export var pokemon_go: Dictionary = {}
@export var pokemon_go_cosmetic: Dictionary = {}
@export var orphan_learnsets: Dictionary = {}


func resolved() -> BattleSpecies:
	if raw_keys.is_empty() or raw_keys.has("baseStats"):
		return self
	for parent_name: String in [base_species, changes_from]:
		if parent_name.is_empty() or parent_name == name:
			continue
		var parent: BattleSpecies = BattleDex.get_species(parent_name)
		if parent != null and parent != self:
			return parent.resolved()
	return self


func get_type_names() -> Array[String]:
	var out: Array[String] = []
	for t: BattleType in types:
		if t != null:
			out.append(t.name)
	return out


func get_base_stat_total() -> int:
	var total: int = 0
	var stats: Dictionary[String, int] = resolved().base_stats
	for s: String in BattleUtils.STAT_IDS:
		total += int(stats.get(s, 0))
	return total


func has_type(type_name: String) -> bool:
	return get_type_names().has(type_name)


func get_learnset() -> Dictionary[StringName, PackedStringArray]:
	if not learnset.is_empty():
		return learnset
	for parent_name: String in [changes_from, base_species]:
		if parent_name.is_empty() or parent_name == name:
			continue
		var parent: BattleSpecies = BattleDex.get_species(parent_name)
		if parent != null and parent != self:
			return parent.get_learnset()
	return learnset


func can_learn(move: Variant) -> bool:
	var move_id: StringName = StringName(BattleUtils.to_id(move))
	var learnset_moves: Dictionary[StringName, PackedStringArray] = get_learnset()
	if learnset_moves.has(move_id):
		return true
	var pre: BattleSpecies = BattleDex.get_species(prevo) if not prevo.is_empty() else null
	return pre != null and pre.can_learn(move_id)


func get_effect_type() -> String:
	return "Species"
