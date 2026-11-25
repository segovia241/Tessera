extends BattleMove

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var types: Variant = pokemon.getTypes()
	var type: Variant = JS.getp(types, 0)
	if (type == "Bird"):
		type = "???"
	if (((type == "???")) and (JS.getp(types, 1))):
		type = JS.getp(types, 1)
	JS.setp(move, "type", type)
	return null
