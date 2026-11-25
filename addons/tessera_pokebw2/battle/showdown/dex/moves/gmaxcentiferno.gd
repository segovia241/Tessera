extends BattleMove

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		pokemon.addVolatile("partiallytrapped", source, battle.dex.getActiveMove("G-Max Centiferno"))
	return null
