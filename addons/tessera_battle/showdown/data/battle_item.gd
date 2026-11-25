class_name BattleItem
extends BattleEventEffect

@export_group("Tipo de objeto")
@export var is_berry: bool = false
@export var is_gem: bool = false
@export var is_pokeball: bool = false
@export var is_choice: bool = false
@export var is_primal_orb: bool = false
@export var ignore_klutz: bool = false

@export_group("Fling / Natural Gift")
@export var fling: Dictionary = {}
@export var natural_gift_power: int = 0
@export var natural_gift_type: String = ""

@export_group("Formas y mecánicas")
@export var mega_stone: Dictionary[String, String] = {}
@export var item_user: PackedStringArray = PackedStringArray()
@export var forced_forme: String = ""
@export var z_move: String = ""
@export var is_z_crystal: bool = false
@export var z_move_from: String = ""
@export var z_move_type: String = ""
@export var boosts: Dictionary[String, int] = {}
@export var condition: BattleCondition
@export var tags: PackedStringArray = PackedStringArray()


func get_effect_type() -> String:
	return "Item"
