extends BattleItem

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.seq(pokemon.status, "psn")) or (JS.seq(pokemon.status, "tox"))):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.seq(pokemon.status, "psn")) or (JS.seq(pokemon.status, "tox"))):
		pokemon.cureStatus()
	return null
