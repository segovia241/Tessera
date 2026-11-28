extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_flinch(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"spe": 1})
	return null
