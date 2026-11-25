extends BattleMove

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var success: Variant = battle.boost({"atk": -1, "spa": -1}, target, source)
	if ((not (JS.truthy(success))) and (not (target.hasAbility("mirrorarmor")))):
		JS.del(move, "selfSwitch")
	return null
