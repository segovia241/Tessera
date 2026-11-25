extends BattleMove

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
