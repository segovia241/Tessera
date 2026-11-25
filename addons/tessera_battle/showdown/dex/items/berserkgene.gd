extends BattleItem

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.useItem():
		pokemon.addVolatile("confusion")
	return null
