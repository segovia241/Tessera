extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.truthy(target.activeTurns)) and (not (JS.truthy(battle.queue.willMove(target))))):
		JS.setp(battle.effectState, "duration", JS.to_num(JS.getp(battle.effectState, "duration")) + 1)
	battle.add("-start", target, "move: Taunt")
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "move: Taunt")
	return null

func condition__on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		var move: Variant = battle.dex.moves.get_(JS.getp(moveSlot, "id"))
		if (((JS.getp(move, "category") == "Status")) and ((not JS.seq(JS.getp(move, "id"), "mefirst")))):
			pokemon.disableMove(JS.getp(moveSlot, "id"))
	return null

func condition__on_before_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if ((((not (((JS.getp(move, "isZ")) and (JS.getp(move, "isZOrMaxPowered"))))) and ((JS.getp(move, "category") == "Status")))) and ((not JS.seq(JS.getp(move, "id"), "mefirst")))):
		battle.add("cant", attacker, "move: Taunt", move)
		return false
	return null
