extends BattleAbility

func on_try_add_volatile(battle: Variant, status: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "flinch"):
		return JS.NULL
	return null

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (((JS.getp(effect, "name") == "Intimidate")) and (JS.truthy(JS.getp(boost, "atk")))):
		JS.del(boost, "atk")
		battle.add("-fail", target, "unboost", "atk", "[from] ability: Inner Focus", ("[of] " + JS.string(target)))
	return null
