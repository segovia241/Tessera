extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(move, "totalDamage"))) and (not (pokemon.forceSwitchFlag))):
		battle.heal(JS.div(JS.getp(move, "totalDamage"), 8), pokemon)
	return null
