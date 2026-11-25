extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(target.volatiles, "miracleeye")):
		return false
	return null
