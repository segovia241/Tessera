extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return (JS.to_num(battle.activePerHalf) > 1)

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singleturn", pokemon, "move: Rage Powder")
	return null

func condition__on_foe_redirect_target(battle: Variant, target: Variant = null, source: Variant = null, source2: Variant = null, move: Variant = null) -> Variant:
	var ragePowderUser: Variant = JS.getp(battle.effectState, "target")
	if JS.truthy(JS.call_method(ragePowderUser, "isSkyDropped", [])):
		return null
	if ((source.runStatusImmunity("powder")) and (battle.validTarget(ragePowderUser, source, JS.getp(move, "target")))):
		if JS.getp(move, "smartTarget"):
			JS.setp(move, "smartTarget", false)
		battle.debug("Rage Powder redirected target of move")
		return ragePowderUser
	return null
