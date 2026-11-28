extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "category") == "Special"):
		target.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"spd": 1})
	return null
