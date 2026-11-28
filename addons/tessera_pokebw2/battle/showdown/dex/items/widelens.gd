extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_source_modify_accuracy(battle: Variant, accuracy: Variant = null) -> Variant:
	if (JS.type_of(accuracy) == "number"):
		return battle.chainModify([4505, 4096])
	return null
