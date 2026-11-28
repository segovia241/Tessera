extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_any_modify_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if ((source.isAlly(JS.getp(battle.effectState, "target"))) and ((JS.type_of(accuracy) == "number"))):
		return battle.chainModify([4506, 4096])
	return null
