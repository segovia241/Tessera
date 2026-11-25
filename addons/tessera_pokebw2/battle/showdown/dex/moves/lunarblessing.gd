extends BattleMove

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var success: Variant = (not not (JS.truthy(battle.heal(battle.modify(pokemon.maxhp, 0.25)))))
	return ((pokemon.cureStatus()) or (success))
