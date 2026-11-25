extends BattleItem

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.truthy(move)) and (((JS.seq(JS.getp(user.baseSpecies, "num"), 380)) or (JS.seq(JS.getp(user.baseSpecies, "num"), 381)))))) and ((((JS.getp(move, "type") == "Psychic")) or ((JS.getp(move, "type") == "Dragon"))))):
		return battle.chainModify([4915, 4096])
	return null
