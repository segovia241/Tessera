extends BattleAbility

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.adjacentAllies()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var allyActive: Variant = _it1[_i2]
		_i2 += 1
		if ((JS.truthy(allyActive.status)) and (battle.randomChance(3, 10))):
			battle.add("-activate", pokemon, "ability: Healer")
			allyActive.cureStatus()
	return null
