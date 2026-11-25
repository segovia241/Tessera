extends BattleMove

func on_try_hit(battle: Variant, source: Variant = null) -> Variant:
	if ((not (JS.truthy(battle.canSwitch(source.side)))) or (JS.truthy(JS.getp(source.volatiles, "commanded")))):
		battle.add("-fail", source)
		return battle.NOT_FAIL
	if JS.truthy(JS.getp(source.volatiles, "substitute")):
		battle.add("-fail", source, "move: Shed Tail")
		return battle.NOT_FAIL
	if (JS.to_num(source.hp) <= JS.ceil_(JS.div(source.maxhp, 2))):
		battle.add("-fail", source, "move: Shed Tail", "[weak]")
		return battle.NOT_FAIL
	return null

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	battle.directDamage(JS.ceil_(JS.div(target.maxhp, 2)))
	return null

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	source.skipPursuit = true
	return null
