extends BattleItem

func on_modify_crit_ratio(battle: Variant, critRatio: Variant = null) -> Variant:
	return (critRatio + 1)
