extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.adjacentAllies()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ally: Variant = _it1[_i2]
		_i2 += 1
		ally.clearBoosts()
		battle.add("-clearboost", ally, "[from] ability: Curious Medicine", ("[of] " + JS.string(pokemon)))
	return null
