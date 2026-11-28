extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (((JS.getp(pokemon.baseSpecies, "baseSpecies") == "Cubone")) or ((JS.getp(pokemon.baseSpecies, "baseSpecies") == "Marowak"))):
		return battle.chainModify(2)
	return null
