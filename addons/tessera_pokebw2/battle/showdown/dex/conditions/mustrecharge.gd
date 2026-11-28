extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("cant", pokemon, "recharge")
	pokemon.removeVolatile("mustrecharge")
	pokemon.removeVolatile("truant")
	return JS.NULL

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-mustrecharge", pokemon)
	return null
