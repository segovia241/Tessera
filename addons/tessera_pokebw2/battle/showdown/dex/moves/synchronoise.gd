extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_immunity(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var _f1: Variant = func(type: Variant = null) -> Variant:
		return (not (type == "???"))
	return target.hasType(JS.filter(source.getTypes(), _f1))
