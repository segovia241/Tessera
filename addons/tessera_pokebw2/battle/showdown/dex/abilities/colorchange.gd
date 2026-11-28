extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (JS.truthy(target.hp)):
		return null
	var type: Variant = JS.getp(move, "type")
	if ((((((((target.isActive) and ((JS.getp(move, "effectType") == "Move")))) and ((not (JS.getp(move, "category") == "Status"))))) and ((not (type == "???"))))) and (not (target.hasType(type)))):
		if not (target.setType(type)):
			return false
		battle.add("-start", target, "typechange", type, "[from] ability: Color Change")
		if ((JS.seq(target.side.active.size(), 2)) and (JS.seq(target.position, 1))):
			var action: Variant = battle.queue.willMove(target)
			if JS.seq((null if JS.nullish(action) else JS.getp(JS.getp(action, "move"), "id")), "curse"):
				JS.setp(action, "targetLoc", -1)
	return null
