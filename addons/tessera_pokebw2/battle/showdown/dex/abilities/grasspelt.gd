extends BattleAbility

func on_modify_def(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.field.isTerrain("grassyterrain"):
		return battle.chainModify(1.5)
	return null
