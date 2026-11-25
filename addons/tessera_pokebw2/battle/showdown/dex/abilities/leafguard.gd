extends BattleAbility

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.includes(["sunnyday", "desolateland"], target.effectiveWeather()):
		if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
			battle.add("-immune", target, "[from] ability: Leaf Guard")
		return false
	return null

func on_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(status, "id"), "yawn")) and (JS.includes(["sunnyday", "desolateland"], target.effectiveWeather()))):
		battle.add("-immune", target, "[from] ability: Leaf Guard")
		return JS.NULL
	return null
