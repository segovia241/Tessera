extends BattleMove

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "move: Lucky Chant")
	return null

func condition__on_side_end(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sideend", side, "move: Lucky Chant")
	return null
