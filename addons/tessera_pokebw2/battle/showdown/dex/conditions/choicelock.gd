extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(battle.activeMove)):
		JS.throw_error(JS.error("Battle.activeMove is null", "Error"))
		return null
	if ((((not (JS.truthy(JS.getp(battle.activeMove, "id")))) or (JS.getp(battle.activeMove, "hasBounced")))) or ((JS.getp(battle.activeMove, "sourceEffect") == "snatch"))):
		return false
	JS.setp(battle.effectState, "move", JS.getp(battle.activeMove, "id"))
	return null

func on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if not (JS.getp(pokemon.getItem(), "isChoice")):
		pokemon.removeVolatile("choicelock")
		return null
	if ((((((not (pokemon.ignoringItem())) and (not (JS.truthy(JS.getp(pokemon.volatiles, "dynamax")))))) and ((not JS.seq(JS.getp(move, "id"), JS.getp(battle.effectState, "move")))))) and ((not JS.seq(JS.getp(move, "id"), "struggle")))):
		battle.addMove("move", pokemon, JS.getp(move, "name"))
		battle.attrLastMove("[still]")
		battle.debug("Disabled by Choice item lock")
		battle.add("-fail", pokemon)
		return false
	return null

func on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (JS.getp(pokemon.getItem(), "isChoice"))) or (not (pokemon.hasMove(JS.getp(battle.effectState, "move"))))):
		pokemon.removeVolatile("choicelock")
		return null
	if ((pokemon.ignoringItem()) or (JS.truthy(JS.getp(pokemon.volatiles, "dynamax")))):
		return null
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if (not JS.seq(JS.getp(moveSlot, "id"), JS.getp(battle.effectState, "move"))):
			pokemon.disableMove(JS.getp(moveSlot, "id"), false, JS.getp(battle.effectState, "sourceEffect"))
	return null
