extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_sp_a(battle: Variant, spa: Variant = null, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.allies()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var allyActive: Variant = _it1[_i2]
		_i2 += 1
		if allyActive.hasAbility(["minus", "plus"]):
			return battle.chainModify(1.5)
	return null
