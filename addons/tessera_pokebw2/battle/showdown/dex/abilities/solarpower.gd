extends BattleAbility

func on_modify_sp_a(battle: Variant, spa: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		return battle.chainModify(1.5)
	return null

func on_weather(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not JS.seq(target.effectiveWeather(), JS.getp(effect, "id"))):
		return null
	if ((JS.seq(JS.getp(effect, "id"), "sunnyday")) or (JS.seq(JS.getp(effect, "id"), "desolateland"))):
		battle.damage(JS.div(target.baseMaxhp, 8), target, target)
	return null
