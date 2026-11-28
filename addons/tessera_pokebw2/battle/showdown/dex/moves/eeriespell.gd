extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func secondary__on_hit(battle: Variant, target: Variant = null) -> Variant:
	if not (JS.truthy(target.hp)):
		return null
	var move: Variant = target.lastMove
	if ((not (JS.truthy(move))) or (JS.getp(move, "isZ"))):
		return null
	if ((JS.getp(move, "isMax")) and (JS.truthy(JS.getp(move, "baseMove")))):
		move = battle.dex.moves.get_(JS.getp(move, "baseMove"))
	var ppDeducted: Variant = target.deductPP(JS.getp(move, "id"), 3)
	if not (JS.truthy(ppDeducted)):
		return null
	battle.add("-activate", target, "move: Eerie Spell", JS.getp(move, "name"), ppDeducted)
	return null
