extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_def(battle: Variant, def: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.getp(pokemon.baseSpecies, "nfe"):
		return battle.chainModify(1.5)
	return null

func on_modify_sp_d(battle: Variant, spd: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.getp(pokemon.baseSpecies, "nfe"):
		return battle.chainModify(1.5)
	return null
