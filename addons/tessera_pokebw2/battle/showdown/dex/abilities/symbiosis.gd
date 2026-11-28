extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_ally_after_use_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(pokemon.switchFlag):
		return null
	var source: Variant = JS.getp(battle.effectState, "target")
	var myItem: Variant = JS.call_method(source, "takeItem", [])
	if not (JS.truthy(myItem)):
		return null
	if ((not (JS.truthy(battle.singleEvent("TakeItem", myItem, JS.getp(source, "itemState"), pokemon, source, battle.effect, myItem)))) or (not (pokemon.setItem(myItem)))):
		JS.setp(source, "item", JS.getp(myItem, "id"))
		return null
	battle.add("-activate", source, "ability: Symbiosis", myItem, ("[of] " + JS.string(pokemon)))
	return null
