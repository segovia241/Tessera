extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var activated: Variant = false
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if ((JS.seq(pokemon, target)) or (pokemon.fainted)):
			continue
		if not (activated):
			battle.add("-ability", target, "Cotton Down")
			activated = true
		battle.boost({"spe": -1}, pokemon, target, JS.NULL, true)
	return null
