extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_move_fail(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(move, "multihit")):
		return null
	battle.damage(JS.round_(JS.div(source.maxhp, 2)), source, source, battle.dex.conditions.get_("Steel Beam"))
	return null
