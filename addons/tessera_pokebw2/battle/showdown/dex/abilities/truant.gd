extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("truant")
	if ((JS.truthy(pokemon.activeTurns)) and ((((not (pokemon.moveThisTurnResult == null))) or (not (JS.truthy(battle.queue.willMove(pokemon))))))):
		pokemon.addVolatile("truant")
	return null

func on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.removeVolatile("truant"):
		battle.add("cant", pokemon, "ability: Truant")
		return false
	pokemon.addVolatile("truant")
	return null
