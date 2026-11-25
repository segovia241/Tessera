extends BattleItem

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trapped = false
	return null

func on_maybe_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.maybeTrapped = false
	return null
