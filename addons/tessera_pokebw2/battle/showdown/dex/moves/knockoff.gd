extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var item: Variant = target.getItem()
	if not (JS.truthy(battle.singleEvent("TakeItem", item, target.itemState, target, target, move, item))):
		return null
	if JS.truthy(JS.getp(item, "id")):
		return battle.chainModify(1.5)
	return null

func on_after_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var item: Variant = target.takeItem()
	if item:
		battle.add("-enditem", target, JS.getp(item, "name"), "[from] move: Knock Off", ("[of] " + JS.string(source)))
	return null
