extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.syrupTriggered:
		return null
	pokemon.syrupTriggered = true
	battle.add("-ability", pokemon, "Supersweet Syrup")
	var _it1: Variant = pokemon.adjacentFoes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(JS.getp(target.volatiles, "substitute")):
			battle.add("-immune", target)
		else:
			battle.boost({"evasion": -1}, target, pokemon, JS.NULL, true)
	return null
