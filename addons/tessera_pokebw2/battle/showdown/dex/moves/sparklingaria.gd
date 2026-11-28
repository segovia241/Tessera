extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((source.fainted) or (not (JS.truthy(JS.getp(move, "hitTargets")))))) or (JS.getp(move, "hasSheerForce"))):
		var _it1: Variant = battle.getAllActive()
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var pokemon: Variant = _it1[_i2]
			_i2 += 1
			JS.del(pokemon.volatiles, "sparklingaria")
		return null
	var numberTargets: Variant = JS.getp(move, "hitTargets").size()
	var _it3: Variant = JS.getp(move, "hitTargets")
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var pokemon_2: Variant = _it3[_i4]
		_i4 += 1
		if (((((((not JS.seq(pokemon_2, source))) and (pokemon_2.isActive))) and (((pokemon_2.removeVolatile("sparklingaria")) or ((numberTargets > 1)))))) and (JS.seq(pokemon_2.status, "brn"))):
			pokemon_2.cureStatus()
	return null
