extends BattleItem

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "slp"):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "slp"):
		pokemon.cureStatus()
	return null
