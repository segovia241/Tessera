extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(target.item):
			battle.add("-item", target, JS.getp(target.getItem(), "name"), "[from] ability: Frisk", ("[of] " + JS.string(pokemon)))
	return null
