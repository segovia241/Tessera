extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if target.hasType("Ghost"):
		return false
	if not (target.addType("Ghost")):
		return false
	battle.add("-start", target, "typeadd", "Ghost", "[from] move: Trick-or-Treat")
	if ((JS.seq(target.side.active.size(), 2)) and (JS.seq(target.position, 1))):
		var action: Variant = battle.queue.willMove(target)
		if JS.seq((null if JS.nullish(action) else JS.getp(JS.getp(action, "move"), "id")), "curse"):
			JS.setp(action, "targetLoc", -1)
	return null
