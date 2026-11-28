extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func secondary__self__on_hit(battle: Variant) -> Variant:
	battle.field.setTerrain("psychicterrain")
	return null
