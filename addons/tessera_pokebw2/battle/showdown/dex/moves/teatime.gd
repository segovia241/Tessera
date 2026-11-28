extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit_field(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var targets: Variant = []
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(battle.runEvent("Invulnerability", pokemon, source, move), false):
			battle.add("-miss", source, pokemon)
		elif ((JS.truthy(battle.runEvent("TryHit", pokemon, source, move))) and (JS.getp(pokemon.getItem(), "isBerry"))):
			targets.append(pokemon)
	battle.add("-fieldactivate", "move: Teatime")
	if not (JS.truthy(targets.size())):
		battle.add("-fail", source, "move: Teatime")
		battle.attrLastMove("[still]")
		return battle.NOT_FAIL
	var _it3: Variant = targets
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var pokemon_2: Variant = _it3[_i4]
		_i4 += 1
		pokemon_2.eatItem(true)
	return null
