extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_heal(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	var heals: Variant = ["drain", "leechseed", "ingrain", "aquaring", "strengthsap"]
	if JS.includes(heals, JS.getp(effect, "id")):
		return battle.chainModify([5324, 4096])
	return null
