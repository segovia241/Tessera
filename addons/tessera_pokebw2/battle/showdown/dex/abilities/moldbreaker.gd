extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Mold Breaker")
	return null

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	JS.setp(move, "ignoreAbility", true)
	return null
