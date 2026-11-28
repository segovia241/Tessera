extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(target.status, "psn")) or (JS.seq(target.status, "tox"))):
		return (not not (JS.truthy(battle.boost({"atk": -1, "spa": -1, "spe": -1}, target, source, move))))
	return false
