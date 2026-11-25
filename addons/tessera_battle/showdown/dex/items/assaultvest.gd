extends BattleItem

func on_modify_sp_d(battle: Variant, spd: Variant = null) -> Variant:
	return battle.chainModify(1.5)

func on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		var move: Variant = battle.dex.moves.get_(JS.getp(moveSlot, "id"))
		if (((JS.getp(move, "category") == "Status")) and ((not JS.seq(JS.getp(move, "id"), "mefirst")))):
			pokemon.disableMove(JS.getp(moveSlot, "id"))
	return null
