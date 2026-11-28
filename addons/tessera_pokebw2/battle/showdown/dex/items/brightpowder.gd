extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_accuracy(battle: Variant, accuracy: Variant = null) -> Variant:
	if (not (JS.type_of(accuracy) == "number")):
		return null
	battle.debug("brightpowder - decreasing accuracy")
	return battle.chainModify([3686, 4096])
