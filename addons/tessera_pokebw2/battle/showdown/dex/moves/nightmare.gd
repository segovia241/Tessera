extends BattleMove

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((not JS.seq(pokemon.status, "slp"))) and (not (pokemon.hasAbility("comatose")))):
		return false
	battle.add("-start", pokemon, "Nightmare")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.damage(JS.div(pokemon.baseMaxhp, 4))
	return null
