extends BattleItem

func on_modify_spe(battle: Variant, spe: Variant = null) -> Variant:
	return battle.chainModify(0.5)
