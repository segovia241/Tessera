extends BattleItem

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(user.baseSpecies, "num"), 487)) and ((((JS.getp(move, "type") == "Ghost")) or ((JS.getp(move, "type") == "Dragon"))))):
		return battle.chainModify([4915, 4096])
	return null
