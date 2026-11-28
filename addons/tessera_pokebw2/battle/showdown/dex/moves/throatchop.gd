extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-start", target, "Throat Chop", "[silent]")
	return null

func condition__on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(JS.getp(JS.getp(battle.dex.moves.get_(JS.getp(moveSlot, "id")), "flags"), "sound")):
			pokemon.disableMove(JS.getp(moveSlot, "id"))
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((not (JS.getp(move, "isZOrMaxPowered"))) and (JS.truthy(JS.getp(JS.getp(move, "flags"), "sound")))):
		battle.add("cant", pokemon, "move: Throat Chop")
		return false
	return null

func condition__on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((not (JS.getp(move, "isZOrMaxPowered"))) and (JS.truthy(JS.getp(JS.getp(move, "flags"), "sound")))):
		battle.add("cant", pokemon, "move: Throat Chop")
		return false
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "Throat Chop", "[silent]")
	return null

func secondary__on_hit(battle: Variant, target: Variant = null) -> Variant:
	target.addVolatile("throatchop")
	return null
