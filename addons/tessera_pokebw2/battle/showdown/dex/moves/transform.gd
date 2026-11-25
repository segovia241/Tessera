extends BattleMove

func on_hit(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	return pokemon.transformInto(target)
