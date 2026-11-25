extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if (((JS.join(target.getTypes()) == "Water")) or (not (target.setType("Water")))):
		battle.add("-fail", target)
		return JS.NULL
	battle.add("-start", target, "typechange", "Water")
	return null
