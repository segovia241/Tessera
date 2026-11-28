extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singlemove", pokemon, "Grudge")
	return null

func condition__on_faint(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((not (JS.truthy((null if JS.nullish(source) else source.hp)))) or (not (JS.truthy(effect)))):
		return null
	if (((((JS.getp(effect, "effectType") == "Move")) and (not (JS.truthy(JS.getp(JS.getp(effect, "flags"), "futuremove")))))) and (JS.truthy(source.lastMove))):
		var move: Variant = source.lastMove
		if ((JS.getp(move, "isMax")) and (JS.truthy(JS.getp(move, "baseMove")))):
			move = battle.dex.moves.get_(JS.getp(move, "baseMove"))
		var _it1: Variant = source.moveSlots
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var moveSlot: Variant = _it1[_i2]
			_i2 += 1
			if JS.seq(JS.getp(moveSlot, "id"), JS.getp(move, "id")):
				JS.setp(moveSlot, "pp", 0)
				battle.add("-activate", source, "move: Grudge", JS.getp(move, "name"))
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.debug("removing Grudge before attack")
	pokemon.removeVolatile("grudge")
	return null
