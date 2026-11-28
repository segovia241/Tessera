extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((not (JS.getp(pokemon.species, "baseSpecies") == "Morpeko"))) or (pokemon.terastallized)):
		return null
	var targetForme: Variant = ("Morpeko-Hangry" if (JS.getp(pokemon.species, "name") == "Morpeko") else "Morpeko")
	pokemon.formeChange(targetForme)
	return null
