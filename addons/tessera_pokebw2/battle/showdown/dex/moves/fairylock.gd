extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_field_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-fieldactivate", "move: Fairy Lock")
	return null

func condition__on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.tryTrap()
	return null
