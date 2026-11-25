extends BattleAbility

func on_modify_atk(battle: Variant, atk: Variant = null) -> Variant:
	return battle.chainModify(2)
