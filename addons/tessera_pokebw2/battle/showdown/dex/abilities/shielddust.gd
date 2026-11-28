extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_secondaries(battle: Variant, secondaries: Variant = null) -> Variant:
	battle.debug("Shield Dust prevent secondary")
	var _f1: Variant = func(effect: Variant = null) -> Variant:
		return (not not (JS.truthy(JS.getp(effect, "self"))))
	return JS.filter(secondaries, _f1)
