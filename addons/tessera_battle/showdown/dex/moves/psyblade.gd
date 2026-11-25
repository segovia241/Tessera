extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null) -> Variant:
	if battle.field.isTerrain("electricterrain"):
		battle.debug("psyblade electric terrain boost")
		return battle.chainModify(1.5)
	return null
