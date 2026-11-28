extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var factor: Variant = 0.5
	if battle.field.isWeather("sandstorm"):
		factor = 0.667
	var success: Variant = (not not (JS.truthy(battle.heal(battle.modify(pokemon.maxhp, factor)))))
	if not (success):
		battle.add("-fail", pokemon, "heal")
		return battle.NOT_FAIL
	return success
