extends BattleMove

func on_hit_field(battle: Variant) -> Variant:
	battle.add("-clearallboost")
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		pokemon.clearBoosts()
	return null
