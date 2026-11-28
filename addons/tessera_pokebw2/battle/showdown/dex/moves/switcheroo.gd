extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_immunity(battle: Variant, target: Variant = null) -> Variant:
	return (not target.hasAbility("stickyhold"))

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var yourItem: Variant = target.takeItem(source)
	var myItem: Variant = source.takeItem()
	if ((((JS.seq(yourItem, false)) or (JS.seq(myItem, false)))) or (((not (yourItem)) and (not (myItem))))):
		if yourItem:
			target.item = JS.getp(yourItem, "id")
		if myItem:
			source.item = JS.getp(myItem, "id")
		return false
	if ((((myItem) and (not (JS.truthy(battle.singleEvent("TakeItem", myItem, source.itemState, target, source, move, myItem)))))) or (((yourItem) and (not (JS.truthy(battle.singleEvent("TakeItem", yourItem, target.itemState, source, target, move, yourItem))))))):
		if yourItem:
			target.item = JS.getp(yourItem, "id")
		if myItem:
			source.item = JS.getp(myItem, "id")
		return false
	battle.add("-activate", source, "move: Trick", ("[of] " + JS.string(target)))
	if myItem:
		target.setItem(myItem)
		battle.add("-item", target, myItem, "[from] move: Switcheroo")
	else:
		battle.add("-enditem", target, yourItem, "[silent]", "[from] move: Switcheroo")
	if yourItem:
		source.setItem(yourItem)
		battle.add("-item", source, yourItem, "[from] move: Switcheroo")
	else:
		battle.add("-enditem", source, myItem, "[silent]", "[from] move: Switcheroo")
	return null
