extends BattleMove

func on_hit(battle: Variant, pokemon: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(pokemon.item)) or (not (JS.truthy(pokemon.lastItem)))):
		return false
	var item: Variant = pokemon.lastItem
	pokemon.lastItem = ""
	battle.add("-item", pokemon, battle.dex.items.get_(item), "[from] move: Recycle")
	pokemon.setItem(item, source, move)
	return null
