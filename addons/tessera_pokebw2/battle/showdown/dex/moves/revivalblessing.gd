extends BattleMove

func on_try_hit(battle: Variant, source: Variant = null) -> Variant:
	var _f1: Variant = func(ally: Variant = null) -> Variant:
		return ally.fainted
	if not (JS.truthy(JS.filter(source.side.pokemon, _f1).size())):
		return false
	return null
