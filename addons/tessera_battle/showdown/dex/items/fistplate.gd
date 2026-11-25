extends BattleItem

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((null if JS.nullish(move) else JS.getp(move, "type")) == "Fighting"):
		return battle.chainModify([4915, 4096])
	return null

func on_take_item(battle: Variant, item: Variant = null, pokemon: Variant = null, source: Variant = null) -> Variant:
	if ((JS.seq((null if JS.nullish(source) else JS.getp(source.baseSpecies, "num")), 493)) or (JS.seq(JS.getp(pokemon.baseSpecies, "num"), 493))):
		return false
	return true
