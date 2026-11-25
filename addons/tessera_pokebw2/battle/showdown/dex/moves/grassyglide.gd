extends BattleMove

func on_modify_priority(battle: Variant, priority: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((battle.field.isTerrain("grassyterrain")) and (source.isGrounded())):
		return (priority + 1)
	return null
