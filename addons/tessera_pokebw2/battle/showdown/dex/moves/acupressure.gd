extends BattleMove

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	var stats: Variant = []
	var stat: Variant = null
	for _k1: Variant in JS.keys(target.boosts):
		stat = _k1
		if (JS.to_num(JS.getp(target.boosts, stat)) < 6):
			stats.append(stat)
	if JS.truthy(stats.size()):
		var randomStat: Variant = battle.sample(stats)
		var boost: Variant = {}
		JS.setp(boost, randomStat, 2)
		battle.boost(boost)
	else:
		return false
	return null
