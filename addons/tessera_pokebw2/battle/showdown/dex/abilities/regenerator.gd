extends BattleAbility

func on_switch_out(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.heal(JS.div(pokemon.baseMaxhp, 3))
	return null
