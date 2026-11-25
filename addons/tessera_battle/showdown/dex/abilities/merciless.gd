extends BattleAbility

func on_modify_crit_ratio(battle: Variant, critRatio: Variant = null, source: Variant = null, target: Variant = null) -> Variant:
	if ((target) and (JS.includes(["psn", "tox"], target.status))):
		return 5
	return null
