extends BattleMove

func on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.getp(pokemon.getItem(), "isBerry")):
		pokemon.disableMove("stuffcheeks")
	return null

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return JS.getp(source.getItem(), "isBerry")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(battle.boost({"def": 2}))):
		return JS.NULL
	pokemon.eatItem(true)
	return null
