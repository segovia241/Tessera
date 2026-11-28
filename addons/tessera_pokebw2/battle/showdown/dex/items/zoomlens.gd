extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_source_modify_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null) -> Variant:
	if (((JS.type_of(accuracy) == "number")) and (not (JS.truthy(battle.queue.willMove(target))))):
		battle.debug("Zoom Lens boosting accuracy")
		return battle.chainModify([4915, 4096])
	return null
