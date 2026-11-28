extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.truthy(target.status)) or (not (target.runStatusImmunity("slp")))):
		return false
	return null

func condition__on_start(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-start", target, "move: Yawn", ("[of] " + JS.string(source)))
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "move: Yawn", "[silent]")
	target.trySetStatus("slp", JS.getp(battle.effectState, "source"))
	return null
