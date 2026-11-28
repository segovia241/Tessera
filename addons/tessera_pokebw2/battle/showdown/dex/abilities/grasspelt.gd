extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_def(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.field.isTerrain("grassyterrain"):
		return battle.chainModify(1.5)
	return null
