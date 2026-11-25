extends BattleMove

func on_prepare_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var _t1: Variant = (not not (JS.truthy(battle.queue.willAct())))
	return (battle.runEvent("StallMove", pokemon) if (_t1) else _t1)

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("stall")
	return null
