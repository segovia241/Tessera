extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(pokemon.item):
		return null
	var _f2: Variant = func(target: Variant = null) -> Variant:
		var _t1: Variant = (target.usedItemThisTurn if JS.truthy(target.lastItem) else target.lastItem)
		return ((pokemon.isAdjacent(target) if (_t1) else _t1))
	var pickupTargets: Variant = JS.filter(battle.getAllActive(), _f2)
	if not (JS.truthy(pickupTargets.size())):
		return null
	var randomTarget: Variant = battle.sample(pickupTargets)
	var item: Variant = randomTarget.lastItem
	randomTarget.lastItem = ""
	battle.add("-item", pokemon, battle.dex.items.get_(item), "[from] ability: Pickup")
	pokemon.setItem(item)
	return null
