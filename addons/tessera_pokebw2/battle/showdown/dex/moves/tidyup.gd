extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var success: Variant = false
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var active: Variant = _it1[_i2]
		_i2 += 1
		if active.removeVolatile("substitute"):
			success = true
	var removeAll: Variant = ["spikes", "toxicspikes", "stealthrock", "stickyweb", "gmaxsteelsurge"]
	var sides: Variant = ([] + [pokemon.side] + JS.iter(pokemon.side.foeSidesWithConditions()))
	var _it3: Variant = sides
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var side: Variant = _it3[_i4]
		_i4 += 1
		var _it5: Variant = removeAll
		var _i6: Variant = 0
		while _i6 < _it5.size():
			var sideCondition: Variant = _it5[_i6]
			_i6 += 1
			if side.removeSideCondition(sideCondition):
				battle.add("-sideend", side, JS.getp(battle.dex.conditions.get_(sideCondition), "name"))
				success = true
	if success:
		battle.add("-activate", pokemon, "move: Tidy Up")
	return ((not (not (JS.truthy(battle.boost({"atk": 1, "spe": 1}, pokemon, pokemon, JS.NULL, false, true))))) or (success))
