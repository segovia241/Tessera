extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	var moves: Variant = []
	var _it1: Variant = target.side.pokemon
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(pokemon, target):
			continue
		var _it3: Variant = pokemon.moveSlots
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var moveSlot: Variant = _it3[_i4]
			_i4 += 1
			var moveid: Variant = JS.getp(moveSlot, "id")
			var move: Variant = battle.dex.moves.get_(moveid)
			if ((((JS.truthy(JS.getp(JS.getp(move, "flags"), "noassist"))) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax"))):
				continue
			moves.append(moveid)
	var randomMove: Variant = ""
	if JS.truthy(moves.size()):
		randomMove = battle.sample(moves)
	if not (randomMove):
		return false
	battle.actions.useMove(randomMove, target)
	return null
