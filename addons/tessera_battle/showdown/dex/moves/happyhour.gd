extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-activate", target, "move: Happy Hour")
	return null
