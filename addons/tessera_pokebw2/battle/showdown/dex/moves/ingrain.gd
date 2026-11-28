extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "move: Ingrain")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.heal(JS.div(pokemon.baseMaxhp, 16))
	return null

func condition__on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.tryTrap()
	return null

func condition__on_drag_out(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-activate", pokemon, "move: Ingrain")
	return JS.NULL
