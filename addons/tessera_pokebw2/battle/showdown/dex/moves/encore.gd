extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	var move: Variant = target.lastMove
	if ((not (JS.truthy(move))) or (JS.truthy(JS.getp(target.volatiles, "dynamax")))):
		return false
	if ((JS.getp(move, "isMax")) and (JS.truthy(JS.getp(move, "baseMove")))):
		move = battle.dex.moves.get_(JS.getp(move, "baseMove"))
	var moveSlot: Variant = target.getMoveData(JS.getp(move, "id"))
	if ((((((((JS.getp(move, "isZ")) or (JS.getp(move, "isMax")))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "failencore"))))) or (not (JS.truthy(moveSlot))))) or ((JS.to_num(JS.getp(moveSlot, "pp")) <= 0))):
		return false
	JS.setp(battle.effectState, "move", JS.getp(move, "id"))
	battle.add("-start", target, "Encore")
	if not (JS.truthy(battle.queue.willMove(target))):
		JS.setp(battle.effectState, "duration", JS.to_num(JS.getp(battle.effectState, "duration")) + 1)
	return null

func condition__on_override_action(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(move, "id"), JS.getp(battle.effectState, "move"))):
		return JS.getp(battle.effectState, "move")
	return null

func condition__on_residual(battle: Variant, target: Variant = null) -> Variant:
	var moveSlot: Variant = target.getMoveData(JS.getp(battle.effectState, "move"))
	if ((not (JS.truthy(moveSlot))) or ((JS.to_num(JS.getp(moveSlot, "pp")) <= 0))):
		target.removeVolatile("encore")
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "Encore")
	return null

func condition__on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (JS.truthy(JS.getp(battle.effectState, "move")))) or (not (pokemon.hasMove(JS.getp(battle.effectState, "move"))))):
		return null
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if (not JS.seq(JS.getp(moveSlot, "id"), JS.getp(battle.effectState, "move"))):
			pokemon.disableMove(JS.getp(moveSlot, "id"))
	return null
