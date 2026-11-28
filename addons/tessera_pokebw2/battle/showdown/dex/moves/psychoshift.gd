extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (JS.truthy(source.status)):
		return false
	JS.setp(move, "status", source.status)
	return null

func self__on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.cureStatus()
	return null
