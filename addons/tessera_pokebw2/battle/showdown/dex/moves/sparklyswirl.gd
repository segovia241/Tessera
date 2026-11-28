extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, pokemon: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	battle.add("-activate", source, "move: Aromatherapy")
	var _it1: Variant = source.side.pokemon
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		if (((not JS.seq(ally, source))) and (((JS.truthy(JS.getp(ally.volatiles, "substitute"))) and (not (JS.getp(move, "infiltrates")))))):
			continue
		ally.cureStatus()
	return null
