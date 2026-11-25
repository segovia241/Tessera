extends BattleMove

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null) -> Variant:
	if ((battle.field.isTerrain("psychicterrain")) and (source.isGrounded())):
		battle.debug("terrain buff")
		return battle.chainModify(1.5)
	return null

func on_modify_move(battle: Variant, move: Variant = null, source: Variant = null, target: Variant = null) -> Variant:
	if ((battle.field.isTerrain("psychicterrain")) and (source.isGrounded())):
		JS.setp(move, "target", "allAdjacentFoes")
	return null
