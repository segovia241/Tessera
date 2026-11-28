extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	if battle.randomChance(1, 2):
		return null
	var _it1: Variant = source.alliesAndSelf()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(pokemon.item):
			continue
		if ((JS.truthy(pokemon.lastItem)) and (JS.getp(battle.dex.items.get_(pokemon.lastItem), "isBerry"))):
			var item: Variant = pokemon.lastItem
			pokemon.lastItem = ""
			battle.add("-item", pokemon, battle.dex.items.get_(item), "[from] move: G-Max Replenish")
			pokemon.setItem(item)
	return null
