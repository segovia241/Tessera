extends BattleItem

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "brn"):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "brn"):
		pokemon.cureStatus()
	return null
