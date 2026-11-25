extends BattleMove

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var factor: Variant = 0.5
	if battle.field.isWeather("sandstorm"):
		factor = 0.667
	var success: Variant = (not not (JS.truthy(battle.heal(battle.modify(pokemon.maxhp, factor)))))
	if not (success):
		battle.add("-fail", pokemon, "heal")
		return battle.NOT_FAIL
	return success
