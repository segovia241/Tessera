extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null, target: Variant = null) -> Variant:
	var action: Variant = battle.queue.willMove(target)
	var move: Variant = (JS.getp(action, "move") if JS.seq((null if JS.nullish(action) else JS.getp(action, "choice")), "move") else JS.NULL)
	if ((((not (JS.truthy(move))) or ((JS.to_num(JS.getp(move, "priority")) <= 0.1)))) or ((JS.getp(move, "category") == "Status"))):
		return false
	return null
