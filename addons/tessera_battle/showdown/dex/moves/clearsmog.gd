extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	target.clearBoosts()
	battle.add("-clearboost", target)
	return null
