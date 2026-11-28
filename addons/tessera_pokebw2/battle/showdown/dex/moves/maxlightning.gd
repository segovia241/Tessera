extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func self__on_hit(battle: Variant, source: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(source.volatiles, "dynamax"))):
		return null
	battle.field.setTerrain("electricterrain")
	return null
