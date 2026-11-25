extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.shieldBoost:
		return null
	pokemon.shieldBoost = true
	battle.boost({"def": 1}, pokemon)
	return null
