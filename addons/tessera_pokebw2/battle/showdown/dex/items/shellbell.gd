extends BattleItem

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(move, "totalDamage"))) and (not (pokemon.forceSwitchFlag))):
		battle.heal(JS.div(JS.getp(move, "totalDamage"), 8), pokemon)
	return null
