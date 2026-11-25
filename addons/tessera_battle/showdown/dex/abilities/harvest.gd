extends BattleAbility

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((battle.field.isWeather(["sunnyday", "desolateland"])) or (battle.randomChance(1, 2))):
		if ((((JS.truthy(pokemon.hp)) and (not (JS.truthy(pokemon.item))))) and (JS.getp(battle.dex.items.get_(pokemon.lastItem), "isBerry"))):
			pokemon.setItem(pokemon.lastItem)
			pokemon.lastItem = ""
			battle.add("-item", pokemon, pokemon.getItem(), "[from] ability: Harvest")
	return null
