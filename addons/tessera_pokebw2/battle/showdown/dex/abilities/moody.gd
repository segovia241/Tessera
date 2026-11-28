extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	var stats: Variant = []
	var boost: Variant = {}
	var statPlus: Variant = null
	for _k1: Variant in JS.keys(pokemon.boosts):
		statPlus = _k1
		if (((statPlus == "accuracy")) or ((statPlus == "evasion"))):
			continue
		if (JS.to_num(JS.getp(pokemon.boosts, statPlus)) < 6):
			stats.append(statPlus)
	var randomStat: Variant = (battle.sample(stats) if JS.truthy(stats.size()) else null)
	if randomStat:
		JS.setp(boost, randomStat, 2)
	stats = []
	var statMinus: Variant = null
	for _k2: Variant in JS.keys(pokemon.boosts):
		statMinus = _k2
		if (((statMinus == "accuracy")) or ((statMinus == "evasion"))):
			continue
		if (((JS.to_num(JS.getp(pokemon.boosts, statMinus)) > -6)) and ((not JS.seq(statMinus, randomStat)))):
			stats.append(statMinus)
	randomStat = (battle.sample(stats) if JS.truthy(stats.size()) else null)
	if randomStat:
		JS.setp(boost, randomStat, -1)
	battle.boost(boost, pokemon, pokemon)
	return null
