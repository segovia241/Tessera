extends BattleAbility

func on_modify_weight(battle: Variant, weighthg: Variant = null) -> Variant:
	return (weighthg * 2)
