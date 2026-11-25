extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null) -> Variant:
	if ((battle.field.isTerrain("mistyterrain")) and (source.isGrounded())):
		battle.debug("misty terrain boost")
		return battle.chainModify(1.5)
	return null
