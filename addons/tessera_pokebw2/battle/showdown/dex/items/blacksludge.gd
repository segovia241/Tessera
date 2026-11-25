extends BattleItem

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.hasType("Poison"):
		battle.heal(JS.div(pokemon.baseMaxhp, 16))
	else:
		battle.damage(JS.div(pokemon.baseMaxhp, 8))
	return null
