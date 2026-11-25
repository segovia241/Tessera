extends BattleAbility

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(pokemon.activeTurns):
		battle.boost({"spe": 1})
	return null
