extends BattleMove

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(source.volatiles, "noretreat")):
		return false
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(pokemon.addVolatile("trapped"))):
		return false
	battle.add("-start", pokemon, "move: No Retreat")
	return null
