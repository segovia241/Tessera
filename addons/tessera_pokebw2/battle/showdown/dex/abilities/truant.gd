extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("truant")
	if ((JS.truthy(pokemon.activeTurns)) and ((((not (pokemon.moveThisTurnResult == null))) or (not (JS.truthy(battle.queue.willMove(pokemon))))))):
		pokemon.addVolatile("truant")
	return null

func on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.removeVolatile("truant"):
		battle.add("cant", pokemon, "ability: Truant")
		return false
	pokemon.addVolatile("truant")
	return null
