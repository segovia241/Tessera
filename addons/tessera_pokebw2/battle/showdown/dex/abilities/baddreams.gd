extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(pokemon.hp)):
		return null
	var _it1: Variant = pokemon.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		if ((JS.seq(target.status, "slp")) or (target.hasAbility("comatose"))):
			battle.damage(JS.div(target.baseMaxhp, 8), target, pokemon)
	return null
