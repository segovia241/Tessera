extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var ally: Variant = JS.getp(pokemon.allies(), 0)
	if not (ally):
		return null
	var i: Variant = null
	for _k1: Variant in JS.keys(ally.boosts):
		i = _k1
		JS.setp(pokemon.boosts, i, JS.getp(ally.boosts, i))
	var volatilesToCopy: Variant = ["dragoncheer", "focusenergy", "gmaxchistrike", "laserfocus"]
	var _it2: Variant = volatilesToCopy
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var volatile: Variant = _it2[_i3]
		_i3 += 1
		pokemon.removeVolatile(volatile)
	var _it4: Variant = volatilesToCopy
	var _i5: Variant = 0
	while _i5 < _it4.size():
		var volatile_2: Variant = _it4[_i5]
		_i5 += 1
		if JS.truthy(JS.getp(ally.volatiles, volatile_2)):
			pokemon.addVolatile(volatile_2)
			if (volatile_2 == "gmaxchistrike"):
				JS.setp(JS.getp(pokemon.volatiles, volatile_2), "layers", JS.getp(JS.getp(ally.volatiles, volatile_2), "layers"))
			if (volatile_2 == "dragoncheer"):
				JS.setp(JS.getp(pokemon.volatiles, volatile_2), "hasDragonType", JS.getp(JS.getp(ally.volatiles, volatile_2), "hasDragonType"))
	battle.add("-copyboost", pokemon, ally, "[from] ability: Costar")
	return null
