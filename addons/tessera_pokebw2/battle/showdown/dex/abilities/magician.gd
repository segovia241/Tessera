extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary_self(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((((((((((not (JS.truthy(move))) or (JS.seq(source.switchFlag, true)))) or (not (JS.truthy(JS.getp(move, "hitTargets")))))) or (JS.truthy(source.item)))) or (JS.truthy(JS.getp(source.volatiles, "gem"))))) or (JS.seq(JS.getp(move, "id"), "fling")))) or ((JS.getp(move, "category") == "Status"))):
		return null
	var hitTargets: Variant = JS.getp(move, "hitTargets")
	battle.speedSort(hitTargets)
	var _it1: Variant = hitTargets
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if (not JS.seq(pokemon, source)):
			var yourItem: Variant = pokemon.takeItem(source)
			if not (yourItem):
				continue
			if not (source.setItem(yourItem)):
				pokemon.item = JS.getp(yourItem, "id")
				continue
			battle.add("-item", source, yourItem, "[from] ability: Magician", ("[of] " + JS.string(pokemon)))
			return null
	return null
