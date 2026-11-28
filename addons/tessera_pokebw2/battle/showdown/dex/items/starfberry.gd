extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 4))) or ((((((JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2))) and (pokemon.hasAbility("gluttony")))) and (JS.truthy(JS.getp(pokemon.abilityState, "gluttony")))))):
		pokemon.eatItem()
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	var stats: Variant = []
	var stat: Variant = null
	for _k1: Variant in JS.keys(pokemon.boosts):
		stat = _k1
		if (((((not (stat == "accuracy"))) and ((not (stat == "evasion"))))) and ((JS.to_num(JS.getp(pokemon.boosts, stat)) < 6))):
			stats.append(stat)
	if JS.truthy(stats.size()):
		var randomStat: Variant = battle.sample(stats)
		var boost: Variant = {}
		JS.setp(boost, randomStat, 2)
		battle.boost(boost)
	return null
