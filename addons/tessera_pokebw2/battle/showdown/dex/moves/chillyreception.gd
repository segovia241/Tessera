extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func priority_charge_callback(battle: Variant, source: Variant = null) -> Variant:
	source.addVolatile("chillyreception")
	return null

func condition__on_before_move(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(move, "id"), "chillyreception")):
		return null
	battle.add("-prepare", source, "Chilly Reception", "[premajor]")
	return null
