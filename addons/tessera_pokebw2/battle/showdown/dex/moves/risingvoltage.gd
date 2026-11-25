extends BattleMove

func base_power_callback(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((battle.field.isTerrain("electricterrain")) and (target.isGrounded())):
		if not (source.isAlly(target)):
			battle.hint((JS.getp(move, "name") + "'s BP doubled on grounded target."))
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")
