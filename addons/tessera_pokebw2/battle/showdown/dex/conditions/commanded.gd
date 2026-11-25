extends BattleCondition

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"atk": 2, "spa": 2, "spe": 2, "def": 2, "spd": 2}, pokemon)
	return null

func on_drag_out(battle: Variant) -> Variant:
	return false

func on_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.trapped = true
	return null
