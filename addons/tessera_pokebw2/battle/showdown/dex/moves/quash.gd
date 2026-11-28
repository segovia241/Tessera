extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(battle.activePerHalf, 1):
		return false
	var action: Variant = battle.queue.willMove(target)
	if not (JS.truthy(action)):
		return false
	JS.setp(action, "order", 201)
	battle.add("-activate", target, "move: Quash")
	return null
