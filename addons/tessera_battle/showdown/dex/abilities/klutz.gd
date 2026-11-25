extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.singleEvent("End", pokemon.getItem(), pokemon.itemState, pokemon)
	return null
