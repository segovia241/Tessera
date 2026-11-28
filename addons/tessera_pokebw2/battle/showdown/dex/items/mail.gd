extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	if not (JS.truthy(battle.activeMove)):
		return false
	if (((((not JS.seq(JS.getp(battle.activeMove, "id"), "knockoff"))) and ((not JS.seq(JS.getp(battle.activeMove, "id"), "thief"))))) and ((not JS.seq(JS.getp(battle.activeMove, "id"), "covet")))):
		return false
	return null
