extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_priority(battle: Variant, priority: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((battle.field.isTerrain("grassyterrain")) and (source.isGrounded())):
		return (priority + 1)
	return null
