extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		var result: Variant = battle.random(2)
		if JS.seq(result, 0):
			pokemon.trySetStatus("par", source)
		else:
			pokemon.trySetStatus("psn", source)
	return null
