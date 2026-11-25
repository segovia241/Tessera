extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if not (target.cureStatus()):
		battle.add("-fail", source)
		battle.attrLastMove("[still]")
		return battle.NOT_FAIL
	battle.heal(JS.ceil_((source.maxhp * 0.5)), source)
	return null
