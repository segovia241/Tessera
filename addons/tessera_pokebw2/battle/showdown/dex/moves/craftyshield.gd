extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant) -> Variant:
	return (not not (JS.truthy(battle.queue.willAct())))

func condition__on_side_start(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.add("-singleturn", source, "Crafty Shield")
	return null

func condition__on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.includes(["self", "all"], JS.getp(move, "target"))) or ((not (JS.getp(move, "category") == "Status")))):
		return null
	battle.add("-activate", target, "move: Crafty Shield")
	return battle.NOT_FAIL
