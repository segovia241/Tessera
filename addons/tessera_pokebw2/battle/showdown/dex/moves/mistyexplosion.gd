extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, source: Variant = null) -> Variant:
	if ((battle.field.isTerrain("mistyterrain")) and (source.isGrounded())):
		battle.debug("misty terrain boost")
		return battle.chainModify(1.5)
	return null
