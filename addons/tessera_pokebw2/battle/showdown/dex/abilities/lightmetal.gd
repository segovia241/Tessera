extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_weight(battle: Variant, weighthg: Variant = null) -> Variant:
	return JS.call_fn(battle.trunc, battle, [JS.div(weighthg, 2)])
