extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	var _it1: Variant = source.side.foeSidesWithConditions()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		side.addSideCondition("gmaxsteelsurge")
	return null

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "move: G-Max Steelsurge")
	return null

func condition__on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.hasItem("heavydutyboots"):
		return null
	var steelHazard: Variant = battle.dex.getActiveMove("Stealth Rock")
	JS.setp(steelHazard, "type", "Steel")
	var typeMod: Variant = JS.call_fn(battle.clampIntRange, battle, [pokemon.runEffectiveness(steelHazard), -6, 6])
	battle.damage(JS.div((pokemon.maxhp * (JS.num(pow(2, typeMod)))), 8))
	return null
