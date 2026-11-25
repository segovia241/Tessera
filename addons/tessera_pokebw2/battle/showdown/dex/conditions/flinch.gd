extends BattleCondition

func on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("cant", pokemon, "flinch")
	battle.runEvent("Flinch", pokemon)
	return false
