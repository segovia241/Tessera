extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(move, "multihit"))) and ((JS.getp(move, "multihit") is Array)))) and (JS.truthy(JS.getp(move, "multihit").size()))):
		JS.setp(move, "multihit", JS.getp(JS.getp(move, "multihit"), 1))
	if JS.getp(move, "multiaccuracy"):
		JS.del(move, "multiaccuracy")
	return null
