extends BattleMove

func damage_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	return JS.div(((battle.random(50, 151) * pokemon.level)), 100)
