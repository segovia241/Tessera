extends BattleMove

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(source.volatiles, "dynamax"))):
		return null
	var _it1: Variant = source.alliesAndSelf()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		battle.boost({"spe": 1}, pokemon)
	return null
