extends BattleMove

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.volatiles, "focusenergy")):
		return false
	if ((JS.truthy(effect)) and (JS.includes(["costar", "imposter", "psychup", "transform"], JS.getp(effect, "id")))):
		battle.add("-start", target, "move: Dragon Cheer", "[silent]")
	else:
		battle.add("-start", target, "move: Dragon Cheer")
	JS.setp(battle.effectState, "hasDragonType", target.hasType("Dragon"))
	return null

func condition__on_modify_crit_ratio(battle: Variant, critRatio: Variant = null, source: Variant = null) -> Variant:
	return (critRatio + ((2 if JS.truthy(JS.getp(battle.effectState, "hasDragonType")) else 1)))
