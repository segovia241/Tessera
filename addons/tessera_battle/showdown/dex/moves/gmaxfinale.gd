extends BattleMove

func self__on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var _it1: Variant = source.alliesAndSelf()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		battle.heal(JS.div(pokemon.maxhp, 6), pokemon, source, move)
	return null
