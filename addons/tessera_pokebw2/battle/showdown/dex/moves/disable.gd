extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if ((((((JS.is_null(target.lastMove)) or (JS.getp(target.lastMove, "isZOrMaxPowered")))) or (JS.getp(target.lastMove, "isMax")))) or (JS.seq(JS.getp(target.lastMove, "id"), "struggle"))):
		return false
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.truthy(battle.queue.willMove(pokemon))) or (((((JS.seq(pokemon, battle.activePokemon)) and (JS.truthy(battle.activeMove)))) and (not (JS.getp(battle.activeMove, "isExternal")))))):
		JS.setp(battle.effectState, "duration", JS.to_num(JS.getp(battle.effectState, "duration")) - 1)
	if not (JS.truthy(pokemon.lastMove)):
		battle.debug("Pokemon hasn't moved yet")
		return false
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(JS.getp(moveSlot, "id"), JS.getp(pokemon.lastMove, "id")):
			if not (JS.truthy(JS.getp(moveSlot, "pp"))):
				battle.debug("Move out of PP")
				return false
	if (JS.getp(effect, "effectType") == "Ability"):
		battle.add("-start", pokemon, "Disable", JS.getp(pokemon.lastMove, "name"), ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-start", pokemon, "Disable", JS.getp(pokemon.lastMove, "name"))
	JS.setp(battle.effectState, "move", JS.getp(pokemon.lastMove, "id"))
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Disable")
	return null

func condition__on_before_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if ((not (((JS.getp(move, "isZ")) and (JS.getp(move, "isZOrMaxPowered"))))) and (JS.seq(JS.getp(move, "id"), JS.getp(battle.effectState, "move")))):
		battle.add("cant", attacker, "Disable", move)
		return false
	return null

func condition__on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(JS.getp(moveSlot, "id"), JS.getp(battle.effectState, "move")):
			pokemon.disableMove(JS.getp(moveSlot, "id"))
	return null
