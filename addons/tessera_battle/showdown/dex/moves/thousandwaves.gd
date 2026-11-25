extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.isActive:
		target.addVolatile("trapped", source, move, "trapper")
	return null
