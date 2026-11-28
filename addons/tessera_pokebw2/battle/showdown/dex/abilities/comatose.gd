extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Comatose")
	return null

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		battle.add("-immune", target, "[from] ability: Comatose")
	return false
