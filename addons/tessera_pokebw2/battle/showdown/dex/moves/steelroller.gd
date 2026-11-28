extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant) -> Variant:
	return (not battle.field.isTerrain(""))

func on_hit(battle: Variant) -> Variant:
	battle.field.clearTerrain()
	return null

func on_after_sub_damage(battle: Variant) -> Variant:
	battle.field.clearTerrain()
	return null
