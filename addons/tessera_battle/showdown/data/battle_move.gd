class_name BattleMove
extends BattleEventEffect

const TARGETS: String = "normal,any,adjacentAlly,adjacentAllyOrSelf,adjacentFoe,allAdjacent,allAdjacentFoes,allies,allySide,allyTeam,foeSide,all,randomNormal,scripted,self"

@export_group("Básico")
@export var type: BattleType
@export_enum("Physical", "Special", "Status") var category: String = "Status"
@export var base_power: int = 0
@export_range(0, 100) var accuracy: int = 100
@export var always_hits: bool = false
@export var pp: int = 5
@export var no_pp_boosts: bool = false
@export_range(-7, 5) var priority: int = 0
@export_custom(PROPERTY_HINT_ENUM_SUGGESTION, TARGETS) var target: String = "normal"
@export var flags: PackedStringArray = PackedStringArray()
@export var crit_ratio: int = 1

@export_group("Efectos")
@export var secondaries: Array[BattleSecondary] = []
@export_storage var single_secondary: bool = false
@export var self_effect: BattleSecondary
@export var boosts: Dictionary[String, int] = {}
@export var self_boost: Dictionary[String, int] = {}
@export var status: String = ""
@export var volatile_status: String = ""
@export var side_condition: String = ""
@export var slot_condition: String = ""
@export var pseudo_weather: String = ""
@export var weather: String = ""
@export var terrain: String = ""
@export var drain: PackedInt32Array = PackedInt32Array()
@export var recoil: PackedInt32Array = PackedInt32Array()
@export var heal: PackedInt32Array = PackedInt32Array()
@export var multihit: PackedInt32Array = PackedInt32Array()
@export var self_switch: String = ""
@export var force_switch: bool = false
@export var selfdestruct: String = ""
@export var ohko: String = ""
@export var condition: BattleCondition

@export_group("Z / Max")
@export var is_z: bool = false
@export var z_crystal: String = ""
@export var z_move_power: int = 0
@export var z_move_effect: String = ""
@export var z_move_boosts: Dictionary[String, int] = {}
@export_storage var has_z_move_data: bool = false
@export var is_max: bool = false
@export var max_pokemon: String = ""
@export var max_move_power: int = 0


func get_type_name() -> String:
	return type.name if type != null else "???"


func has_flag(flag: String) -> bool:
	return flags.has(flag)


func is_status() -> bool:
	return category == "Status"


func get_max_pp(pp_ups: int = 3) -> int:
	if no_pp_boosts:
		return pp
	return int(pp * (5 + pp_ups) / 5.0)


func get_effect_type() -> String:
	return "Move"
