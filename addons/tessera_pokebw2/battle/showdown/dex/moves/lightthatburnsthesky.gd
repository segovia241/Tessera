extends BattleMove

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if (pokemon.getStat("atk", false, true) > pokemon.getStat("spa", false, true)):
		JS.setp(move, "category", "Physical")
	return null
