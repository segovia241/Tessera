extends BattleAbility

func on_ally_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "slp"):
		battle.debug("Sweet Veil interrupts sleep")
		var effectHolder: Variant = JS.getp(battle.effectState, "target")
		battle.add("-block", target, "ability: Sweet Veil", ("[of] " + JS.string(effectHolder)))
		return JS.NULL
	return null

func on_ally_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "yawn"):
		battle.debug("Sweet Veil blocking yawn")
		var effectHolder: Variant = JS.getp(battle.effectState, "target")
		battle.add("-block", target, "ability: Sweet Veil", ("[of] " + JS.string(effectHolder)))
		return JS.NULL
	return null
