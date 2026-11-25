extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (JS.truthy(source.status)):
		return false
	JS.setp(move, "status", source.status)
	return null

func self__on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.cureStatus()
	return null
