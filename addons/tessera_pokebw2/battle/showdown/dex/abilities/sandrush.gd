extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if battle.field.isWeather("sandstorm"):
		return battle.chainModify(2)
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "sandstorm"):
		return false
	return null
