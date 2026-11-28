extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-activate", source, "ability: Persistent", "[move] Gravity")
		return 7
	return 5

func condition__on_field_start(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-fieldstart", "move: Gravity", "[persistent]")
	else:
		battle.add("-fieldstart", "move: Gravity")
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		var applies: Variant = false
		if ((pokemon.removeVolatile("bounce")) or (pokemon.removeVolatile("fly"))):
			applies = true
			battle.queue.cancelMove(pokemon)
			pokemon.removeVolatile("twoturnmove")
		if JS.truthy(JS.getp(pokemon.volatiles, "skydrop")):
			applies = true
			battle.queue.cancelMove(pokemon)
			if JS.truthy(JS.getp(JS.getp(pokemon.volatiles, "skydrop"), "source")):
				battle.add("-end", JS.getp(JS.getp(pokemon.volatiles, "twoturnmove"), "source"), "Sky Drop", "[interrupt]")
			pokemon.removeVolatile("skydrop")
			pokemon.removeVolatile("twoturnmove")
		if JS.truthy(JS.getp(pokemon.volatiles, "magnetrise")):
			applies = true
			JS.del(pokemon.volatiles, "magnetrise")
		if JS.truthy(JS.getp(pokemon.volatiles, "telekinesis")):
			applies = true
			JS.del(pokemon.volatiles, "telekinesis")
		if applies:
			battle.add("-activate", pokemon, "move: Gravity")
	return null

func condition__on_modify_accuracy(battle: Variant, accuracy: Variant = null) -> Variant:
	if (not (JS.type_of(accuracy) == "number")):
		return null
	return battle.chainModify([6840, 4096])

func condition__on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(JS.getp(JS.getp(battle.dex.moves.get_(JS.getp(moveSlot, "id")), "flags"), "gravity")):
			pokemon.disableMove(JS.getp(moveSlot, "id"))
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(JS.getp(move, "flags"), "gravity"))) and (not (JS.getp(move, "isZ")))):
		battle.add("cant", pokemon, "move: Gravity", move)
		return false
	return null

func condition__on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(JS.getp(move, "flags"), "gravity"))) and (not (JS.getp(move, "isZ")))):
		battle.add("cant", pokemon, "move: Gravity", move)
		return false
	return null

func condition__on_field_end(battle: Variant) -> Variant:
	battle.add("-fieldend", "move: Gravity")
	return null
