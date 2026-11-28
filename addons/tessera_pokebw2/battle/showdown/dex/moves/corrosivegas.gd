extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var item: Variant = target.takeItem(source)
	if item:
		battle.add("-enditem", target, JS.getp(item, "name"), "[from] move: Corrosive Gas", ("[of] " + JS.string(source)))
	else:
		battle.add("-fail", target, "move: Corrosive Gas")
	return null
