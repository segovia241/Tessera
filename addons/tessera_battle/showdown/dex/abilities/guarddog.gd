extends BattleAbility

func on_drag_out(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-activate", pokemon, "ability: Guard Dog")
	return JS.NULL

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (((JS.getp(effect, "name") == "Intimidate")) and (JS.truthy(JS.getp(boost, "atk")))):
		JS.del(boost, "atk")
		battle.boost({"atk": 1}, target, target, JS.NULL, false, true)
	return null
