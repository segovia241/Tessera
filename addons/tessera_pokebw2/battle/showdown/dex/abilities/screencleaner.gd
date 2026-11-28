extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var activated: Variant = false
	var _it1: Variant = ["reflect", "lightscreen", "auroraveil"]
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var sideCondition: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = ([] + [pokemon.side] + JS.iter(pokemon.side.foeSidesWithConditions()))
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var side: Variant = _it3[_i4]
			_i4 += 1
			if JS.truthy(side.getSideCondition(sideCondition)):
				if not (activated):
					battle.add("-activate", pokemon, "ability: Screen Cleaner")
					activated = true
				side.removeSideCondition(sideCondition)
	return null
