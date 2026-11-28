extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(target.boosts, "spe"), 6)) or (JS.seq(JS.getp(boost, "atk"), 0))):
		return null
	if (JS.getp(effect, "name") == "Intimidate"):
		target.useItem()
	return null
