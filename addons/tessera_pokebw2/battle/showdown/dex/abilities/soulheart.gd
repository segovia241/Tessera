extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_any_faint(battle: Variant) -> Variant:
	battle.boost({"spa": 1}, JS.getp(battle.effectState, "target"))
	return null
