extends BattleMove

func on_hit(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	var item: Variant = pokemon.getItem()
	if ((((JS.getp(item, "isBerry")) or (JS.getp(item, "isGem")))) and (pokemon.takeItem(source))):
		battle.add("-enditem", pokemon, JS.getp(item, "name"), "[from] move: Incinerate")
	return null
