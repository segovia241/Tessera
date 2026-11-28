extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((battle.field.isTerrain("electricterrain")) and (target.isGrounded())):
		if not (source.isAlly(target)):
			battle.hint((JS.getp(move, "name") + "'s BP doubled on grounded target."))
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")
