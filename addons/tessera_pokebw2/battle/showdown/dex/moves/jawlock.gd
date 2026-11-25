extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	source.addVolatile("trapped", target, move, "trapper")
	target.addVolatile("trapped", source, move, "trapper")
	return null
