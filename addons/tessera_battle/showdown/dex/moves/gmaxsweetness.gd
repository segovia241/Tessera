extends BattleMove

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.side.pokemon
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		ally.cureStatus()
	return null
