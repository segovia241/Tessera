extends BattleAbility

func on_eat_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	battle.heal(JS.div(pokemon.baseMaxhp, 3))
	return null
