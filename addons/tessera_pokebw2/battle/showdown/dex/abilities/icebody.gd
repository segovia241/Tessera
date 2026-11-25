extends BattleAbility

func on_weather(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(effect, "id"), "hail")) or (JS.seq(JS.getp(effect, "id"), "snowscape"))):
		battle.heal(JS.div(target.baseMaxhp, 16))
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "hail"):
		return false
	return null
