extends BattleMove

func secondary__on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (null if JS.nullish(target) else target.statsRaisedThisTurn):
		target.addVolatile("confusion", source, move)
	return null
