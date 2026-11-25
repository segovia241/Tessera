extends BattleItem

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "confusion")):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("confusion")
	return null
