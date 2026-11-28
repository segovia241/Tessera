extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(target.item):
		return false
	var myItem: Variant = source.takeItem()
	if not (myItem):
		return false
	if ((not (JS.truthy(battle.singleEvent("TakeItem", myItem, source.itemState, target, source, move, myItem)))) or (not (target.setItem(myItem)))):
		source.item = JS.getp(myItem, "id")
		return false
	battle.add("-item", target, JS.getp(myItem, "name"), "[from] move: Bestow", ("[of] " + JS.string(source)))
	return null
