extends BattleMove

func on_try_immunity(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	return (((((pokemon.gender == "M")) and ((source.gender == "F")))) or ((((pokemon.gender == "F")) and ((source.gender == "M")))))
