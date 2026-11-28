extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_stab(battle: Variant, stab: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.getp(move, "forceSTAB")) or (source.hasType(JS.getp(move, "type")))):
		if JS.seq(stab, 2):
			return 2.25
		return 2
	return null
