extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var success: Variant = false
	if not (JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "failroleplay"))):
		var _it1: Variant = source.alliesAndSelf()
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var pokemon: Variant = _it1[_i2]
			_i2 += 1
			if ((JS.seq(pokemon.ability, target.ability)) or (JS.truthy(JS.getp(JS.getp(pokemon.getAbility(), "flags"), "cantsuppress")))):
				continue
			var oldAbility: Variant = pokemon.setAbility(target.ability, JS.NULL, move)
			if JS.truthy(oldAbility):
				success = true
			elif ((not (success)) and (JS.is_null(oldAbility))):
				success = JS.NULL
	if not (success):
		if JS.seq(success, false):
			battle.add("-fail", source)
		battle.attrLastMove("[still]")
		return battle.NOT_FAIL
	return null
