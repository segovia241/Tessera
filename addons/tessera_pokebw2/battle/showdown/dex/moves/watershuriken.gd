extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((((JS.getp(pokemon.species, "name") == "Greninja-Ash")) and (pokemon.hasAbility("battlebond")))) and (not (pokemon.transformed))):
		return (JS.getp(move, "basePower") + 5)
	return JS.getp(move, "basePower")
