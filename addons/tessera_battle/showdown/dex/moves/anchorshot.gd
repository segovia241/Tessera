extends BattleMove

func secondary__on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.isActive:
		target.addVolatile("trapped", source, move, "trapper")
	return null
