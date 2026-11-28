extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(pokemon.hp)):
		return null
	var moveSlot: Variant = (pokemon.getMoveData(JS.getp(pokemon.lastMove, "id")) if JS.truthy(pokemon.lastMove) else pokemon.lastMove)
	if JS.seq((null if JS.nullish(moveSlot) else JS.getp(moveSlot, "pp")), 0):
		pokemon.addVolatile("leppaberry")
		JS.setp(JS.getp(pokemon.volatiles, "leppaberry"), "moveSlot", moveSlot)
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	var moveSlot: Variant = null
	if JS.truthy(JS.getp(pokemon.volatiles, "leppaberry")):
		moveSlot = JS.getp(JS.getp(pokemon.volatiles, "leppaberry"), "moveSlot")
		pokemon.removeVolatile("leppaberry")
	else:
		var pp: Variant = 99
		var _it1: Variant = pokemon.moveSlots
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var possibleMoveSlot: Variant = _it1[_i2]
			_i2 += 1
			if (JS.to_num(JS.getp(possibleMoveSlot, "pp")) < pp):
				moveSlot = possibleMoveSlot
				pp = JS.getp(moveSlot, "pp")
	JS.setp(moveSlot, "pp", JS.add(JS.getp(moveSlot, "pp"), 5))
	if (JS.to_num(JS.getp(moveSlot, "pp")) > JS.to_num(JS.getp(moveSlot, "maxpp"))):
		JS.setp(moveSlot, "pp", JS.getp(moveSlot, "maxpp"))
	battle.add("-activate", pokemon, "item: Mystery Berry", JS.getp(moveSlot, "move"))
	return null
