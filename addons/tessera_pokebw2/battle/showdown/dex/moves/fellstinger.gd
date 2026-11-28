extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((not (target)) or (target.fainted))) or ((JS.to_num(target.hp) <= 0))):
		battle.boost({"atk": 3}, pokemon, pokemon, move)
	return null
