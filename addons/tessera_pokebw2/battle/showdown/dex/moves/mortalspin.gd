extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_hit(battle: Variant, target: Variant = null, pokemon: Variant = null, move: Variant = null) -> Variant:
	if not (JS.getp(move, "hasSheerForce")):
		if pokemon.removeVolatile("leechseed"):
			battle.add("-end", pokemon, "Leech Seed", "[from] move: Mortal Spin", ("[of] " + JS.string(pokemon)))
		var sideConditions: Variant = ["spikes", "toxicspikes", "stealthrock", "stickyweb", "gmaxsteelsurge"]
		var _it1: Variant = sideConditions
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var condition: Variant = _it1[_i2]
			_i2 += 1
			if pokemon.side.removeSideCondition(condition):
				battle.add("-sideend", pokemon.side, JS.getp(battle.dex.conditions.get_(condition), "name"), "[from] move: Mortal Spin", ("[of] " + JS.string(pokemon)))
		if JS.truthy(JS.getp(pokemon.volatiles, "partiallytrapped")):
			pokemon.removeVolatile("partiallytrapped")
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null, pokemon: Variant = null, move: Variant = null) -> Variant:
	if not (JS.getp(move, "hasSheerForce")):
		if ((JS.truthy(pokemon.hp)) and (pokemon.removeVolatile("leechseed"))):
			battle.add("-end", pokemon, "Leech Seed", "[from] move: Mortal Spin", ("[of] " + JS.string(pokemon)))
		var sideConditions: Variant = ["spikes", "toxicspikes", "stealthrock", "stickyweb", "gmaxsteelsurge"]
		var _it1: Variant = sideConditions
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var condition: Variant = _it1[_i2]
			_i2 += 1
			if ((JS.truthy(pokemon.hp)) and (pokemon.side.removeSideCondition(condition))):
				battle.add("-sideend", pokemon.side, JS.getp(battle.dex.conditions.get_(condition), "name"), "[from] move: Mortal Spin", ("[of] " + JS.string(pokemon)))
		if ((JS.truthy(pokemon.hp)) and (JS.truthy(JS.getp(pokemon.volatiles, "partiallytrapped")))):
			pokemon.removeVolatile("partiallytrapped")
	return null
