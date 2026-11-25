extends BattleMove

func condition__on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (((((JS.getp(effect, "effectType") == "Move")) and (JS.getp(effect, "infiltrates")))) and (not (target.isAlly(source)))):
		return null
	if ((source) and ((not JS.seq(target, source)))):
		var showMsg: Variant = false
		var i: Variant = null
		for _k1: Variant in JS.keys(boost):
			i = _k1
			if (JS.to_num(JS.getp(boost, i)) < 0):
				JS.del(boost, i)
				showMsg = true
		if ((showMsg) and (not (JS.truthy(JS.getp((effect), "secondaries"))))):
			battle.add("-activate", target, "move: Mist")
	return null

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "Mist")
	return null

func condition__on_side_end(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sideend", side, "Mist")
	return null
