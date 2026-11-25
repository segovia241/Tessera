extends BattleMove

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "Embargo")
	battle.singleEvent("End", pokemon.getItem(), pokemon.itemState, pokemon)
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Embargo")
	return null
