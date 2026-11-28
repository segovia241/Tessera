extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((not (target.newlySwitched)) and (not (JS.truthy(battle.queue.willMove(target))))):
		return false
	return null

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	JS.setp(battle.effectState, "multiplier", 1.5)
	battle.add("-singleturn", target, "Helping Hand", ("[of] " + JS.string(source)))
	return null

func condition__on_restart(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	JS.setp(battle.effectState, "multiplier", JS.to_num(JS.getp(battle.effectState, "multiplier")) * 1.5)
	battle.add("-singleturn", target, "Helping Hand", ("[of] " + JS.string(source)))
	return null

func condition__on_base_power(battle: Variant, basePower: Variant = null) -> Variant:
	battle.debug(("Boosting from Helping Hand: " + JS.string(JS.getp(battle.effectState, "multiplier"))))
	return battle.chainModify(JS.getp(battle.effectState, "multiplier"))
