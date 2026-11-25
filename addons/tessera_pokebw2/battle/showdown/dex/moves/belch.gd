extends BattleMove

func on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (pokemon.ateBerry):
		pokemon.disableMove("belch")
	return null

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return source.ateBerry
