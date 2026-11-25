extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.swordBoost:
		return null
	pokemon.swordBoost = true
	battle.boost({"atk": 1}, pokemon)
	return null
