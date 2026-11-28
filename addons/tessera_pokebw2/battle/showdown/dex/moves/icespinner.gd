extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.field.clearTerrain()
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if JS.truthy(source.hp):
		battle.field.clearTerrain()
	return null
