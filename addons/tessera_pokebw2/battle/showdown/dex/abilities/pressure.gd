extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Pressure")
	return null

func on_deduct_pp(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if target.isAlly(source):
		return null
	return 1
