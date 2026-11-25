extends BattleCondition

func on_drag_out(battle: Variant) -> Variant:
	return false

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trapped = true
	return null

func on_before_turn(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.queue.cancelAction(pokemon)
	return null
