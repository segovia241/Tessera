extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.adjacentAllies()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		battle.heal(JS.div(ally.baseMaxhp, 4), ally, pokemon)
	return null
