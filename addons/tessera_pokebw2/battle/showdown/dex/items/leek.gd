extends BattleItem

func on_modify_crit_ratio(battle: Variant, critRatio: Variant = null, user: Variant = null) -> Variant:
	if JS.includes(["farfetchd", "sirfetchd"], JS.call_fn(battle.toID, battle, [JS.getp(user.baseSpecies, "baseSpecies")])):
		return (critRatio + 2)
	return null
