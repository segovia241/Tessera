extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	return battle.skillSwap(source, target)
