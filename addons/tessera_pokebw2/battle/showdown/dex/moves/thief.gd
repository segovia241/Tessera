extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(source.item)) or (JS.truthy(JS.getp(source.volatiles, "gem")))):
		return null
	var yourItem: Variant = target.takeItem(source)
	if not (yourItem):
		return null
	if ((not (JS.truthy(battle.singleEvent("TakeItem", yourItem, target.itemState, source, target, move, yourItem)))) or (not (source.setItem(yourItem)))):
		target.item = JS.getp(yourItem, "id")
		return null
	battle.add("-enditem", target, yourItem, "[silent]", "[from] move: Thief", ("[of] " + JS.string(source)))
	battle.add("-item", source, yourItem, "[from] move: Thief", ("[of] " + JS.string(target)))
	return null
