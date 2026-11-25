extends BattleAbility

func on_modify_def(battle: Variant, def: Variant = null) -> Variant:
	return battle.chainModify(2)
