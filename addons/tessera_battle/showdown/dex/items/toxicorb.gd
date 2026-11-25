extends BattleItem

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trySetStatus("tox", pokemon)
	return null
