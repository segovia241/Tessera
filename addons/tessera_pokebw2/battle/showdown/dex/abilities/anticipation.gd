extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var _it1: Variant = pokemon.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = target.moveSlots
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var moveSlot: Variant = _it3[_i4]
			_i4 += 1
			var move: Variant = battle.dex.moves.get_(JS.getp(moveSlot, "move"))
			if (JS.getp(move, "category") == "Status"):
				continue
			var moveType: Variant = (target.hpType if JS.seq(JS.getp(move, "id"), "hiddenpower") else JS.getp(move, "type"))
			if ((((battle.dex.getImmunity(moveType, pokemon)) and ((battle.dex.getEffectiveness(moveType, pokemon) > 0)))) or (JS.getp(move, "ohko"))):
				battle.add("-ability", pokemon, "Anticipation")
				return null
	return null
