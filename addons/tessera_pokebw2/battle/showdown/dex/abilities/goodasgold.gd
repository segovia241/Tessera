extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "category") == "Status")) and ((not JS.seq(target, source)))):
		battle.add("-immune", target, "[from] ability: Good as Gold")
		return JS.NULL
	return null
