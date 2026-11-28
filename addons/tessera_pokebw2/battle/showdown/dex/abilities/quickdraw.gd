extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_fractional_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((not (JS.getp(move, "category") == "Status"))) and (battle.randomChance(3, 10))):
		battle.add("-activate", pokemon, "ability: Quick Draw")
		return 0.1
	return null
