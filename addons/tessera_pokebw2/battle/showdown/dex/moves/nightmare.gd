extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((not JS.seq(pokemon.status, "slp"))) and (not (pokemon.hasAbility("comatose")))):
		return false
	battle.add("-start", pokemon, "Nightmare")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.damage(JS.div(pokemon.baseMaxhp, 4))
	return null
