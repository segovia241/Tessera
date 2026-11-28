extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func fling__effect(battle: Variant, pokemon: Variant = null) -> Variant:
	var conditions: Variant = ["attract", "taunt", "encore", "torment", "disable", "healblock"]
	var _it1: Variant = conditions
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var firstCondition: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(JS.getp(pokemon.volatiles, firstCondition)):
			var _it3: Variant = conditions
			var _i4: Variant = 0
			while _i4 < _it3.size():
				var secondCondition: Variant = _it3[_i4]
				_i4 += 1
				pokemon.removeVolatile(secondCondition)
				if (((firstCondition == "attract")) and ((secondCondition == "attract"))):
					battle.add("-end", pokemon, "move: Attract", "[from] item: Mental Herb")
			return null
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	var conditions: Variant = ["attract", "taunt", "encore", "torment", "disable", "healblock"]
	var _it1: Variant = conditions
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var firstCondition: Variant = _it1[_i2]
		_i2 += 1
		if JS.truthy(JS.getp(pokemon.volatiles, firstCondition)):
			if not (pokemon.useItem()):
				return null
			var _it3: Variant = conditions
			var _i4: Variant = 0
			while _i4 < _it3.size():
				var secondCondition: Variant = _it3[_i4]
				_i4 += 1
				pokemon.removeVolatile(secondCondition)
				if (((firstCondition == "attract")) and ((secondCondition == "attract"))):
					battle.add("-end", pokemon, "move: Attract", "[from] item: Mental Herb")
			return null
	return null
