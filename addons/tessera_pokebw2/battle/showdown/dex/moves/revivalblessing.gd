extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, source: Variant = null) -> Variant:
	var _f1: Variant = func(ally: Variant = null) -> Variant:
		return ally.fainted
	if not (JS.truthy(JS.filter(source.side.pokemon, _f1).size())):
		return false
	return null
