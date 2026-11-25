extends BattleMove

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-start", pokemon, "Syrup Bomb")
	return null

func condition__on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(battle.effectState, "source"))) and (not (JS.truthy(JS.getp(JS.getp(battle.effectState, "source"), "isActive"))))):
		pokemon.removeVolatile("syrupbomb")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"spe": -1}, pokemon, JS.getp(battle.effectState, "source"))
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Syrup Bomb", "[silent]")
	return null
