extends BattleItem

func on_modify_crit_ratio(battle: Variant, critRatio: Variant = null, user: Variant = null) -> Variant:
	if (JS.getp(user.baseSpecies, "name") == "Chansey"):
		return (critRatio + 2)
	return null
