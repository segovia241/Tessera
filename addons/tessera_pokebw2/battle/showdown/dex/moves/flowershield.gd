extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit_field(battle: Variant, t: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var targets: Variant = []
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if ((pokemon.hasType("Grass")) and (((not (JS.truthy(JS.getp(pokemon.volatiles, "maxguard")))) or (JS.truthy(battle.runEvent("TryHit", pokemon, source, move)))))):
			targets.append(pokemon)
	var success: Variant = false
	var _it3: Variant = targets
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var target: Variant = _it3[_i4]
		_i4 += 1
		var _t5: Variant = battle.boost({"def": 1}, target, source, move)
		success = (_t5 if JS.truthy(_t5) else success)
	return success
