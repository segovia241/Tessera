extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-start", target, "move: Imprison")
	return null

func condition__on_foe_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = JS.iter(JS.getp(JS.getp(battle.effectState, "source"), "moveSlots"))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(JS.getp(moveSlot, "id"), "struggle"):
			continue
		pokemon.disableMove(JS.getp(moveSlot, "id"), true)
	pokemon.maybeDisabled = true
	return null

func condition__on_foe_before_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((((not JS.seq(JS.getp(move, "id"), "struggle"))) and (JS.truthy(JS.call_method(JS.getp(battle.effectState, "source"), "hasMove", [JS.getp(move, "id")]))))) and (not (JS.getp(move, "isZOrMaxPowered")))):
		battle.add("cant", attacker, "move: Imprison", move)
		return false
	return null
