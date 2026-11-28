extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if (not (JS.getp(pokemon.baseSpecies, "baseSpecies") == "Terapagos")):
		return null
	if (not (JS.getp(pokemon.species, "forme") == "Terastal")):
		battle.add("-activate", pokemon, "ability: Tera Shift")
		pokemon.formeChange("Terapagos-Terastal", battle.effect, true)
	return null
