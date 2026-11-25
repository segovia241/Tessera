extends BattleItem

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(user.baseSpecies, "num"), -66)) and (JS.includes(["Poison", "Flying"], JS.getp(move, "type")))):
		return battle.chainModify([4915, 4096])
	return null

func on_take_item(battle: Variant, item: Variant = null, pokemon: Variant = null, source: Variant = null) -> Variant:
	if ((JS.seq((null if JS.nullish(source) else JS.getp(source.baseSpecies, "num")), -66)) or (JS.seq(JS.getp(pokemon.baseSpecies, "num"), -66))):
		return false
	return true
