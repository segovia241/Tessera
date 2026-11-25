extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((not (JS.truthy(battle.canSwitch(target.side)))) or (JS.truthy(JS.getp(target.volatiles, "commanded")))):
		battle.attrLastMove("[still]")
		battle.add("-fail", target)
		return battle.NOT_FAIL
	return null

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	source.skipPursuit = true
	return null
