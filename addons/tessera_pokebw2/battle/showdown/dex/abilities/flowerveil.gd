extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_ally_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((source) and (JS.seq(target, source)))) or (not (target.hasType("Grass")))):
		return null
	var showMsg: Variant = false
	var i: Variant = null
	for _k1: Variant in JS.keys(boost):
		i = _k1
		if (JS.to_num(JS.getp(boost, i)) < 0):
			JS.del(boost, i)
			showMsg = true
	if ((showMsg) and (not (JS.truthy(JS.getp((effect), "secondaries"))))):
		var effectHolder: Variant = JS.getp(battle.effectState, "target")
		battle.add("-block", target, "ability: Flower Veil", ("[of] " + JS.string(effectHolder)))
	return null

func on_ally_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((((((target.hasType("Grass")) and (source))) and ((not JS.seq(target, source))))) and (JS.truthy(effect)))) and ((not JS.seq(JS.getp(effect, "id"), "yawn")))):
		battle.debug("interrupting setStatus with Flower Veil")
		if (((JS.getp(effect, "name") == "Synchronize")) or ((((JS.getp(effect, "effectType") == "Move")) and (not (JS.truthy(JS.getp(effect, "secondaries"))))))):
			var effectHolder: Variant = JS.getp(battle.effectState, "target")
			battle.add("-block", target, "ability: Flower Veil", ("[of] " + JS.string(effectHolder)))
		return JS.NULL
	return null

func on_ally_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null) -> Variant:
	if ((target.hasType("Grass")) and (JS.seq(JS.getp(status, "id"), "yawn"))):
		battle.debug("Flower Veil blocking yawn")
		var effectHolder: Variant = JS.getp(battle.effectState, "target")
		battle.add("-block", target, "ability: Flower Veil", ("[of] " + JS.string(effectHolder)))
		return JS.NULL
	return null
