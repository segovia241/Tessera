extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_prepare_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.ignoringItem(true):
		return false
	var item: Variant = source.getItem()
	if not (JS.truthy(battle.singleEvent("TakeItem", item, source.itemState, source, source, move, item))):
		return false
	if not (JS.truthy(JS.getp(item, "fling"))):
		return false
	JS.setp(move, "basePower", JS.getp(JS.getp(item, "fling"), "basePower"))
	battle.debug(("BP: " + JS.string(JS.getp(move, "basePower"))))
	if JS.getp(item, "isBerry"):
		if source.hasAbility("cudchew"):
			battle.singleEvent("EatItem", source.getAbility(), source.abilityState, source, source, move, item)
		var _f1: Variant = func(foe: Variant = null) -> void:
			if JS.truthy(battle.singleEvent("Eat", item, source.itemState, foe, source, move)):
				battle.runEvent("EatItem", foe, source, move, item)
				if JS.seq(JS.getp(item, "id"), "leppaberry"):
					foe.staleness = "external"
			if JS.truthy(JS.getp(item, "onEat")):
				foe.ateBerry = true
		JS.setp(move, "onHit", _f1)
	elif JS.truthy(JS.getp(JS.getp(item, "fling"), "effect")):
		JS.setp(move, "onHit", JS.getp(JS.getp(item, "fling"), "effect"))
	else:
		if not (JS.truthy(JS.getp(move, "secondaries"))):
			JS.setp(move, "secondaries", [])
		if JS.getp(JS.getp(item, "fling"), "status"):
			JS.getp(move, "secondaries").append({"status": JS.getp(JS.getp(item, "fling"), "status")})
		elif JS.getp(JS.getp(item, "fling"), "volatileStatus"):
			JS.getp(move, "secondaries").append({"volatileStatus": JS.getp(JS.getp(item, "fling"), "volatileStatus")})
	source.addVolatile("fling")
	return null

func condition__on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	var item: Variant = pokemon.getItem()
	pokemon.setItem("")
	pokemon.lastItem = JS.getp(item, "id")
	pokemon.usedItemThisTurn = true
	battle.add("-enditem", pokemon, JS.getp(item, "name"), "[from] move: Fling")
	battle.runEvent("AfterUseItem", pokemon, JS.NULL, JS.NULL, item)
	pokemon.removeVolatile("fling")
	return null
