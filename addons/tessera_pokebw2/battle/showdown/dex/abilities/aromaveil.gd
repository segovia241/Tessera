extends BattleAbility

func on_ally_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.includes(["attract", "disable", "encore", "healblock", "taunt", "torment"], JS.getp(status, "id")):
		if (JS.getp(effect, "effectType") == "Move"):
			var effectHolder: Variant = JS.getp(battle.effectState, "target")
			battle.add("-block", target, "ability: Aroma Veil", ("[of] " + JS.string(effectHolder)))
		return JS.NULL
	return null
