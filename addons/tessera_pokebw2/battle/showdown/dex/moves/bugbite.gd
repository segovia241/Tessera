extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var item: Variant = target.getItem()
	if ((((JS.truthy(source.hp)) and (JS.getp(item, "isBerry")))) and (target.takeItem(source))):
		battle.add("-enditem", target, JS.getp(item, "name"), "[from] stealeat", "[move] Bug Bite", ("[of] " + JS.string(source)))
		if JS.truthy(battle.singleEvent("Eat", item, target.itemState, source, source, move)):
			battle.runEvent("EatItem", source, source, move, item)
			if JS.seq(JS.getp(item, "id"), "leppaberry"):
				target.staleness = "external"
		if JS.truthy(JS.getp(item, "onEat")):
			source.ateBerry = true
	return null
