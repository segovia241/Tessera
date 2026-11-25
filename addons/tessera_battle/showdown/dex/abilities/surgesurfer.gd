extends BattleAbility

func on_modify_spe(battle: Variant, spe: Variant = null) -> Variant:
	if battle.field.isTerrain("electricterrain"):
		return battle.chainModify(2)
	return null
