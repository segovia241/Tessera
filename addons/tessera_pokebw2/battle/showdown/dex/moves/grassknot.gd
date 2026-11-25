extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	var targetWeight: Variant = target.getWeight()
	var bp: Variant = null
	if (targetWeight >= 2000):
		bp = 120
	elif (targetWeight >= 1000):
		bp = 100
	elif (targetWeight >= 500):
		bp = 80
	elif (targetWeight >= 250):
		bp = 60
	elif (targetWeight >= 100):
		bp = 40
	else:
		bp = 20
	battle.debug(("BP: " + JS.string(bp)))
	return bp

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.volatiles, "dynamax")):
		battle.add("-fail", source, "move: Grass Knot", "[from] Dynamax")
		battle.attrLastMove("[still]")
		return JS.NULL
	return null
