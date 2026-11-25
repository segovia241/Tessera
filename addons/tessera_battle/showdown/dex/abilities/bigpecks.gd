extends BattleAbility

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((source) and (JS.seq(target, source))):
		return null
	if ((JS.truthy(JS.getp(boost, "def"))) and ((JS.to_num(JS.getp(boost, "def")) < 0))):
		JS.del(boost, "def")
		if ((not (JS.truthy(JS.getp((effect), "secondaries")))) and ((not JS.seq(JS.getp(effect, "id"), "octolock")))):
			battle.add("-fail", target, "unboost", "def", "[from] ability: Big Pecks", ("[of] " + JS.string(target)))
	return null
