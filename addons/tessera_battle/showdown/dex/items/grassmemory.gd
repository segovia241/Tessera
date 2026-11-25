extends BattleItem

func on_take_item(battle: Variant, item: Variant = null, pokemon: Variant = null, source: Variant = null) -> Variant:
	if ((JS.seq((null if JS.nullish(source) else JS.getp(source.baseSpecies, "num")), 773)) or (JS.seq(JS.getp(pokemon.baseSpecies, "num"), 773))):
		return false
	return true
