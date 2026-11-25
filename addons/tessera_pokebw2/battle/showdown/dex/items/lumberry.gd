extends BattleItem

func on_after_set_status(battle: Variant, status: Variant = null, pokemon: Variant = null) -> Variant:
	pokemon.eatItem()
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(pokemon.status)) or (JS.truthy(JS.getp(pokemon.volatiles, "confusion")))):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.cureStatus()
	pokemon.removeVolatile("confusion")
	return null
