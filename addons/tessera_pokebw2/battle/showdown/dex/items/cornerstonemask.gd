extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.getp(user.baseSpecies, "name").begins_with("Ogerpon-Cornerstone"):
		return battle.chainModify([4915, 4096])
	return null

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	if (JS.getp(source.baseSpecies, "baseSpecies") == "Ogerpon"):
		return false
	return true
