extends BattleMove

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.side.foeSidesWithConditions()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		side.addSideCondition("stealthrock")
	return null
