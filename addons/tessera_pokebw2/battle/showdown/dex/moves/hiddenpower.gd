extends BattleMove

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	JS.setp(move, "type", (pokemon.hpType if (pokemon.hpType) else "Dark"))
	return null
