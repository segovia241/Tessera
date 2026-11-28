extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var move: Variant = battle.lastMove
	if not (JS.truthy(move)):
		return null
	if ((JS.getp(move, "isMax")) and (JS.truthy(JS.getp(move, "baseMove")))):
		move = battle.dex.moves.get_(JS.getp(move, "baseMove"))
	if ((((JS.truthy(JS.getp(JS.getp(move, "flags"), "failcopycat"))) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax"))):
		return false
	battle.actions.useMove(JS.getp(move, "id"), pokemon)
	return null
