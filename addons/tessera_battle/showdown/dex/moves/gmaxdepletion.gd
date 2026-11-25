extends BattleMove

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		var move: Variant = pokemon.lastMove
		if ((not (JS.truthy(move))) or (JS.getp(move, "isZ"))):
			continue
		if ((JS.getp(move, "isMax")) and (JS.truthy(JS.getp(move, "baseMove")))):
			move = battle.dex.moves.get_(JS.getp(move, "baseMove"))
		var ppDeducted: Variant = pokemon.deductPP(JS.getp(move, "id"), 2)
		if JS.truthy(ppDeducted):
			battle.add("-activate", pokemon, "move: G-Max Depletion", JS.getp(move, "name"), ppDeducted)
	return null
