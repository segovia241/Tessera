extends BattleMove

func secondary__on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var status: Variant = battle.sample(["brn", "par", "frz"])
	target.trySetStatus(status, source)
	return null
