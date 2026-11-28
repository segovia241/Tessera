extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	return ((JS.seq(source.status, "slp")) or (source.hasAbility("comatose")))

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var moves: Variant = []
	var _it1: Variant = pokemon.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		var moveid: Variant = JS.getp(moveSlot, "id")
		if not (JS.truthy(moveid)):
			continue
		var move: Variant = battle.dex.moves.get_(moveid)
		if ((((((JS.truthy(JS.getp(JS.getp(move, "flags"), "nosleeptalk"))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "charge"))))) or (((JS.getp(move, "isZ")) and ((not JS.seq(JS.getp(move, "basePower"), 1))))))) or (JS.getp(move, "isMax"))):
			continue
		moves.append(moveid)
	var randomMove: Variant = ""
	if JS.truthy(moves.size()):
		randomMove = battle.sample(moves)
	if not (randomMove):
		return false
	battle.actions.useMove(randomMove, pokemon)
	return null
