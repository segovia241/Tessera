extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return (JS.to_num(battle.activePerHalf) > 1)

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "zpower"):
		battle.add("-singleturn", target, "move: Follow Me", "[zeffect]")
	else:
		battle.add("-singleturn", target, "move: Follow Me")
	return null

func condition__on_foe_redirect_target(battle: Variant, target: Variant = null, source: Variant = null, source2: Variant = null, move: Variant = null) -> Variant:
	if ((not (JS.truthy(JS.call_method(JS.getp(battle.effectState, "target"), "isSkyDropped", [])))) and (battle.validTarget(JS.getp(battle.effectState, "target"), source, JS.getp(move, "target")))):
		if JS.getp(move, "smartTarget"):
			JS.setp(move, "smartTarget", false)
		battle.debug("Follow Me redirected target of move")
		return JS.getp(battle.effectState, "target")
	return null
