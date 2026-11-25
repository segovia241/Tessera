extends BattleMove

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if pokemon.ignoringItem():
		return null
	JS.setp(move, "type", battle.runEvent("Memory", pokemon, JS.NULL, move, "Normal"))
	return null
