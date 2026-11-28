extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_drag_out(battle: Variant) -> Variant:
	return false

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trapped = true
	return null

func on_before_turn(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.queue.cancelAction(pokemon)
	return null
