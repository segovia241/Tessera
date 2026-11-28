extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(battle.activePerHalf, 1):
		return false
	var action: Variant = battle.queue.willMove(target)
	if JS.truthy(action):
		battle.queue.prioritizeAction(action)
		battle.add("-activate", target, "move: After You")
	else:
		return false
	return null
