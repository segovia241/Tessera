extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"atk": 2, "spa": 2, "spe": 2, "def": 2, "spd": 2}, pokemon)
	return null

func on_drag_out(battle: Variant) -> Variant:
	return false

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trapped = true
	return null
